/// The validated questionnaires (OCI-R, SI-R) as data: the item banks the
/// scoring engine works from (Module 5).
///
/// Each instrument is read from two JSON files in `assets/instruments/`:
///
/// - a structure file (`oci_r.json`): items, subscales, reverse-scored items,
///   cut-offs and the citation;
/// - an optional text file (`oci_r.text.json`): instructions, item wording
///   and response wording.
///
/// They are kept apart so the published wording can be withheld (for
/// example git-ignored, if the licence does not allow publishing it)
/// without breaking the structure or the tests.
///
/// Pure Dart with no Flutter import, so it can be tested without a UI.
library;

import 'dart:math' as math;

/// How far a fact has been checked.
enum Evidence {
  /// Not yet checked against anything.
  unverified,

  /// Taken from a source other than the original paper, named in `source`.
  secondary,

  /// Checked against the original paper.
  paper,
}

/// Where a fact came from and how far it has been checked.
class Provenance {
  const Provenance(this.status, this.source);

  static const Provenance missing = Provenance(Evidence.unverified, null);

  final Evidence status;
  final String? source;
}

/// A response scale: its numeric range and the wording of each point.
/// A point's wording is null until it is copied from the paper.
class ResponseScale {
  const ResponseScale({
    required this.min,
    required this.max,
    required this.anchors,
  });

  final int min;
  final int max;
  final Map<int, String?> anchors;

  /// Both ends of the scale have wording.
  bool get hasEndpointWording => anchors[min] != null && anchors[max] != null;
}

class Subscale {
  const Subscale({
    required this.id,
    required this.name,
    required this.itemNumbers,
  });

  final String id;
  final String name;

  /// Published item numbers, in the order the paper lists them.
  final List<int> itemNumbers;
}

/// A named score made of whole subscales, for example the OCI-R's 15-item
/// OCI-OCD (every subscale except Hoarding), or of listed items, for
/// example the OCI-4 (OCI-R items 3, 8, 11 and 18).
class Composite {
  const Composite({
    required this.id,
    required this.name,
    this.subscaleIds = const [],
    this.itemNumbers = const [],
    required this.provenance,
  });

  final String id;
  final String name;

  /// Whole subscales in this score; empty when it is defined by items.
  final List<String> subscaleIds;

  /// Published item numbers in this score; empty when it is defined by
  /// subscales.
  final List<int> itemNumbers;

  /// Where the definition comes from.
  final Provenance provenance;
}

class Item {
  const Item({
    required this.id,
    required this.number,
    required this.subscaleId,
    required this.reverse,
    required this.text,
    required this.scale,
    required this.wording,
  });

  /// Stable id, for example `ocir_05`.
  final String id;

  /// Item number as published.
  final int number;
  final String subscaleId;
  final bool reverse;

  /// Exact published wording, or null until the team copies it from the
  /// paper. Never paraphrased.
  final String? text;

  /// This item's response scale: its own wording where the instrument words
  /// each item differently (SI-R), otherwise the shared scale (OCI-R).
  final ResponseScale scale;

  /// Provenance of [text] and of any item-specific response wording.
  final Provenance wording;

  /// The wording exists and has been checked against the paper.
  bool get usable => text != null && wording.status == Evidence.paper;
}

/// How a source words its cut-off.
enum CutoffRule {
  /// "≥ value": a score of exactly the value screens positive.
  atOrAbove,

  /// "> value": a score of exactly the value screens negative.
  above,

  /// A bare number: the source does not say which.
  unstated,
}

/// One cut-off for a scale, as one source gives it.
class CutoffSource {
  const CutoffSource({
    required this.value,
    required this.rule,
    required this.reference,
    required this.status,
    required this.note,
    this.excluded,
  });

  final int value;
  final CutoffRule rule;

  /// Key into [Instrument.references].
  final String reference;
  final Evidence status;
  final String? note;

  /// Why this source is kept on record but not used, or null if it is used.
  /// An excluded source never shapes its band.
  final String? excluded;

  bool get used => excluded == null;

