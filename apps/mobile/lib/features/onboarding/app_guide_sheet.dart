import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../branches/victorio_near_me_sheet.dart';

/// Compact frosted bottom-right onboarding button that disappears after 5/5 tasks.
class AppGuideFloatingButton extends StatelessWidget {
  const AppGuideFloatingButton({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    if (state.isOnboardingComplete) {
      return const SizedBox.shrink();
    }

    final s = VabcStrings.of(context);
    final done = state.completedOnboardingCount;
    const total = 5;
    final highContrast = MediaQuery.highContrastOf(context);

    final badge = Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: highContrast
            ? VabcColors.navyDark
            : VabcColors.navy.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VabcColors.mint, width: 1.4),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: VabcColors.navyDark.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            CupertinoIcons.compass,
            size: 18,
            color: VabcColors.mint,
          ),
          const SizedBox(width: 7),
          Text(
            s.guideButton(done, total),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontFeatures: VabcTheme.tabular,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return TactilePress(
      onTap: () => showAppGuideSheet(context, state),
      pressScale: 0.95,
      child: highContrast
          ? badge
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: badge,
              ),
            ),
    );
  }
}

/// Opens the 5-step interactive "Get to Know Victorio ABC" checklist.
Future<void> showAppGuideSheet(BuildContext context, VabcAppState state) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => _AppGuideSheet(state: state),
  );
}

class _AppGuideSheet extends StatelessWidget {
  const _AppGuideSheet({required this.state});

  final VabcAppState state;

  void _navigateForStep(BuildContext context, OnboardingStep step) {
    Navigator.of(context).pop();
    switch (step) {
      case OnboardingStep.viewQrPass:
        state.setTab(1);
      case OnboardingStep.tryWoundCheck:
        state.setTab(2);
      case OnboardingStep.findNearMe:
        openVictorioNearMe(context, state, allowBooking: true);
      case OnboardingStep.completeMedicalInfo:
        state.setTab(4);
      case OnboardingStep.checkVisits:
        state.setTab(3);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;
        final done = state.completedOnboardingCount;
        final total = OnboardingStep.values.length;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                VabcSheetChrome(
                  title: s.guideSheetTitle(done, total),
                  subtitle: s.guideSheetSubtitle,
                ),
                const SizedBox(height: 12),
                VabcSegmentedProgressBar(completed: done, total: total),
                const SizedBox(height: 14),
                ...OnboardingStep.values.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final step = entry.value;
                  final isDone = state.completedOnboardingSteps.contains(step);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VabcCard(
                      padding: const EdgeInsets.all(13),
                      backgroundColor: isDone ? p.mintSoft : p.surface,
                      borderColor: isDone ? VabcColors.mint : null,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            isDone
                                ? CupertinoIcons.check_mark_circled_solid
                                : CupertinoIcons.circle,
                            color: isDone ? p.mintText : p.navyText,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '$idx. ${s.onboardingTitle(step)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        color: isDone ? p.mintText : p.heading,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.onboardingSubtitle(step),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (!isDone)
                            TextButton(
                              onPressed: () => _navigateForStep(context, step),
                              style: TextButton.styleFrom(
                                foregroundColor: p.ceruleanText,
                              ),
                              child: Text(s.onboardingAction(step)),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
