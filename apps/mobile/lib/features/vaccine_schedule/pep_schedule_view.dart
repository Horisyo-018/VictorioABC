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
import '../../core/widgets/vabc_skeleton.dart';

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
    final hasDue = doses.any((d) => d.status == PepDoseStatus.dueToday);

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final reduce = VabcMotion.reduceMotion(context);
        return AnimatedSwitcher(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          child: state.isLoadingPatientData
              ? const PepScheduleSkeletonView(
                  key: ValueKey<String>('pep-skeleton'),
                )
              : ListView(
                  key: const ValueKey<String>('pep-content'),
                  padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
                  children: <Widget>[
        VabcCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    s.activePepRegimen,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        '$completed/$total',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: p.mintText,
                              fontWeight: FontWeight.w700,
                              fontFeatures: VabcTheme.tabular,
                            ),
                      ),
                      const DohCategoryBadge(
                        category: VabcAppState.verifiedRegimenCategory,
                        compact: true,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              VabcSegmentedProgressBar(
                completed: completed,
                total: total,
                activeIndex: hasDue ? completed : null,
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
    ),
        );
      },
    );
  }
}

class _PepStepperNode extends StatefulWidget {
  const _PepStepperNode({
    required this.dose,
    required this.isLast,
    required this.onShowQr,
  });

  final PepDose dose;
  final bool isLast;
  final VoidCallback onShowQr;

  @override
  State<_PepStepperNode> createState() => _PepStepperNodeState();
}

class _PepStepperNodeState extends State<_PepStepperNode> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final dose = widget.dose;
    final isDone = dose.status == PepDoseStatus.completed;
    final isDue = dose.status == PepDoseStatus.dueToday;
    final hasStaff =
        dose.administeredBy != null && dose.administeredBy!.isNotEmpty;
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
                if (!widget.isLast)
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
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: hasStaff
                    ? () => setState(() => _expanded = !_expanded)
                    : null,
                child: VabcCard(
                  borderColor: isDue ? VabcColors.cerulean : null,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '${s.dayLabelText(dose.dayLabel)} · ${dose.scheduledDateLabel}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontFeatures: VabcTheme.tabular,
                                ),
                          ),
                          InlineStatusLabel(
                            label: s.pepStatus(dose.status),
                            color: statusColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              dose.branchName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: p.navyText,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ),
                          if (hasStaff)
                            Icon(
                              _expanded
                                  ? CupertinoIcons.chevron_up
                                  : CupertinoIcons.chevron_down,
                              size: 13,
                              color: p.textMuted,
                            ),
                        ],
                      ),
                      if (hasStaff && _expanded) ...<Widget>[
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
                              onPressed: widget.onShowQr,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 42),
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
          ),
        ],
      ),
    );
  }
}