  /// The lowest score this source might call positive.
  int get earliestPositive => rule == CutoffRule.above ? value + 1 : value;

  /// The lowest score this source certainly calls positive, however its
  /// wording is read.
  int get certainPositive => rule == CutoffRule.atOrAbove ? value : value + 1;
}

/// A screening band for the total or one subscale, built from every
/// source's cut-off.
///
/// The sources do not agree on a single threshold, so the band does not
/// pick one. A score is negative only where every source calls it negative,
/// positive only where every source calls it positive, and inconclusive in
/// between: the app abstains there because the literature disagrees.
class CutoffBand {
  const CutoffBand({
    required this.scope,
    required this.negativeAtOrBelow,
    required this.positiveAtOrAbove,
    required this.sources,
  });

  static const String total = 'total';

  /// [total] or a subscale id.
  final String scope;
  final int negativeAtOrBelow;
  final int positiveAtOrAbove;

  /// Every source on record, including any excluded ones.
  final List<CutoffSource> sources;

  /// The sources the band is built from.
  List<CutoffSource> get usedSources => [
    for (final s in sources)
      if (s.used) s,
  ];

  /// The scores reported as inconclusive, or null where the sources agree
  /// closely enough to leave no gap.
  ({int from, int to})? get inconclusive =>
      positiveAtOrAbove - negativeAtOrBelow > 1
      ? (from: negativeAtOrBelow + 1, to: positiveAtOrAbove - 1)
      : null;

  /// The sources that set the negative boundary.
  List<CutoffSource> get lowerSources => [
    for (final s in usedSources)
      if (s.earliestPositive == negativeAtOrBelow + 1) s,
  ];

  /// The sources that set the positive boundary.
  List<CutoffSource> get upperSources => [
    for (final s in usedSources)
      if (s.certainPositive == positiveAtOrAbove) s,
  ];

  /// Every source the band is built from has been checked against its
  /// paper.
  bool get checked => usedSources.every((s) => s.status == Evidence.paper);
}

class Instrument {
  const Instrument({
    required this.id,
    required this.shortName,
    required this.name,
    required this.citation,
    required this.doi,
    required this.citationProvenance,
    required this.version,
    required this.versionProvenance,
    required this.timeFrame,
    required this.timeFrameProvenance,
    required this.scaleProvenance,
    required this.subscales,
    required this.subscaleProvenance,
    required this.reverseProvenance,
    required this.composites,
    required this.primaryScore,
    this.crossCheckScore,
    required this.items,
    required this.cutoffs,
    required this.references,
    required this.instructions,
    required this.instructionsProvenance,
    required this.sharedAnchorProvenance,
  });

  final String id;
  final String shortName;
  final String name;
  final String citation;
  final String doi;
  final Provenance citationProvenance;
  final String version;
  final Provenance versionProvenance;
  final String? timeFrame;
  final Provenance timeFrameProvenance;
  final Provenance scaleProvenance;
  final List<Subscale> subscales;
  final Provenance subscaleProvenance;
  final Provenance reverseProvenance;
  final List<Composite> composites;

  /// The score this instrument screens on: [CutoffBand.total], a subscale
  /// id or a composite id.
  final String primaryScore;

  /// A second score of this instrument that can make the primary result
  /// inconclusive when the two clearly disagree, or null. For the OCI-R it
  /// is the OCI-4, scored from the same answers.
  final String? crossCheckScore;

  /// In published order.
  final List<Item> items;
  final List<CutoffBand> cutoffs;

  /// Full references cited by the cut-off sources, by key.
  final Map<String, String> references;

  /// Respondent instructions, or null until copied from the paper.
  final String? instructions;
  final Provenance instructionsProvenance;

  /// Provenance of the shared response wording; null where each item has
  /// its own wording.
  final Provenance? sharedAnchorProvenance;

  /// Highest possible total score.
  int get maxTotal => items.fold(0, (sum, item) => sum + item.scale.max);

  /// Every score this instrument produces: the total, each subscale and
  /// each composite.
  List<String> get scopes => [
    CutoffBand.total,
    for (final sub in subscales) sub.id,
    for (final composite in composites) composite.id,
  ];

