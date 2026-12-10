/// What the app says about a screening result (Module 5 -> Module 8 report).
///
/// One place for this wording, so every screen says the same thing. Rules:
/// - never a diagnosis, and never "you are fine";
/// - "inconclusive" is never a dead end: it says the result could not be
///   called, that this does not rule anything out, and to speak to a
///   professional if concerned;
/// - every message ends by naming what this is: preliminary screening.
library;

import 'package:mindpath_ai/scoring/scoring.dart';

/// Why a result came out inconclusive.
enum InconclusiveReason {
  /// The score sits where the published cut-offs disagree.
  sourcesDisagree,

  /// Two measures of the same thing point in opposite directions (for
  /// example the OCI-OCD and the OCI-4).
  measuresDisagree,
}

/// A headline and a body for one result.
typedef ResultWording = ({String headline, String body});

const String kScreeningNotDiagnosis =
    'This is a preliminary screening, not a medical diagnosis.';

const String _talkToSomeone =
    'If you are worried about how you feel, please speak to a doctor, '
    'psychologist or counsellor.';

/// The wording for [zone] about [condition] (for example "OCD" or
/// "hoarding"). Pass [reason] when the zone is inconclusive.
ResultWording resultWording(
  Zone zone, {
  required String condition,
  InconclusiveReason reason = InconclusiveReason.sourcesDisagree,
}) => switch (zone) {
  Zone.inconclusive => (
    headline: 'We could not call this result',
    body:
        '${switch (reason) {
          InconclusiveReason.sourcesDisagree => 'Your answers fall in a range where the published research does not agree',
          InconclusiveReason.measuresDisagree => 'Two measures taken from your answers point in different directions',
        }}, so MindPath AI will not say whether they point to $condition or '
        'not. This does not rule anything out. $_talkToSomeone '
        '$kScreeningNotDiagnosis',
  ),
  Zone.positive => (
    headline: 'Your answers suggest talking to a professional about $condition',
    body:
        'Your answers are in the range where further assessment is '
        'recommended. Only a professional can tell you what they mean. '
        '$kScreeningNotDiagnosis',
  ),
  Zone.negative => (
    headline: 'Your answers are below the screening range for $condition',
    body:
        'This does not rule anything out: screening questionnaires can miss '
        'people. $_talkToSomeone $kScreeningNotDiagnosis',
  ),
};
