import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/doh_category_badge.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../appointments/book_visit_sheet.dart';
import '../branches/victorio_near_me_sheet.dart';
import '../profile/medical_qr_sheet.dart';
import '../profile/profile_screen.dart';

/// Patient Home Dashboard (Tab 0 — iOS Health hierarchy, zero pills).
class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final patient = state.patient;
    final medical = state.medicalInfo;
    final nextDose = state.nextScheduledDose;
    final attachedTriage = state.attachedPendingTriage;
    final completed = state.completedDosesCount;
    final total = state.pepDoses.length;
    final allergyCompact = medical.allergiesDisplay == 'None known'
        ? s.optionLabel('None Known')
        : medical.allergiesDisplay;

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
      children: <Widget>[
        VabcEntrance(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcSectionHeader(
                title: s.homeEyebrow,
                padding: const EdgeInsets.only(bottom: 4),
              ),
              Text(
                s.helloPatient(patient.fullName),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 26,
                      letterSpacing: -0.6,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${patient.patientUid} · ${s.homePrefix}: ${patient.homeBranchCode} ${patient.homeBranchName}',
                style: VabcTheme.monoIdStyleOf(context).copyWith(fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              _ClinicalGlanceStrip(
                dosesLabel: s.glanceDoses,
                dosesValue: '$completed/$total',
                branchLabel: s.glanceBranch,
                branchValue: patient.homeBranchName,
                allergyLabel: s.glanceAllergy,
                allergyValue: allergyCompact,
                hasAllergy: medical.allergiesDisplay != 'None known',
              ),
            ],
          ),
        ),
        if (state.isOfflineMode) ...<Widget>[
          const SizedBox(height: 14),
          AccentInfoStrip(
            accentColor: p.cat2Fg,
            backgroundColor: p.cat2Bg,
            child: Row(
              children: <Widget>[
                Icon(Icons.cloud_off_rounded, size: 18, color: p.cat2Fg),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.offlineBanner,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.cat2Fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        VabcEntrance(
          delayMs: 60,
          child: VabcCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: p.mintSoft,
                    border: Border(
                      bottom: BorderSide(
                        color: VabcColors.mint.withValues(
                          alpha: p.isDark ? 0.25 : 0.4,
                        ),
                        width: 0.7,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.vaccines_rounded,
                            size: 18,
                            color: p.mintText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              nextDose != null
                                  ? s.nextDoseHeader(
                                      nextDose.doseNumber,
                                      s.dayLabelText(nextDose.dayLabel),
                                    )
                                  : s.pepCompleteHeader,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                letterSpacing: -0.15,
                                fontWeight: FontWeight.w700,
                                color: p.mintText,
                              ),
                            ),
                          ),
                          if (nextDose != null &&
                              MediaQuery.textScalerOf(context).scale(14) <=
                                  20) ...<Widget>[
                            const SizedBox(width: 10),
                            InlineStatusLabel(
                              label: s.pepStatus(nextDose.status),
                              color: p.isDark
                                  ? p.ceruleanText
                                  : nextDose.status.fgColor,
                            ),
                          ],
                        ],
                      ),
                      if (nextDose != null &&
                          MediaQuery.textScalerOf(context).scale(14) >
                              20) ...<Widget>[
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.only(left: 26),
                          child: InlineStatusLabel(
                            label: s.pepStatus(nextDose.status),
                            color: p.isDark
                                ? p.ceruleanText
                                : nextDose.status.fgColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (nextDose != null) ...<Widget>[
                        Text(
                          '${nextDose.scheduledDateLabel} · ${nextDose.branchCode} ${nextDose.branchName}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.regimenName,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            s.dosesCompletedOf(completed, total),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: p.heading,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: VabcTheme.tabular,
                                ),
                          ),
                          const DohCategoryBadge(
                            category: VabcAppState.verifiedRegimenCategory,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      VabcSegmentedProgressBar(
                        completed: completed,
                        total: total,
                        activeIndex: nextDose != null ? completed : null,
                      ),
                      const SizedBox(height: 16),
                      if (MediaQuery.textScalerOf(context).scale(15) > 22)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            TactileButton(
                              child: ElevatedButton.icon(
                                onPressed: () => state.setTab(1),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: VabcColors.mint,
                                  foregroundColor: VabcColors.navyDark,
                                ),
                                icon: const Icon(
                                  CupertinoIcons.qrcode,
                                  size: 18,
                                ),
                                label: Text(s.viewQrPass),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TactileButton(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    showBookVisitSheet(context, state),
                                icon: const Icon(
                                  CupertinoIcons.calendar_badge_plus,
                                  size: 17,
                                ),
                                label: Text(s.bookVisit),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TactileButton(
                                child: ElevatedButton.icon(
                                  onPressed: () => state.setTab(1),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: VabcColors.mint,
                                    foregroundColor: VabcColors.navyDark,
                                  ),
                                  icon: const Icon(
                                    CupertinoIcons.qrcode,
                                    size: 18,
                                  ),
                                  label: Text(s.viewQrPass),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TactileButton(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      showBookVisitSheet(context, state),
                                  icon: const Icon(
                                    CupertinoIcons.calendar_badge_plus,
                                    size: 17,
                                  ),
                                  label: Text(s.bookVisit),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        VabcSectionHeader(title: s.quickActions),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _QuickActionTile(
                  icon: CupertinoIcons.location_fill,
                  iconBg: p.ceruleanSoft,
                  iconColor: p.ceruleanText,
                  title: s.victorioNearMe,
                  subtitle: s.closestOpenClinic,
                  onTap: () => openVictorioNearMe(
                    context,
                    state,
                    allowBooking: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.document_scanner_outlined,
                  iconBg: p.navySoft,
                  iconColor: p.navyText,
                  title: s.scanWoundCat1,
                  subtitle: s.preVisitCheck,
                  onTap: () => state.setTab(2),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.medical_information_outlined,
                  iconBg: p.mintSoft,
                  iconColor: p.mintText,
                  title: s.medicalInfoQr,
                  subtitle: s.allergiesAndWeight,
                  onTap: () => showMedicalQrSheet(context, state),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.health_and_safety_outlined,
                  iconBg: p.cat2Bg,
                  iconColor: p.cat2Fg,
                  title: s.firstAidGuide,
                  subtitle: s.dohCatCare,
                  onTap: () => showFirstAidGuideSheet(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (attachedTriage != null)
          TactilePress(
            onTap: () => state.setTab(1),
            child: DashedBorderBox(
              backgroundColor: p.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          s.attachedToQrPass,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      InlineStatusLabel(
                        label: s.triageStatus(attachedTriage.status),
                        color: p.navyText,
                        icon: Icons.hourglass_top_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DohCategoryBadge(category: attachedTriage.aiCategory),
                  const SizedBox(height: 8),
                  Text(
                    s.nurseVerifiesOnScan(
                      attachedTriage.biteSite,
                      attachedTriage.animalType,
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        else
          VabcCard(
            child: Row(
              children: <Widget>[
                VabcTintedIconBox(
                  icon: Icons.biotech_outlined,
                  size: 42,
                  radius: 11,
                  backgroundColor: p.navySoft,
                  iconColor: p.navyText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.newBiteOrContact,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.tapCenterScanHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => state.setTab(2),
                  style: TextButton.styleFrom(
                    foregroundColor: p.ceruleanText,
                  ),
                  child: Text(s.scanAction),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ClinicalGlanceStrip extends StatelessWidget {
  const _ClinicalGlanceStrip({
    required this.dosesLabel,
    required this.dosesValue,
    required this.branchLabel,
    required this.branchValue,
    required this.allergyLabel,
    required this.allergyValue,
    required this.hasAllergy,
  });

  final String dosesLabel;
  final String dosesValue;
  final String branchLabel;
  final String branchValue;
  final String allergyLabel;
  final String allergyValue;
  final bool hasAllergy;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return VabcCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: 14,
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            Expanded(
              child: _GlanceCell(
                label: dosesLabel,
                value: dosesValue,
                valueColor: p.mintText,
              ),
            ),
            VerticalDivider(
              width: 16,
              thickness: 0.7,
              color: p.border.withValues(alpha: 0.7),
            ),
            Expanded(
              child: _GlanceCell(
                label: branchLabel,
                value: branchValue,
                valueColor: p.heading,
              ),
            ),
            VerticalDivider(
              width: 16,
              thickness: 0.7,
              color: p.border.withValues(alpha: 0.7),
            ),
            Expanded(
              child: _GlanceCell(
                label: allergyLabel,
                value: allergyValue,
                valueColor: hasAllergy ? p.cat3Fg : p.mintText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlanceCell extends StatelessWidget {
  const _GlanceCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 0.45,
            fontWeight: FontWeight.w700,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            fontFeatures: VabcTheme.tabular,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);

    return TactilePress(
      onTap: onTap,
      pressScale: 0.96,
      child: VabcCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                VabcTintedIconBox(
                  icon: icon,
                  size: 40,
                  radius: 11,
                  iconSize: 20,
                  backgroundColor: iconBg,
                  iconColor: iconColor,
                ),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 13,
                  color: p.textMuted,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
