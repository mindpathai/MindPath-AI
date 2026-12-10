import 'package:flutter_test/flutter_test.dart';

import 'package:mindpath_ai/scoring/result_wording.dart';
import 'package:mindpath_ai/scoring/scoring.dart';

String _all(ResultWording w) => '${w.headline} ${w.body}'.toLowerCase();

void main() {
  group('Inconclusive is never a dead end', () {
    for (final reason in InconclusiveReason.values) {
      test('$reason: says it could not be called, rules nothing out, and '
          'points to a professional', () {
        final text = _all(
          resultWording(Zone.inconclusive, condition: 'OCD', reason: reason),
        );
        expect(text, contains('could not call'));
        expect(text, contains('does not rule anything out'));
        expect(text, contains('speak to a doctor, psychologist or counsellor'));
        expect(text, isNot(contains('try again')));
        expect(text, isNot(contains('later')));
      });
    }
  });

  group('Every result', () {
    for (final zone in Zone.values) {
      test('$zone: is labelled preliminary screening, and never a diagnosis '
          'or reassurance', () {
        final text = _all(resultWording(zone, condition: 'hoarding'));
        expect(
          text,
          contains('preliminary screening, not a medical diagnosis'),
        );
        for (final banned in [
          'you have ',
          'you are fine',
          "you're fine",
          'nothing to worry',
          'diagnosed with',
        ]) {
          expect(text, isNot(contains(banned)), reason: banned);
        }
      });
    }

    test('a negative result also says it does not rule anything out', () {
      expect(
        _all(resultWording(Zone.negative, condition: 'OCD')),
        contains('does not rule anything out'),
      );
    });
  });
}
