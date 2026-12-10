import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:mindpath_ai/scoring/instrument.dart';
import 'package:mindpath_ai/scoring/scoring.dart';

/// A made-up instrument small enough to score by hand: four items on 0-4,
/// subscales a (items 1, 2) and b (items 3, 4), item 2 reverse-scored, a
/// composite "ab", and two bands:
///
/// - total: one source "at or above 8"  -> negative <= 7, positive >= 8
/// - a:     one bare source 3          -> negative <= 2, 3 inconclusive,
///                                         positive >= 4
Instrument _made({
  String status = 'paper',
  bool withText = true,
}) => Instrument.fromJson(
  {
    'schemaVersion': 1,
    'id': 'made',
    'shortName': 'M',
    'name': 'Made-up instrument',
    'citation': {'text': 'None', 'doi': '-', 'status': status},
    'version': {'value': 'v1', 'status': status},
    'timeFrame': {'value': 'past week', 'status': status},
    'scale': {'min': 0, 'max': 4, 'status': status},
    'itemCount': 4,
    'itemIdPrefix': 'm_',
    'subscales': {
      'status': status,
      'list': [
        {
          'id': 'a',
          'name': 'A',
          'items': [1, 2],
        },
        {
          'id': 'b',
          'name': 'B',
          'items': [3, 4],
        },
      ],
    },
    'reverseScored': {
      'status': status,
      'items': [2],
    },
    'composites': [
      {
        'id': 'ab',
        'name': 'AB',
        'subscales': ['a', 'b'],
        'status': status,
      },
    ],
    'primaryScore': 'total',
    'references': {'r': 'A reference'},
    'cutoffs': [
      {
        'scope': 'total',
        'negativeAtOrBelow': 7,
        'positiveAtOrAbove': 8,
        'sources': [
          {'value': 8, 'rule': 'atOrAbove', 'reference': 'r', 'status': status},
        ],
      },
      {
        'scope': 'a',
        'negativeAtOrBelow': 2,
        'positiveAtOrAbove': 4,
        'sources': [
          {'value': 3, 'rule': 'unstated', 'reference': 'r', 'status': status},
        ],
      },
    ],
  },
  text: withText
      ? {
          'schemaVersion': 1,
          'instrument': 'made',
          'instructions': {
            'text': 'Answer each one.',
            'status': 'paper',
            'source': 'p. 1',
          },
          'scaleAnchors': {
            'text': {'0': 'Not at all', '4': 'Extremely'},
            'status': 'paper',
            'source': 'p. 1',
          },
          'items': [
            for (var n = 1; n <= 4; n++)
              {
                'number': n,
                'text': 'Item $n',
                'status': 'paper',
                'source': 'p. 2',
              },
          ],
        }
      : null,
);

Map<String, int> _answers(List<int> values) => {
  for (var i = 0; i < values.length; i++) 'm_0${i + 1}': values[i],
};

