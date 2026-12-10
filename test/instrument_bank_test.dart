import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:mindpath_ai/scoring/instrument.dart';

const _dir = 'assets/instruments';

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// Loads an instrument the way the app will. The text file is optional: it
/// may be git-ignored if the licence does not allow publishing the wording.
Instrument _load(String id, {bool withText = true}) {
  final textFile = File('$_dir/$id.text.json');
  return Instrument.fromJson(
    _json('$_dir/$id.json'),
    text: withText && textFile.existsSync() ? _json(textFile.path) : null,
  );
}

List<int> _numbers(Instrument instrument, String subscaleId) =>
    instrument.subscales.firstWhere((s) => s.id == subscaleId).itemNumbers;

/// A small valid structure file: three items, two subscales.
Map<String, Object?> _structure({
  List<Map<String, Object?>>? subscales,
  List<int> reverse = const [],
  List<Map<String, Object?>> cutoffs = const [],
  String status = 'paper',
}) => {
  'schemaVersion': 1,
  'id': 'test',
  'shortName': 'T',
  'name': 'Test instrument',
  'citation': {'text': 'A paper', 'doi': '10/x', 'status': status},
  'version': {'value': 'v1', 'status': status},
  'timeFrame': {'value': 'past week', 'status': status},
  'scale': {'min': 0, 'max': 4, 'status': status},
  'itemCount': 3,
  'itemIdPrefix': 't_',
  'subscales': {
    'status': status,
    'list':
        subscales ??
        [
          {
            'id': 'a',
            'name': 'A',
            'items': [1, 3],
          },
          {
            'id': 'b',
            'name': 'B',
            'items': [2],
          },
        ],
  },
  'reverseScored': {'status': status, 'items': reverse},
  'cutoffs': cutoffs,
};

/// A text file for [_structure] with every item worded and checked.
Map<String, Object?> _text({
  String instrument = 'test',
  int items = 3,
  String itemStatus = 'paper',
  Map<String, Object?>? anchors,
}) => {
  'schemaVersion': 1,
  'instrument': instrument,
  'instructions': {
    'text': 'Answer each one.',
    'status': 'paper',
    'source': 'p. 1',
  },
  'scaleAnchors': {
    'text': anchors ?? {'0': 'Not at all', '4': 'Extremely'},
    'status': 'paper',
    'source': 'p. 1',
  },
  'items': [
    for (var n = 1; n <= items; n++)
      {
        'number': n,
        'text': 'Item $n',
        'anchors': null,
        'status': itemStatus,
        'source': 'p. 2',
      },
  ],
};

Matcher get _rejected => throwsA(isA<InstrumentFormatException>());

