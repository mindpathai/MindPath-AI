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

enum Comparison { above, atOrAbove }

/// A screening cut-off for the total or for one subscale.
///
/// [low] and [high] differ while sources disagree; such a cut-off is
/// unresolved and must not be used.
class Cutoff {
  const Cutoff({
    required this.scope,
    required this.low,
    required this.high,
    required this.comparison,
    required this.provenance,
    required this.note,
  });

  static const String total = 'total';

  /// [total] or a subscale id.
  final String scope;
  final int low;
  final int high;

  /// Null while it is unknown whether the rule is "above" or "at or above".
  final Comparison? comparison;
  final Provenance provenance;
  final String? note;

  bool get resolved =>
      low == high && comparison != null && provenance.status == Evidence.paper;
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
    required this.items,
    required this.cutoffs,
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

  /// In published order.
  final List<Item> items;
  final List<Cutoff> cutoffs;

  /// Respondent instructions, or null until copied from the paper.
  final String? instructions;
  final Provenance instructionsProvenance;

  /// Provenance of the shared response wording; null where each item has
  /// its own wording.
  final Provenance? sharedAnchorProvenance;

  /// Highest possible total score.
  int get maxTotal => items.fold(0, (sum, item) => sum + item.scale.max);

  /// Highest possible score on one subscale.
  int maxSubscale(String subscaleId) => items
      .where((item) => item.subscaleId == subscaleId)
      .fold(0, (sum, item) => sum + item.scale.max);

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

  /// Structural facts not yet checked against the paper.
  List<String> get unverifiedFacts => [
    for (final (fact, provenance) in [
      ('citation', citationProvenance),
      ('version', versionProvenance),
      ('time frame', timeFrameProvenance),
      ('response scale', scaleProvenance),
      ('subscale membership', subscaleProvenance),
      ('reverse-scored items', reverseProvenance),
      for (final cutoff in cutoffs)
        ('cut-off (${cutoff.scope})', cutoff.provenance),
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

    final cutoffs = [
      for (final c in s.objects('cutoffs'))
        Cutoff(
          scope: c.string('scope'),
          low: c.integer('low'),
          high: c.integer('high'),
          comparison: switch (c.optionalString('comparison')) {
            null => null,
            'above' => Comparison.above,
            'atOrAbove' => Comparison.atOrAbove,
            final other => throw InstrumentFormatException(
              '$id: unknown comparison "$other"',
            ),
          },
          provenance: c.provenance(),
          note: c.optionalString('note'),
        ),
    ];
    for (final c in cutoffs) {
      final isTotal = c.scope == Cutoff.total;
      if (!isTotal && !subscales.any((sub) => sub.id == c.scope)) {
        throw InstrumentFormatException('$id: cut-off for unknown ${c.scope}');
      }
      final ceiling = items
          .where((item) => isTotal || item.subscaleId == c.scope)
          .fold(0, (sum, item) => sum + item.scale.max);
      if (c.low < 0 || c.low > c.high || c.high > ceiling) {
        throw InstrumentFormatException('$id: cut-off ${c.scope} out of range');
      }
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
      items: items,
      cutoffs: cutoffs,
      instructions: words.instructions,
      instructionsProvenance: words.instructionsProvenance,
      sharedAnchorProvenance: words.sharedAnchorProvenance,
    );
  }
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