  /// The items that make up a score. Throws [ArgumentError] for an unknown
  /// scope.
  List<Item> itemsIn(String scope) =>
      _itemsIn(scope, items, composites) ??
      (throw ArgumentError.value(scope, 'scope', 'not a score of $id'));

  /// Highest possible value of a score.
  int maxScore(String scope) =>
      itemsIn(scope).fold(0, (sum, item) => sum + item.scale.max);

  /// What is still needed before the app may show this instrument to
  /// anyone: wording that is missing or not yet checked against the paper.
  List<String> get missingWording => [
    if (instructions == null || instructionsProvenance.status != Evidence.paper)
      'instructions',
    if (sharedAnchorProvenance case final shared?)
      if (shared.status != Evidence.paper ||
          !items.first.scale.hasEndpointWording)
        'response wording',
    for (final item in items) ...[
      if (!item.usable) 'item ${item.number} text',
      if (sharedAnchorProvenance == null && !item.scale.hasEndpointWording)
        'item ${item.number} response wording',
    ],
  ];

  /// Every item, the instructions and the response wording are present and
  /// checked against the paper.
  bool get isComplete => missingWording.isEmpty;

  /// Structural facts not yet checked against the paper, including every
  /// cut-off band.
  List<String> get unverifiedFacts => [
    ...unverifiedStructure,
    for (final band in cutoffs)
      if (!band.checked) 'cut-off band (${band.scope})',
  ];

  /// The facts every score depends on (items, subscales, reverse scoring,
  /// composites) that are not yet checked against the paper. Excludes the
  /// cut-off bands, which only matter to the score they apply to.
  List<String> get unverifiedStructure => [
    for (final (fact, provenance) in [
      ('citation', citationProvenance),
      ('version', versionProvenance),
      ('time frame', timeFrameProvenance),
      ('response scale', scaleProvenance),
      ('subscale membership', subscaleProvenance),
      ('reverse-scored items', reverseProvenance),
      for (final composite in composites)
        ('composite ${composite.id}', composite.provenance),
    ])
      if (provenance.status != Evidence.paper) fact,
  ];

