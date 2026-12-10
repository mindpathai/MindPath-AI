/// Deterministic scoring of a completed questionnaire (Module 5, Stage 2).
///
/// Turns a person's answers into scores, and places a score in its cut-off
/// band. There is no model and no randomness: the same answers always give
/// the same result.
///
/// What this does not do:
/// - choose which questions to ask (the adaptive IRT engine, Stage 3);
/// - show anything (the screens, Stage 4);
/// - fill in missing answers. A questionnaire with any answer missing is
///   refused, not prorated.
///
/// Pure Dart with no Flutter import, so it can be tested without a UI.
library;

import 'package:mindpath_ai/scoring/instrument.dart';

/// Where a score falls in its band.
enum Zone {
  /// Every source calls this score negative.
  negative,

  /// The published sources disagree about this score, so the app does not
  /// call it.
  inconclusive,

  /// Every source calls this score positive.
  positive,
}

/// Places [score] in [band].
Zone zoneOf(CutoffBand band, int score) {
  if (score <= band.negativeAtOrBelow) return Zone.negative;
  if (score >= band.positiveAtOrAbove) return Zone.positive;
  return Zone.inconclusive;
}

/// Every score of one completed instrument: the total, each subscale and
/// each composite.
class ScoreSheet {
  const ScoreSheet._(this.instrument, this.scores);

  /// Scores [answers], which map each item id (for example `sir_02`) to the
  /// response point chosen.
  ///
  /// Reverse-scored items count as `min + max - answer`, so on a 0-4 scale
  /// an answer of 0 counts 4. Throws [ScoringException] if any item is
  /// unanswered, an answer names an item the instrument does not have, or
  /// an answer is off the scale.
  factory ScoreSheet.score(Instrument instrument, Map<String, int> answers) {
    final byId = {for (final item in instrument.items) item.id: item};
    final unknown = answers.keys.where((id) => !byId.containsKey(id));
    if (unknown.isNotEmpty) {
      throw ScoringException(
        '${instrument.id}: answers for items it does not have: '
        '${unknown.join(', ')}',
      );
    }
    final missing = byId.keys.where((id) => !answers.containsKey(id));
    if (missing.isNotEmpty) {
      throw ScoringException(
        '${instrument.id}: unanswered items: ${missing.join(', ')}',
      );
    }

    final points = <String, int>{};
    for (final item in instrument.items) {
      final answer = answers[item.id]!;
      final scale = item.scale;
      if (answer < scale.min || answer > scale.max) {
        throw ScoringException(
          '${instrument.id}: ${item.id} answered $answer, outside '
          '${scale.min}-${scale.max}',
        );
      }
      points[item.id] = item.reverse ? scale.min + scale.max - answer : answer;
    }

    return ScoreSheet._(instrument, {
      for (final scope in instrument.scopes)
        scope: instrument
            .itemsIn(scope)
            .fold(0, (sum, item) => sum + points[item.id]!),
    });
  }

  final Instrument instrument;

  /// By scope: [CutoffBand.total], each subscale id and each composite id.
  final Map<String, int> scores;

  int operator [](String scope) =>
      scores[scope] ??
      (throw ArgumentError.value(scope, 'scope', 'not a score'));

  /// [scope] placed in its band. Throws [ScoringException] if the
  /// instrument has no band for it (for example the 18-item OCI-R total).
  Screen screen(String scope) {
    final bands = instrument.cutoffs.where((band) => band.scope == scope);
    if (bands.isEmpty) {
      throw ScoringException('${instrument.id}: no cut-off band for $scope');
    }
    return Screen._(instrument, bands.single, this[scope]);
  }

  /// The score this instrument screens on, placed in its band.
  Screen get primary => screen(instrument.primaryScore);

  /// [primary], checked against the instrument's own cross-check score
  /// where it has one (the OCI-R's OCI-4, scored from the same answers).
  CrossCheckedScreen get checkedPrimary =>
      CrossCheckedScreen(primary, switch (instrument.crossCheckScore) {
        final scope? => screen(scope),
        null => null,
      });
}

/// One score placed in its band: the only thing in the app that carries a
/// screening zone.
///
/// The constructor is private on purpose. A [Screen] can only come from
/// [ScoreSheet.screen], which means from a complete set of answers summed
/// item by item. Nothing else (an IRT ability estimate, a predicted score,
/// a number typed into a test) can be turned into a screening result. The
/// calibrated IRT parameters in ml/irt/ are for the adaptive demonstration
/// only, and this is what stops them reaching a user as a result.
class Screen {
  Screen._(this.instrument, this.band, this.score) : zone = zoneOf(band, score);

  final Instrument instrument;
  final CutoffBand band;
  final int score;
  final Zone zone;

  String get scope => band.scope;

  /// Everything this result rests on has been checked against the papers:
  /// the item wording, the structure behind the score, and every source
  /// behind its band. The app must not present a result where this is
  /// false.
  bool get evidenceChecked =>
      instrument.isComplete &&
      instrument.unverifiedStructure.isEmpty &&
      band.checked;
}

/// A screen checked against a second score that measures the same thing.
///
/// [primary] decides the result. [check] can only make it inconclusive: if
/// the two clearly disagree (one in its positive zone, the other in its
/// negative zone), the result is inconclusive. That is the channel-
/// disagreement rule in CLAUDE.md, applied to two scores. Used for:
/// - hoarding: the SI-R total is primary, the OCI-R's OCI-HD is the check;
/// - OCD: the OCI-OCD is primary, the OCI-4 (same answers) is the check.
class CrossCheckedScreen {
  const CrossCheckedScreen(this.primary, this.check);

  final Screen primary;

  /// Null when the person did not take the checking instrument.
  final Screen? check;

  /// The primary and the check land on opposite sides.
  bool get disagree => switch ((primary.zone, check?.zone)) {
    (Zone.positive, Zone.negative) || (Zone.negative, Zone.positive) => true,
    _ => false,
  };

  Zone get zone => disagree ? Zone.inconclusive : primary.zone;

  bool get evidenceChecked =>
      primary.evidenceChecked && (check?.evidenceChecked ?? true);
}

class ScoringException implements Exception {
  const ScoringException(this.message);

  final String message;

  @override
  String toString() => 'ScoringException: $message';
}
