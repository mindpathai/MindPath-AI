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
  Map<String, Object?> references = const {'r': 'A reference'},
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
  'references': references,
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

    test('subscale membership and reverse scoring are not yet checked on the paper', () {
      // Supported by three secondary sources, but not yet the paper.
      expect(oci.subscaleProvenance.status, Evidence.secondary);
      expect(oci.reverseProvenance.status, Evidence.unverified);
      expect(
        oci.unverifiedFacts,
        containsAll(['subscale membership', 'reverse-scored items']),
      );
    });

    test('screens OCD on the 15-item OCI-OCD, not the 18-item total', () {
      expect(oci.primaryScore, 'oci_ocd');
      expect(oci.itemsIn('oci_ocd'), hasLength(15));
      expect(
        oci.itemsIn('oci_ocd').any((i) => i.subscaleId == 'hoarding'),
        isFalse,
      );
      expect(oci.maxScore('oci_ocd'), 60);
      expect(oci.itemsIn('oci_hd').map((i) => i.number), [1, 7, 13]);
      expect(oci.maxScore('oci_hd'), 12);
    });

    test('has bands for OCI-OCD, OCI-HD and OCI-4, none for the total', () {
      final zones = {
        for (final band in oci.cutoffs)
          band.scope: (
            band.negativeAtOrBelow,
            band.inconclusive,
            band.positiveAtOrAbove,
          ),
      };
      expect(zones, {
        'oci_ocd': (11, (from: 12, to: 12), 13),
        'oci_hd': (5, (from: 6, to: 6), 7),
        // "at or above 4": no inconclusive score.
        'oci_4': (3, null, 4),
      });
      expect(
        {
          for (final band in oci.cutoffs)
            band.scope: band.sources.single.reference,
        },
        {
          'oci_ocd': 'wootton2015',
          'oci_hd': 'wootton2015',
          'oci_4': 'abramovitch2021',
        },
      );
    });

    test(
      'scores the OCI-4 from OCI-R items 3, 8, 11 and 18 as a cross-check',
      () {
        expect(oci.itemsIn('oci_4').map((i) => i.number), [3, 8, 11, 18]);
        expect(oci.itemsIn('oci_4').map((i) => i.subscaleId), [
          'ordering',
          'checking',
          'washing',
          'obsessing',
        ]);
        expect(oci.maxScore('oci_4'), 16);
        expect(oci.crossCheckScore, 'oci_4');
        // All four sit inside the OCI-OCD, so the full OCI-R covers them.
        expect(
          oci.itemsIn('oci_4').every(oci.itemsIn('oci_ocd').contains),
          isTrue,
        );
      },
    );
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
      expect(sir.maxScore('clutter'), 36);
      expect(sir.maxScore('difficulty_discarding'), 28);
      expect(sir.maxScore('acquisition'), 28);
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

    test('cut-offs are bands derived from every source, not one number', () {
      final zones = {
        for (final band in sir.cutoffs)
          band.scope: (
            band.negativeAtOrBelow,
            band.inconclusive,
            band.positiveAtOrAbove,
          ),
      };
      expect(zones, {
        CutoffBand.total: (38, (from: 39, to: 41), 42),
        'clutter': (16, (from: 17, to: 17), 18),
        'difficulty_discarding': (12, (from: 13, to: 14), 15),
        'acquisition': (8, (from: 9, to: 11), 12),
      });
    });

    test('each band boundary names the source that set it', () {
      final total = sir.cutoffs.singleWhere((b) => b.scope == CutoffBand.total);
      // "SI-R >= 39": 39 itself is positive there, so 38 is the last negative.
      expect(total.lowerSources.map((s) => (s.value, s.reference)), [
        (39, 'kellman2019'),
      ]);
      // A bare 41 might mean "above 41", so only 42 is positive by every
      // reading.
      expect(total.upperSources.map((s) => (s.value, s.reference)), [
        (41, 'tolin2011'),
      ]);
      // Values nobody could trace (40, 42) are not used.
      expect(sir.references, isNot(contains('circulating')));
      expect(total.sources.map((s) => s.value), [39, 41]);
      final acquisition = sir.cutoffs.singleWhere(
        (b) => b.scope == 'acquisition',
      );
      // A bare 11 may mean "above 11", so 12 is the first score every
      // source in use calls positive.
      expect(acquisition.upperSources.single.reference, 'kellman2019');
    });

    test('the IOCDF sheet is kept on record but shapes no band', () {
      // The sheet gave subscale cut-offs only, never a total.
      for (final band in sir.cutoffs.where(
        (b) => b.scope != CutoffBand.total,
      )) {
        final iocdf = band.sources.where((s) => s.reference == 'iocdf_sheet');
        expect(iocdf, hasLength(1), reason: band.scope);
        expect(iocdf.single.used, isFalse, reason: band.scope);
        expect(
          band.usedSources.map((s) => s.reference),
          unorderedEquals(['tolin2011', 'kellman2019']),
          reason: band.scope,
        );
      }
    });

    test('every cut-off source is cited and none is yet checked', () {
      for (final band in sir.cutoffs) {
        for (final source in band.sources) {
          expect(sir.references, contains(source.reference));
          expect(source.status, Evidence.unverified);
        }
        expect(band.checked, isFalse, reason: band.scope);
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

    Map<String, Object?> band(
      String scope,
      int negative,
      int positive, {
      String rule = 'unstated',
      String reference = 'r',
    }) => {
      'scope': scope,
      'negativeAtOrBelow': negative,
      'positiveAtOrAbove': positive,
      'sources': [
        {'value': 5, 'rule': rule, 'reference': reference, 'status': 'paper'},
      ],
    };

    test('a single bare cut-off still leaves its own value inconclusive', () {
      final instrument = Instrument.fromJson(
        _structure(cutoffs: [band(CutoffBand.total, 4, 6)]),
      );
      final total = instrument.cutoffs.single;
      expect(total.inconclusive, (from: 5, to: 5));
      expect(total.checked, isTrue);
    });

    test('a cut-off stated as "at or above" leaves no gap', () {
      final total = Instrument.fromJson(
        _structure(cutoffs: [band(CutoffBand.total, 4, 5, rule: 'atOrAbove')]),
      ).cutoffs.single;
      expect(total.inconclusive, isNull);
    });

    test('an excluded source is recorded but does not move the band', () {
      final structure = _structure(cutoffs: [band(CutoffBand.total, 4, 6)]);
      final sources = (structure['cutoffs']! as List).single['sources'] as List;
      sources.add({
        'value': 1,
        'rule': 'atOrAbove',
        'reference': 'r',
        'status': 'paper',
        'excluded': 'Not a primary source',
      });
      final total = Instrument.fromJson(structure).cutoffs.single;
      expect(total.sources, hasLength(2));
      expect((total.negativeAtOrBelow, total.positiveAtOrAbove), (4, 6));
    });

    test('a band with every source excluded is rejected', () {
      final structure = _structure(cutoffs: [band(CutoffBand.total, 4, 6)]);
      final sources = (structure['cutoffs']! as List).single['sources'] as List;
      (sources.single as Map)['excluded'] = 'Not a primary source';
      expect(() => Instrument.fromJson(structure), _rejected);
    });

    test('a band that does not follow from its sources is rejected', () {
      expect(
        () => Instrument.fromJson(
          _structure(cutoffs: [band(CutoffBand.total, 5, 6)]),
        ),
        _rejected,
      );
    });

    test('a cut-off citing an unknown reference is rejected', () {
      expect(
        () => Instrument.fromJson(
          _structure(
            cutoffs: [band(CutoffBand.total, 4, 6, reference: 'nowhere')],
          ),
        ),
        _rejected,
      );
    });

    test(
      'a cut-off for an unknown subscale or above the maximum is rejected',
      () {
        expect(
          () => Instrument.fromJson(_structure(cutoffs: [band('z', 4, 6)])),
          _rejected,
        );
        // Subscale b has one item, so its maximum is 4.
        expect(
          () => Instrument.fromJson(_structure(cutoffs: [band('b', 4, 6)])),
          _rejected,
        );
      },
    );

    Map<String, Object?> composite(String id, List<String> parts) => {
      'id': id,
      'name': id,
      'subscales': parts,
      'status': 'paper',
    };

    test('a composite adds up whole subscales', () {
      final structure = _structure()
        ..['composites'] = [
          composite('ab', ['a', 'b']),
        ]
        ..['primaryScore'] = 'ab';
      final instrument = Instrument.fromJson(structure);
      expect(instrument.primaryScore, 'ab');
      expect(instrument.itemsIn('ab'), hasLength(3));
      expect(instrument.scopes, ['total', 'a', 'b', 'ab']);
    });

    test(
      'a composite of an unknown subscale, or reusing an id, is rejected',
      () {
        for (final bad in [
          composite('ab', ['a', 'z']),
          composite('a', ['b']),
          composite('ab', []),
        ]) {
          expect(
            () => Instrument.fromJson(_structure()..['composites'] = [bad]),
            _rejected,
          );
        }
      },
    );

    test('a composite of listed items adds up those items', () {
      final structure = _structure()
        ..['composites'] = [
          {
            'id': 'pick',
            'name': 'Pick',
            'items': [1, 3],
            'status': 'paper',
          },
        ];
      expect(
        Instrument.fromJson(structure).itemsIn('pick').map((i) => i.number),
        [1, 3],
      );
    });

    test('a composite with both subscales and items, or an unknown item, '
        'is rejected', () {
      for (final bad in [
        {
          'id': 'x',
          'name': 'x',
          'subscales': ['a'],
          'items': [1],
          'status': 'paper',
        },
        {
          'id': 'x',
          'name': 'x',
          'items': [1, 9],
          'status': 'paper',
        },
      ]) {
        expect(
          () => Instrument.fromJson(_structure()..['composites'] = [bad]),
          _rejected,
        );
      }
    });

    test('a cross-check score must be a second, real score', () {
      expect(
        () => Instrument.fromJson(_structure()..['crossCheckScore'] = 'total'),
        _rejected,
      );
      expect(
        () => Instrument.fromJson(_structure()..['crossCheckScore'] = 'nope'),
        _rejected,
      );
    });

    test('a primary score that is not a score is rejected', () {
      expect(
        () => Instrument.fromJson(_structure()..['primaryScore'] = 'nope'),
        _rejected,
      );
    });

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
