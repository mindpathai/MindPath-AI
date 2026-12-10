// Keeps the calibrated IRT parameters (ml/irt/) away from screening results.
//
// The screening result is the full OCI-R sum score in its published cut-off
// band. The IRT parameters exist only for the adaptive demonstration. These
// tests fail if that separation is ever weakened. The other half of the
// guarantee is in the code: Screen has a private constructor, so a screening
// zone can only come from ScoreSheet, which sums complete answers.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the scoring library depends on nothing outside itself', () {
    for (final file in Directory('lib/scoring').listSync().whereType<File>()) {
      final imports = RegExp(
        r"^import '([^']+)';",
        multiLine: true,
      ).allMatches(file.readAsStringSync()).map((m) => m.group(1)!);
      for (final import in imports) {
        expect(
          import.startsWith('dart:') ||
              import.startsWith('package:mindpath_ai/scoring/'),
          isTrue,
          reason: '${file.path} imports $import',
        );
      }
    }
  });

  test('no IRT parameters are bundled with the app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('ml/')));
    expect(pubspec.toLowerCase(), isNot(contains('irt')));
    for (final file in Directory('assets').listSync(recursive: true)) {
      if (file is File && file.path.endsWith('.json')) {
        final text = file.readAsStringSync();
        expect(text, isNot(contains('"a_se"')), reason: file.path);
        expect(text, isNot(contains('graded response')), reason: file.path);
      }
    }
  });

  test('the calibrated parameters declare they are not for screening', () {
    final file = File('ml/irt/output/oci_r_grm_parameters.json');
    if (!file.existsSync()) return; // not calibrated in this checkout
    final params = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(params['screening_use'], isFalse);
    expect(params['purpose'], contains('DEMONSTRATION ONLY'));
    expect(params['attribution'], contains('Scholl'));
    expect(params['attribution'], contains('10.7488/ds/7661'));
  });
}