void main() {
  group('OCI-R as encoded', () {
    final oci = _load('oci_r');

    test('has 18 items with stable ids, in published order', () {
      expect(oci.items, hasLength(18));
      expect(oci.items.map((i) => i.number), [for (var n = 1; n <= 18; n++) n]);
      expect(oci.items.first.id, 'ocir_01');
      expect(oci.items.last.id, 'ocir_18');
    });

    test('has six subscales of three items, each item in exactly one', () {
      expect(oci.subscales.map((s) => s.id), [
        'washing',
        'obsessing',
        'hoarding',
        'ordering',
        'checking',
        'neutralizing',
      ]);
      for (final subscale in oci.subscales) {
        expect(subscale.itemNumbers, hasLength(3), reason: subscale.id);
      }
    });

    test('uses a 0-4 scale over the past month, total 0-72', () {
      expect(
        oci.items.every((i) => i.scale.min == 0 && i.scale.max == 4),
        isTrue,
      );
      expect(oci.maxTotal, 72);
      expect(oci.timeFrame, 'past month');
    });

    test('subscale membership and reverse scoring are flagged unverified', () {
      expect(oci.subscaleProvenance.status, Evidence.unverified);
      expect(oci.reverseProvenance.status, Evidence.unverified);
      expect(
        oci.unverifiedFacts,
        containsAll(['subscale membership', 'reverse-scored items']),
      );
      expect(oci.cutoffs, isEmpty);
    });
  });

  group('SI-R as encoded', () {
    final sir = _load('si_r');

    test('has 23 items scored 0-4, total 0-92', () {
      expect(sir.items, hasLength(23));
      expect(sir.items.first.id, 'sir_01');
      expect(sir.maxTotal, 92);
    });

    test('splits into Clutter 9, Difficulty Discarding 7, Acquisition 7', () {
      expect(_numbers(sir, 'clutter'), [1, 3, 5, 8, 10, 12, 15, 20, 22]);
      expect(_numbers(sir, 'difficulty_discarding'), [4, 6, 7, 13, 17, 19, 23]);
      expect(_numbers(sir, 'acquisition'), [2, 9, 11, 14, 16, 18, 21]);
      expect(sir.maxSubscale('clutter'), 36);
      expect(sir.maxSubscale('difficulty_discarding'), 28);
      expect(sir.maxSubscale('acquisition'), 28);
    });

    test('reverse-scores exactly items 2 and 4', () {
      final reversed = sir.items.where((i) => i.reverse);
      expect(reversed.map((i) => (i.number, i.subscaleId)), [
        (2, 'acquisition'),
        (4, 'difficulty_discarding'),
      ]);
    });

    test('words each item separately rather than sharing one scale', () {
      expect(sir.sharedAnchorProvenance, isNull);
    });

    test('uses a total cut-off of 41, unresolved until "above" or "at or '
        'above" is settled', () {
      final total = sir.cutoffs.singleWhere((c) => c.scope == Cutoff.total);
      expect((total.low, total.high), (41, 41));
      expect(total.comparison, isNull);
      expect(total.resolved, isFalse);
    });

    test('has a cut-off for each subscale, none yet checked on the paper', () {
      final expected = {
        'clutter': 15,
        'difficulty_discarding': 13,
        'acquisition': 13,
      };
      for (final subscale in sir.subscales) {
        final cutoff = sir.cutoffs.singleWhere((c) => c.scope == subscale.id);
        expect(
          (cutoff.low, cutoff.comparison),
          (expected[subscale.id], Comparison.above),
          reason: subscale.id,
        );
        expect(cutoff.provenance.status, Evidence.secondary);
        expect(cutoff.resolved, isFalse, reason: subscale.id);
      }
    });
  });

  group('Wording', () {
    for (final id in ['oci_r', 'si_r']) {
      test('$id: checked wording always names its source', () {
        final instrument = _load(id);
        for (final item in instrument.items) {
          if (item.wording.status == Evidence.paper) {
            expect(item.text, isNotNull, reason: item.id);
            expect(item.wording.source, isNotNull, reason: item.id);
          }
        }
      });

      test('$id: works without its text file, and is then incomplete', () {
        final bare = _load(id, withText: false);
        final full = _load(id);
        expect(bare.items.length, full.items.length);
        expect(bare.subscales.length, full.subscales.length);
        expect(bare.items.every((i) => i.text == null && !i.usable), isTrue);
        expect(bare.isComplete, isFalse);
        expect(bare.missingWording, contains('instructions'));
      });
    }

    test('an instrument is complete only when every wording is checked', () {
      final complete = Instrument.fromJson(_structure(), text: _text());
      expect(complete.isComplete, isTrue);
      expect(complete.items.every((i) => i.usable), isTrue);

      final unchecked = Instrument.fromJson(
        _structure(),
        text: _text(itemStatus: 'secondary'),
      );
      expect(unchecked.isComplete, isFalse);
      expect(unchecked.missingWording, contains('item 1 text'));
    });

    test('a scale without wording at both ends is incomplete', () {
      final instrument = Instrument.fromJson(
        _structure(),
        text: _text(anchors: {'0': 'Not at all', '4': null}),
      );
      expect(instrument.missingWording, contains('response wording'));
    });
  });

  group('Reading is strict', () {
    test('an item in two subscales is rejected', () {
      final structure = _structure(
        subscales: [
          {
            'id': 'a',
            'name': 'A',
            'items': [1, 2],
          },
          {
            'id': 'b',
            'name': 'B',
            'items': [2, 3],
          },
        ],
      );
      expect(() => Instrument.fromJson(structure), _rejected);
    });

    test('an item in no subscale is rejected', () {
      final structure = _structure(
        subscales: [
          {
            'id': 'a',
            'name': 'A',
            'items': [1, 2],
          },
        ],
      );
      expect(() => Instrument.fromJson(structure), _rejected);
    });

    test('a subscale naming a missing item is rejected', () {
      final structure = _structure(
        subscales: [
          {
            'id': 'a',
            'name': 'A',
            'items': [1, 2, 3, 4],
          },
        ],
      );
      expect(() => Instrument.fromJson(structure), _rejected);
    });

    test('a reverse-scored item that does not exist is rejected', () {
      expect(() => Instrument.fromJson(_structure(reverse: [7])), _rejected);
    });

    test(
      'a cut-off for an unknown subscale or above the maximum is rejected',
      () {
        Map<String, Object?> cutoff(String scope, int value) => {
          'scope': scope,
          'low': value,
          'high': value,
          'comparison': 'above',
          'status': 'paper',
        };
        expect(
          () => Instrument.fromJson(_structure(cutoffs: [cutoff('z', 1)])),
          _rejected,
        );
        expect(
          () => Instrument.fromJson(_structure(cutoffs: [cutoff('b', 5)])),
          _rejected,
        );
        expect(
          Instrument.fromJson(_structure(cutoffs: [cutoff(Cutoff.total, 12)]))
              .cutoffs
              .single
              .resolved,
          isTrue,
        );
      },
    );

    test('an unknown evidence status is rejected', () {
      expect(
        () => Instrument.fromJson(_structure(status: 'probably')),
        _rejected,
      );
    });

    test('a text file for another instrument is rejected', () {
      expect(
        () => Instrument.fromJson(_structure(), text: _text(instrument: 'x')),
        _rejected,
      );
    });

    test('a text file with missing or extra items is rejected', () {
      expect(
        () => Instrument.fromJson(_structure(), text: _text(items: 2)),
        _rejected,
      );
      expect(
        () => Instrument.fromJson(_structure(), text: _text(items: 4)),
        _rejected,
      );
    });

    test('response wording for a point off the scale is rejected', () {
      expect(
        () => Instrument.fromJson(
          _structure(),
          text: _text(anchors: {'5': 'Off the scale'}),
        ),
        _rejected,
      );
    });
  });
}