  /// Reads an instrument from its structure file and, if present, its text
  /// file (both already decoded from JSON). Throws
  /// [InstrumentFormatException] if either is malformed or they disagree.
  factory Instrument.fromJson(
    Map<String, Object?> structure, {
    Map<String, Object?>? text,
  }) {
    final s = _Reader(structure, 'structure');
    if (s.integer('schemaVersion') != 1) {
      throw const InstrumentFormatException('unsupported schemaVersion');
    }
    final id = s.string('id');
    final itemCount = s.integer('itemCount');
    if (itemCount < 1) throw InstrumentFormatException('$id: itemCount < 1');
    final numbers = {for (var n = 1; n <= itemCount; n++) n};

    final scaleJson = s.object('scale');
    final min = scaleJson.integer('min');
    final max = scaleJson.integer('max');
    if (min >= max) throw InstrumentFormatException('$id: scale min >= max');

    // Subscales list their items, as published scoring keys do. Each item
    // must belong to exactly one.
    final subscaleJson = s.object('subscales');
    final subscales = <Subscale>[];
    final subscaleOf = <int, String>{};
    for (final sub in subscaleJson.objects('list')) {
      final subId = sub.string('id');
      if (subscales.any((other) => other.id == subId)) {
        throw InstrumentFormatException('$id: subscale $subId listed twice');
      }
      final items = sub.integers('items');
      for (final n in items) {
        if (!numbers.contains(n)) {
          throw InstrumentFormatException('$id: $subId lists item $n');
        }
        if (subscaleOf[n] case final other?) {
          throw InstrumentFormatException(
            '$id: item $n is in both $other and $subId',
          );
        }
        subscaleOf[n] = subId;
      }
      subscales.add(
        Subscale(id: subId, name: sub.string('name'), itemNumbers: items),
      );
    }
    final orphans = numbers.difference(subscaleOf.keys.toSet());
    if (orphans.isNotEmpty) {
      throw InstrumentFormatException(
        '$id: items ${orphans.toList()..sort()} are in no subscale',
      );
    }

    final reverseJson = s.object('reverseScored');
    final reverse = reverseJson.integers('items').toSet();
    if (reverse.length != reverseJson.integers('items').length ||
        !numbers.containsAll(reverse)) {
      throw InstrumentFormatException('$id: bad reverseScored items');
    }

    final words = _Wording.read(text, id, numbers, min, max);
    final prefix = s.string('itemIdPrefix');
    final items = [
      for (final n in numbers)
        Item(
          id: '$prefix${n.toString().padLeft(2, '0')}',
          number: n,
          subscaleId: subscaleOf[n]!,
          reverse: reverse.contains(n),
          text: words.items[n]?.text,
          scale: ResponseScale(
            min: min,
            max: max,
            anchors: words.items[n]?.anchors ?? words.sharedAnchors,
          ),
          wording: words.items[n]?.provenance ?? Provenance.missing,
        ),
    ];

    final references = {
      for (final MapEntry(:key, :value)
          in (s.optionalObject('references')?.raw ?? const {}).entries)
        key: switch (value) {
          final String text => text,
          _ => throw InstrumentFormatException('$id: reference $key not text'),
        },
    };

    final composites = <Composite>[];
    for (final c in s.optionalObjects('composites')) {
      final compositeId = c.string('id');
      final taken = [CutoffBand.total, ...subscales.map((sub) => sub.id)];
      if (taken.contains(compositeId) ||
          composites.any((other) => other.id == compositeId)) {
        throw InstrumentFormatException('$id: score id $compositeId is taken');
      }
      // Either whole subscales or listed items, never both.
      final bySubscale = c.raw['subscales'] != null;
      if (bySubscale == (c.raw['items'] != null)) {
        throw InstrumentFormatException(
          '$id: composite $compositeId needs subscales or items, not both',
        );
      }
      final parts = bySubscale ? c.strings('subscales') : const <String>[];
      final itemNumbers = bySubscale ? const <int>[] : c.integers('items');
      final members = bySubscale ? parts.length : itemNumbers.length;
      final unique = bySubscale
          ? parts.toSet().length == parts.length
          : itemNumbers.toSet().length == itemNumbers.length;
      final known = bySubscale
          ? parts.every((part) => subscales.any((sub) => sub.id == part))
          : itemNumbers.every(numbers.contains);
      if (members == 0 || !unique || !known) {
        throw InstrumentFormatException(
          '$id: composite $compositeId has bad members',
        );
      }
      composites.add(
        Composite(
          id: compositeId,
          name: c.string('name'),
          subscaleIds: parts,
          itemNumbers: itemNumbers,
          provenance: c.provenance(),
        ),
      );
    }

    final primaryScore = s.optionalString('primaryScore') ?? CutoffBand.total;
    if (_itemsIn(primaryScore, items, composites) == null) {
      throw InstrumentFormatException(
        '$id: primaryScore $primaryScore is not a score',
      );
    }
    final crossCheckScore = s.optionalString('crossCheckScore');
    if (crossCheckScore != null &&
        (crossCheckScore == primaryScore ||
            _itemsIn(crossCheckScore, items, composites) == null)) {
      throw InstrumentFormatException(
        '$id: crossCheckScore $crossCheckScore is not a second score',
      );
    }

    final cutoffs = <CutoffBand>[];
    for (final c in s.objects('cutoffs')) {
      final scope = c.string('scope');
      final scopeItems = _itemsIn(scope, items, composites);
      if (scopeItems == null) {
        throw InstrumentFormatException('$id: cut-off for unknown $scope');
      }
      final sources = [
        for (final src in c.objects('sources'))
          CutoffSource(
            value: src.integer('value'),
            rule: switch (src.string('rule')) {
              'atOrAbove' => CutoffRule.atOrAbove,
              'above' => CutoffRule.above,
              'unstated' => CutoffRule.unstated,
              final other => throw InstrumentFormatException(
                '$id: unknown cut-off rule "$other"',
              ),
            },
            reference: src.string('reference'),
            status: src.provenance().status,
            note: src.optionalString('note'),
            excluded: src.optionalString('excluded'),
          ),
      ];
      final used = [
        for (final src in sources)
          if (src.used) src,
      ];
      if (used.isEmpty) {
        throw InstrumentFormatException(
          '$id: cut-off $scope has no sources in use',
        );
      }
      for (final src in sources) {
        if (!references.containsKey(src.reference)) {
          throw InstrumentFormatException(
            '$id: cut-off $scope cites unknown reference ${src.reference}',
          );
        }
      }
      // The zones follow from the sources; the file states them too, so a
      // reader can see them, and must agree.
      final negative =
          used.map((src) => src.earliestPositive).reduce(math.min) - 1;
      final positive = used.map((src) => src.certainPositive).reduce(math.max);
      if (c.integer('negativeAtOrBelow') != negative ||
          c.integer('positiveAtOrAbove') != positive) {
        throw InstrumentFormatException(
          '$id: cut-off $scope should be negative <= $negative and '
          'positive >= $positive, from its sources',
        );
      }
      final ceiling = scopeItems.fold(0, (sum, item) => sum + item.scale.max);
      if (negative < 0 || positive > ceiling) {
        throw InstrumentFormatException('$id: cut-off $scope out of range');
      }
      cutoffs.add(
        CutoffBand(
          scope: scope,
          negativeAtOrBelow: negative,
          positiveAtOrAbove: positive,
          sources: sources,
        ),
      );
    }

    final citation = s.object('citation');
    final version = s.object('version');
    final timeFrame = s.object('timeFrame');
    return Instrument(
      id: id,
      shortName: s.string('shortName'),
      name: s.string('name'),
      citation: citation.string('text'),
      doi: citation.string('doi'),
      citationProvenance: citation.provenance(),
      version: version.string('value'),
      versionProvenance: version.provenance(),
      timeFrame: timeFrame.optionalString('value'),
      timeFrameProvenance: timeFrame.provenance(),
      scaleProvenance: scaleJson.provenance(),
      subscales: subscales,
      subscaleProvenance: subscaleJson.provenance(),
      reverseProvenance: reverseJson.provenance(),
      composites: composites,
      primaryScore: primaryScore,
      crossCheckScore: crossCheckScore,
      items: items,
      cutoffs: cutoffs,
      references: references,
      instructions: words.instructions,
      instructionsProvenance: words.instructionsProvenance,
      sharedAnchorProvenance: words.sharedAnchorProvenance,
    );
  }
}