Instrument _real(String id) {
  Map<String, Object?> read(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final text = File('assets/instruments/$id.text.json');
  return Instrument.fromJson(
    read('assets/instruments/$id.json'),
    text: text.existsSync() ? read(text.path) : null,
  );
}

/// Answers every item of [instrument] with [value], except [overrides].
Map<String, int> _all(
  Instrument instrument,
  int value, [
  Map<int, int> overrides = const {},
]) => {
  for (final item in instrument.items) item.id: overrides[item.number] ?? value,
};

Matcher get _refused => throwsA(isA<ScoringException>());

void main() {
  group('Scoring', () {
    final made = _made();

    test('sums items into the total, subscales and composites', () {
      // Item 2 is reversed: an answer of 1 counts 3.
      final sheet = ScoreSheet.score(made, _answers([1, 1, 2, 4]));
      expect(sheet.scores, {'total': 10, 'a': 4, 'b': 6, 'ab': 10});
    });

    test('a reverse-scored item counts max + min - answer', () {
      for (final (answer, counts) in [(0, 4), (1, 3), (2, 2), (3, 1), (4, 0)]) {
        final sheet = ScoreSheet.score(made, _answers([0, answer, 0, 0]));
        expect(sheet['a'], counts, reason: 'answer $answer');
      }
    });

    test('gives the same result whatever order the answers arrive in', () {
      final forward = _answers([3, 1, 4, 2]);
      final backward = Map.fromEntries(forward.entries.toList().reversed);
      expect(
        ScoreSheet.score(made, backward).scores,
        ScoreSheet.score(made, forward).scores,
      );
    });

    test('refuses an unanswered item rather than filling it in', () {
      expect(
        () => ScoreSheet.score(made, _answers([1, 1, 1])),
        throwsA(
          isA<ScoringException>().having(
            (e) => e.message,
            'message',
            contains('m_04'),
          ),
        ),
      );
    });

    test('refuses an answer for an item the instrument does not have', () {
      expect(
        () => ScoreSheet.score(made, {
          ..._answers([1, 1, 1, 1]),
          'm_05': 1,
        }),
        _refused,
      );
    });

    test('refuses an answer off the scale', () {
      expect(() => ScoreSheet.score(made, _answers([5, 0, 0, 0])), _refused);
      expect(() => ScoreSheet.score(made, _answers([0, -1, 0, 0])), _refused);
    });
  });

  group('Zones', () {
    final made = _made();
    final a = made.cutoffs.singleWhere((band) => band.scope == 'a');
    final total = made.cutoffs.singleWhere((band) => band.scope == 'total');

    test('places a score at each boundary of a band with a gap', () {
      expect(
        [for (var score = 0; score <= 8; score++) zoneOf(a, score)],
        [
          Zone.negative, // 0
          Zone.negative, // 1
          Zone.negative, // 2: the last score every source calls negative
          Zone.inconclusive, // 3: the bare cut-off, read both ways
          Zone.positive, // 4: the first score every source calls positive
          Zone.positive,
          Zone.positive,
          Zone.positive,
          Zone.positive,
        ],
      );
    });

    test('a band whose sources agree has no inconclusive score', () {
      expect(zoneOf(total, 7), Zone.negative);
      expect(zoneOf(total, 8), Zone.positive);
    });

    test('screens the primary score in its band', () {
      final sheet = ScoreSheet.score(made, _answers([4, 0, 4, 4]));
      expect(sheet.primary.scope, 'total');
      expect((sheet.primary.score, sheet.primary.zone), (16, Zone.positive));
    });

    test('refuses to screen a score that has no band', () {
      final sheet = ScoreSheet.score(made, _answers([0, 4, 0, 0]));
      expect(() => sheet.screen('b'), _refused);
    });
  });

  group('Evidence', () {
    test('a result is checked only when everything behind it is', () {
      final checked = ScoreSheet.score(_made(), _answers([0, 4, 0, 0]));
      expect(checked.primary.evidenceChecked, isTrue);

      final unverified = ScoreSheet.score(
        _made(status: 'unverified'),
        _answers([0, 4, 0, 0]),
      );
      expect(unverified.primary.evidenceChecked, isFalse);

      final noWording = ScoreSheet.score(
        _made(withText: false),
        _answers([0, 4, 0, 0]),
      );
      expect(noWording.primary.evidenceChecked, isFalse);
    });

    test('no real instrument result is presentable yet', () {
      final sir = _real('si_r');
      final sheet = ScoreSheet.score(sir, _all(sir, 2));
      expect(sheet.primary.evidenceChecked, isFalse);
    });
  });

  group('Cross-check', () {
    final made = _made();
    // Subscale a is items 1 and 2, with item 2 reversed (an answer of 4
    // counts 0). So answering item 1 with 0, 3 or 4 and item 2 with 4 gives
    // a = 0, 3 or 4: a's negative, inconclusive and positive zones.
    Screen at(Zone zone) => ScoreSheet.score(
      made,
      _answers([
        switch (zone) {
          Zone.negative => 0,
          Zone.inconclusive => 3,
          Zone.positive => 4,
        },
        4,
        0,
        0,
      ]),
    ).screen('a');

    test('clear disagreement makes the result inconclusive', () {
      for (final (primary, check) in [
        (Zone.positive, Zone.negative),
        (Zone.negative, Zone.positive),
      ]) {
        final result = CrossCheckedScreen(at(primary), at(check));
        expect(result.disagree, isTrue);
        expect(result.zone, Zone.inconclusive);
      }
    });

    test('otherwise the primary result stands', () {
      for (final primary in Zone.values) {
        for (final check in [...Zone.values, null]) {
          if ({primary, check}.containsAll([Zone.positive, Zone.negative])) {
            continue;
          }
          final result = CrossCheckedScreen(
            at(primary),
            check == null ? null : at(check),
          );
          expect(result.zone, primary, reason: '$primary vs $check');
          expect(result.disagree, isFalse);
        }
      }
    });
  });

  group('Real instruments', () {
    final oci = _real('oci_r');
    final sir = _real('si_r');

    test('SI-R items 2 and 4 are reversed when scored', () {
      final zeros = ScoreSheet.score(sir, _all(sir, 0));
      expect(zeros.scores, {
        'total': 8,
        'clutter': 0,
        'difficulty_discarding': 4,
        'acquisition': 4,
      });
      expect(ScoreSheet.score(sir, _all(sir, 4))['total'], 84);
    });

    test('the SI-R total band matches the encoded sources', () {
      final band = sir.cutoffs.singleWhere((b) => b.scope == 'total');
      expect(
        [
          for (final score in [38, 39, 41, 42]) zoneOf(band, score),
        ],
        [Zone.negative, Zone.inconclusive, Zone.inconclusive, Zone.positive],
      );
    });

    test(
      'OCD is screened on the OCI-OCD, so hoarding alone does not count',
      () {
        // Someone who answers 4 on the three hoarding items and 0 elsewhere.
        final sheet = ScoreSheet.score(oci, _all(oci, 0, {1: 4, 7: 4, 13: 4}));
        expect(sheet['total'], 12);
        expect(
          (sheet.primary.scope, sheet.primary.zone),
          ('oci_ocd', Zone.negative),
        );
        expect(sheet.screen('oci_hd').zone, Zone.positive);
      },
    );

    test(
      'OCD: the OCI-OCD is checked against the OCI-4 from the same answers',
      () {
        // OCI-OCD items outside the OCI-4 answered 2, the OCI-4 items 0:
        // OCI-OCD 22 (positive), OCI-4 0 (negative), so they clearly disagree.
        final split = ScoreSheet.score(
          oci,
          _all(oci, 2, {1: 0, 7: 0, 13: 0, 3: 0, 8: 0, 11: 0, 18: 0}),
        ).checkedPrimary;
        expect(
          (split.primary.zone, split.check!.zone),
          (Zone.positive, Zone.negative),
        );
        expect(split.zone, Zone.inconclusive);

        // Every item answered 2: both positive, so the OCI-OCD result stands.
        final agree = ScoreSheet.score(oci, _all(oci, 2)).checkedPrimary;
        expect((agree.primary.score, agree.check!.score), (30, 8));
        expect(agree.zone, Zone.positive);
      },
    );

    test('an instrument without a cross-check score stands alone', () {
      final checked = ScoreSheet.score(sir, _all(sir, 2)).checkedPrimary;
      expect(checked.check, isNull);
      expect(checked.zone, checked.primary.zone);
    });

    test(
      'hoarding: the SI-R positive and the OCI-HD negative is inconclusive',
      () {
        final sirSheet = ScoreSheet.score(sir, _all(sir, 4));
        final ociSheet = ScoreSheet.score(oci, _all(oci, 0));
        final hoarding = CrossCheckedScreen(
          sirSheet.primary,
          ociSheet.screen('oci_hd'),
        );
        expect(sirSheet.primary.zone, Zone.positive);
        expect(hoarding.zone, Zone.inconclusive);
      },
    );
  });
}
