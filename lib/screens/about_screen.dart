import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:mindpath_ai/project_info.dart';
import 'package:mindpath_ai/routes/app_router.dart';
import 'package:mindpath_ai/theme/app_colors.dart';
import 'package:mindpath_ai/theme/app_tokens.dart';
import 'package:mindpath_ai/theme/app_typography.dart';
import 'package:mindpath_ai/widgets/ambient_background.dart';
import 'package:mindpath_ai/widgets/app_card.dart';
import 'package:mindpath_ai/widgets/layout.dart';

/// The project's title, team, supervisor and current phase, opened from
/// the You tab. Everything shown comes from [ProjectInfo].
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    const members = ProjectInfo.members;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: ContentWidth(
            child: ScreenScroll(
              children: [
                ScreenTopBar(title: 'About', onBack: () => _back(context)),
                const SizedBox(height: AppSpace.s18),
                Semantics(
                  header: true,
                  child: Text(ProjectInfo.title, style: AppTypography.heading),
                ),
                const SizedBox(height: AppSpace.s8),
                Text(
                  ProjectInfo.programme,
                  style: AppTypography.small.copyWith(color: AppColors.ink2),
                ),
                const SizedBox(height: AppSpace.s24),
                const _SectionLabel('TEAM'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s16,
                    vertical: AppSpace.s6,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < members.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: AppSizes.hairline,
                            thickness: AppSizes.hairline,
                            color: AppColors.line2,
                          ),
                        _MemberRow(
                          name: members[i].name,
                          regNo: members[i].regNo,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s18),
                const _SectionLabel('SUPERVISOR'),
                AppCard(
                  child: Text(
                    ProjectInfo.supervisor,
                    style: AppTypography.bodySemi,
                  ),
                ),
                const SizedBox(height: AppSpace.s18),
                const _SectionLabel('CURRENT PHASE'),
                AppCard(
                  child: Text(ProjectInfo.phase, style: AppTypography.bodySemi),
                ),
                const SizedBox(height: AppSpace.s18),
                const NoteText(kNoDiagnosisNote),
                const SizedBox(height: AppSpace.s26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  /// Pass upper-cased text, as [AppTypography.eyebrow] expects.
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Semantics(
        header: true,
        child: Text(text, style: AppTypography.eyebrow),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.name, required this.regNo});

  final String name;
  final String regNo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$name, registration number $regNo',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          children: [
            Expanded(child: Text(name, style: AppTypography.bodySemi)),
            const SizedBox(width: AppSpace.s12),
            Text(
              regNo,
              style: AppTypography.small.copyWith(color: AppColors.ink2),
            ),
          ],
        ),
      ),
    );
  }
}
