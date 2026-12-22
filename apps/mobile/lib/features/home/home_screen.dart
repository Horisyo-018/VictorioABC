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
import '../../core/widgets/victorio_home_logo.dart';
import '../appointments/book_visit_sheet.dart';
import '../branches/victorio_near_me_sheet.dart';
import '../family/family_profile_switcher_sheet.dart';
import '../onboarding/complete_profile_sheet.dart';
import '../profile/profile_screen.dart';

/// Patient Home Dashboard: 3 focused chunks following Miller's & Hick's Laws.
class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final patient = state.patient;
    final nextDose = state.nextScheduledDose;
    final announcement = state.siteSettings.announcementBanner;
    final completed = state.completedDosesCount;
    final total = state.pepDoses.length;
    final pct = total > 0 ? ((completed * 100) / total).round() : 100;
    final remaining = (total - completed).clamp(0, total);

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
      children: <Widget>[
        // Chunk 1: Calm Identity Greeting
        VabcEntrance(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const VictorioHomeLogo(size: 42),
              const SizedBox(width: 12),
              Expanded(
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
                            fontSize: 25,
                            letterSpacing: -0.55,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.activeProfileUid} · ${patient.homeBranchCode} ${patient.homeBranchName}',
                      style: VabcTheme.monoIdStyleOf(context)
                          .copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    TactilePress(
                      onTap: () =>
                          showFamilyProfileSwitcherSheet(context, state),
                      semanticButton: true,
                      semanticLabel: 'Switch active patient profile',
                      child: InlineStatusLabel(
                        label: state.activeDependent != null
                            ? '${state.activeProfileName} (${state.activeDependent!.relationship})'
                            : 'Viewing: ${state.activeProfileName}',
                        color: p.ceruleanText,
                        icon: CupertinoIcons.person_2_fill,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (state.isProfileIncomplete) ...<Widget>[
          const SizedBox(height: 12),
          TactilePress(
            onTap: () => showCompleteProfileSheet(context, state),
            semanticButton: true,
            semanticLabel: 'Complete your patient profile',
            child: AccentInfoStrip(
              accentColor: p.cat2Fg,
              backgroundColor: p.cat2Bg,
              child: Row(
                children: <Widget>[
                  Icon(
                    CupertinoIcons.exclamationmark_circle_fill,
                    size: 18,
                    color: p.cat2Fg,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Complete your patient profile',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.cat2Fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Add mobile number, DOB, and emergency contact for faster QR check-in.',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.heading,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: p.cat2Fg,
                  ),
                ],
              ),
            ),
          ),
        ],
        if (announcement.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          AccentInfoStrip(
            accentColor: p.ceruleanText,
            backgroundColor: p.ceruleanSoft,
            child: Row(
              children: <Widget>[
                Icon(
                  CupertinoIcons.speaker_2_fill,
                  size: 17,
                  color: p.ceruleanText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    announcement,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.heading,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (state.isOfflineMode) ...<Widget>[
          const SizedBox(height: 12),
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
        // Chunk 2: Focal Next Dose Hero Card (Goal Gradient + Von Restorff + Fitts's Law)
        VabcEntrance(
          delayMs: 50,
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            remaining > 0
                                ? s.goalProgressCaption(pct, remaining)
                                : s.goalCompleteCaption,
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
                      TactileButton(
                        heavyHaptic: true,
                        child: ElevatedButton.icon(
                          onPressed: () => state.setTab(1),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            backgroundColor: VabcColors.mint,
                            foregroundColor: VabcColors.navyDark,
                          ),
                          icon: const Icon(CupertinoIcons.qrcode, size: 19),
                          label: Text(s.viewQrPass),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TactileButton(
                        child: OutlinedButton.icon(
                          onPressed: () => showBookVisitSheet(context, state),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          icon: const Icon(
                            CupertinoIcons.calendar_badge_plus,
                            size: 17,
                          ),
                          label: Text(s.bookVisit),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        // Chunk 3: Focused 2-Item Quick Actions Group (Hick's & Miller's Laws)
        VabcSectionHeader(title: s.quickActions),
        VabcCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _HomeActionRow(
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
              const Divider(indent: 62),
              _HomeActionRow(
                icon: Icons.health_and_safety_outlined,
                iconBg: p.cat2Bg,
                iconColor: p.cat2Fg,
                title: s.firstAidGuide,
                subtitle: s.dohCatCare,
                onTap: () => showFirstAidGuideSheet(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeActionRow extends StatelessWidget {
  const _HomeActionRow({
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
      pressScale: 0.985,
      semanticButton: true,
      semanticLabel: '$title, $subtitle',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: icon,
                size: 36,
                radius: 10,
                iconSize: 18,
                backgroundColor: iconBg,
                iconColor: iconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: p.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
