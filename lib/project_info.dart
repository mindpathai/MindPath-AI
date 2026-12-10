/// Facts about the project itself, shown on the About screen.
///
/// The one place they are written in the app. README.md repeats the team
/// and supervisor lines; keep the two in step.
abstract final class ProjectInfo {
  /// The short name, used wherever space is tight.
  static const String name = 'MindPath AI';

  /// The full title, exactly as in the approved Long Proposal.
  static const String title =
      'MindPath AI: An Explainable AI System for Preliminary Screening and '
      'Self-Support in Obsessive-Compulsive Disorder and Hoarding Disorder';

  /// Team members with their SZABIST registration numbers.
  static const List<({String name, String regNo})> members = [
    (name: 'Abdul Momin Abbasi', regNo: '23108102'),
    (name: 'Waasay Tariq', regNo: '23108147'),
    (name: 'Samama Zubair', regNo: '23108141'),
  ];

  static const String supervisor = 'Mr. Syed Muhammad Muslim Rizvi';

  static const String programme =
      'BS Artificial Intelligence, Department of Robotics & AI, '
      'SZABIST University Islamabad, Fall 2026';

  /// Update at each FYP evaluation.
  static const String phase = 'P1 Final';
}