/// The items in [scope] (the total, a subscale or a composite), or null if
/// [scope] is not a score of this instrument.
List<Item>? _itemsIn(
  String scope,
  List<Item> items,
  List<Composite> composites,
) {
  if (scope == CutoffBand.total) return items;
  final composite = composites.where((c) => c.id == scope).firstOrNull;
  final found = [
    for (final item in items)
      if (composite == null
          ? item.subscaleId == scope
          : composite.subscaleIds.contains(item.subscaleId) ||
                composite.itemNumbers.contains(item.number))
        item,
  ];
  return found.isEmpty ? null : found;
}

class InstrumentFormatException implements Exception {
  const InstrumentFormatException(this.message);

  final String message;

  @override
  String toString() => 'InstrumentFormatException: $message';
}

/// The contents of a text file, or empty placeholders when there is none.
class _Wording {
  const _Wording({
    required this.instructions,
    required this.instructionsProvenance,
    required this.sharedAnchors,
    required this.sharedAnchorProvenance,
    required this.items,
  });

  final String? instructions;
  final Provenance instructionsProvenance;
  final Map<int, String?> sharedAnchors;
  final Provenance? sharedAnchorProvenance;
  final Map<
    int,
    ({String? text, Map<int, String?>? anchors, Provenance provenance})
  >
  items;

