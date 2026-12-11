import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/doh_category_badge.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

/// Cross-branch PEP Multi-Dose Stepper view inside Visits (Goal Gradient + Von Restorff).
class PepScheduleView extends StatelessWidget {
  const PepScheduleView({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final doses = state.pepDoses;
    final completed = state.completedDosesCount;
    final total = doses.length;
    final pct = total > 0 ? ((completed * 100) / total).round() : 100;
    final remaining = (total - completed).clamp(0, total);
    final hasDue = doses.any((d) => d.status == PepDoseStatus.dueToday);

    return ListView(
      padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
      children: <Widget>[
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      s.activePepRegimen,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InlineStatusLabel(
                    label: s.dosesCountBadge(completed, total),
                    color: p.mintText,
                    icon: Icons.vaccines_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                remaining > 0
                    ? s.goalProgressCaption(pct, remaining)
                    : s.goalCompleteCaption,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: p.heading,
                      fontWeight: FontWeight.w600,
                      fontFeatures: VabcTheme.tabular,
                    ),
              ),
              const SizedBox(height: 10),
              VabcSegmentedProgressBar(
                completed: completed,
                total: total,
                activeIndex: hasDue ? completed : null,
              ),
              const SizedBox(height: 12),
              const DohCategoryBadge(
                category: VabcAppState.verifiedRegimenCategory,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < doses.length; i++)
          _PepStepperNode(
            dose: doses[i],
            isLast: i == doses.length - 1,
            onShowQr: () => state.setTab(1),
          ),
      ],
    );
  }
}

class _PepStepperNode extends StatelessWidget {
  const _PepStepperNode({
    required this.dose,
    required this.isLast,
    required this.onShowQr,
  });

  final PepDose dose;
  final bool isLast;
  final VoidCallback onShowQr;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final isDone = dose.status == PepDoseStatus.completed;
    final isDue = dose.status == PepDoseStatus.dueToday;
    final statusColor = switch (dose.status) {
      PepDoseStatus.completed => p.mintText,
      PepDoseStatus.dueToday => p.ceruleanText,
      PepDoseStatus.upcoming => p.textSecondary,
      PepDoseStatus.overdue => p.cat3Fg,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 34,
            child: Column(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDue
                        ? VabcColors.cerulean.withValues(alpha: 0.22)
                        : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDone
                          ? VabcColors.mint
                          : isDue
                              ? VabcColors.cerulean
                              : p.surface,
                      border: Border.all(
                        color: isDone
                            ? p.mintText
                            : isDue
                                ? VabcColors.cerulean
                                : p.border,
                        width: 1.8,
                      ),
                    ),
                    child: Icon(
                      isDone ? Icons.check_rounded : Icons.circle,
                      size: isDone ? 14 : 7,
                      color: isDone
                          ? VabcColors.navyDark
                          : isDue
                              ? Colors.white
                              : p.textMuted,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: isDone ? VabcColors.mint : p.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: VabcCard(
                borderColor: isDue ? VabcColors.cerulean : null,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            s.doseNodeTitle(
                              dose.doseNumber,
                              s.dayLabelText(dose.dayLabel),
                            ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InlineStatusLabel(
                          label: s.pepStatus(dose.status),
                          color: statusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${dose.scheduledDateLabel} · ${dose.branchCode} ${dose.branchName}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: VabcTheme.tabular,
                          ),
                    ),
                    if (dose.administeredBy != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        s.administeredByLine(dose.administeredBy ?? ''),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (isDue) ...<Widget>[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: TactileButton(
                          child: ElevatedButton.icon(
                            onPressed: onShowQr,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: VabcColors.mint,
                              foregroundColor: VabcColors.navyDark,
                            ),
                            icon: const Icon(CupertinoIcons.qrcode, size: 17),
                            label: Text(s.showQrNow),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