  static _Wording read(
    Map<String, Object?>? json,
    String id,
    Set<int> numbers,
    int min,
    int max,
  ) {
    if (json == null) {
      return const _Wording(
        instructions: null,
        instructionsProvenance: Provenance.missing,
        sharedAnchors: {},
        sharedAnchorProvenance: null,
        items: {},
      );
    }
    final t = _Reader(json, 'text');
    if (t.integer('schemaVersion') != 1) {
      throw const InstrumentFormatException('text: unsupported schemaVersion');
    }
    if (t.string('instrument') != id) {
      throw InstrumentFormatException('text file is not for $id');
    }

    Map<int, String?> anchors(_Reader r, String key) {
      final map = r.object(key).raw;
      return {
        for (final MapEntry(:key, :value) in map.entries)
          _point(key, id, min, max): switch (value) {
            null => null,
            final String s => s,
            _ => throw InstrumentFormatException('$id: anchor $key not text'),
          },
      };
    }

    final instructions = t.object('instructions');
    final shared = t.optionalObject('scaleAnchors');
    final items =
        <
          int,
          ({String? text, Map<int, String?>? anchors, Provenance provenance})
        >{};
    for (final item in t.objects('items')) {
      final n = item.integer('number');
      if (!numbers.contains(n) || items.containsKey(n)) {
        throw InstrumentFormatException('$id: text file has item $n');
      }
      items[n] = (
        text: item.optionalString('text'),
        anchors: item.optionalObject('anchors') == null
            ? null
            : anchors(item, 'anchors'),
        provenance: item.provenance(),
      );
    }
    if (items.length != numbers.length) {
      throw InstrumentFormatException(
        '$id: text file has ${items.length} of ${numbers.length} items',
      );
    }
    return _Wording(
      instructions: instructions.optionalString('text'),
      instructionsProvenance: instructions.provenance(),
      sharedAnchors: shared == null ? const {} : anchors(shared, 'text'),
      sharedAnchorProvenance: shared?.provenance(),
      items: items,
    );
  }

  static int _point(String key, String id, int min, int max) {
    final point = int.tryParse(key);
    if (point == null || point < min || point > max) {
      throw InstrumentFormatException('$id: anchor point "$key" off the scale');
    }
    return point;
  }
}

/// Typed access to decoded JSON, naming the field in every error.
class _Reader {
  const _Reader(this.raw, this.path);

  final Map<String, Object?> raw;
  final String path;

  Never _bad(String key, String expected) => throw InstrumentFormatException(
    '$path.$key: expected $expected, found ${raw[key]}',
  );

  String string(String key) => switch (raw[key]) {
    final String v => v,
    _ => _bad(key, 'text'),
  };

  String? optionalString(String key) => switch (raw[key]) {
    null => null,
    final String v => v,
    _ => _bad(key, 'text or null'),
  };

  int integer(String key) => switch (raw[key]) {
    final int v => v,
    _ => _bad(key, 'a whole number'),
  };

  List<int> integers(String key) => switch (raw[key]) {
    final List<Object?> v when v.every((e) => e is int) => v.cast<int>(),
    _ => _bad(key, 'a list of whole numbers'),
  };

  _Reader object(String key) => switch (raw[key]) {
    final Map<String, Object?> v => _Reader(v, '$path.$key'),
    _ => _bad(key, 'an object'),
  };

  _Reader? optionalObject(String key) => raw[key] == null ? null : object(key);

  List<String> strings(String key) => switch (raw[key]) {
    final List<Object?> v when v.every((e) => e is String) => v.cast<String>(),
    _ => _bad(key, 'a list of text'),
  };

  List<_Reader> optionalObjects(String key) =>
      raw[key] == null ? const [] : objects(key);

  List<_Reader> objects(String key) => switch (raw[key]) {
    final List<Object?> v => [
      for (final (i, e) in v.indexed)
        if (e is Map<String, Object?>)
          _Reader(e, '$path.$key[$i]')
        else
          _bad(key, 'a list of objects'),
    ],
    _ => _bad(key, 'a list'),
  };

  Provenance provenance() => Provenance(switch (raw['status']) {
    'unverified' => Evidence.unverified,
    'secondary' => Evidence.secondary,
    'paper' => Evidence.paper,
    _ => _bad('status', '"unverified", "secondary" or "paper"'),
  }, optionalString('source'));
}
