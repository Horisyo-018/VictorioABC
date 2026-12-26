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
import '../../core/widgets/vabc_skeleton.dart';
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
    final firstName = _firstName(patient.fullName, 'Patient');
    final activeFirstName = _firstName(state.activeProfileName, firstName);

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final reduce = VabcMotion.reduceMotion(context);
        return AnimatedSwitcher(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          child: state.isLoadingPatientData
              ? const HomeSkeletonView(key: ValueKey<String>('home-skeleton'))
              : ListView(
                  key: const ValueKey<String>('home-content'),
                  padding: EdgeInsets.fromLTRB(
                      18, pad.top + 16, 18, pad.bottom + 80),
                  children: <Widget>[
        // Chunk 1: Calm Identity Greeting
        VabcEntrance(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Text(
                  s.helloPatient(firstName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: 25,
                        letterSpacing: -0.55,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              TactilePress(
                onTap: () => showFamilyProfileSwitcherSheet(context, state),
                semanticButton: true,
                semanticLabel: 'Switch active patient profile',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.ceruleanSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: VabcColors.cerulean.withValues(
                        alpha: p.isDark ? 0.45 : 0.3,
                      ),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.person_crop_circle_fill,
                        size: 14,
                        color: p.ceruleanText,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$activeFirstName ▾',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.ceruleanText,
                        ),
                      ),
                    ],
                  ),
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
            semanticLabel: s.completeProfileTitle,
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
                          s.completeProfileTitle,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.cat2Fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.completeProfileSub,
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
                                  ? s.dayLabelText(nextDose.dayLabel)
                                  : s.pepCompleteHeader,
                              maxLines: 1,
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
                          '${nextDose.scheduledDateLabel} · ${nextDose.branchName}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '$completed/$total doses',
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
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TactileButton(
                              heavyHaptic: true,
                              child: ElevatedButton.icon(
                                onPressed: () => state.setTab(1),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  backgroundColor: VabcColors.mint,
                                  foregroundColor: VabcColors.navyDark,
                                ),
                                icon: const Icon(CupertinoIcons.qrcode, size: 18),
                                label: const Text('Show QR'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TactileButton(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    showBookVisitSheet(context, state),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                ),
                                icon: const Icon(
                                  CupertinoIcons.calendar_badge_plus,
                                  size: 17,
                                ),
                                label: const Text('Book'),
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
        // Chunk 3: Focused 2-Item Quick Actions Group (Hick's & Miller's Laws)
        VabcSectionHeader(title: s.quickActions),
        Row(
          children: <Widget>[
            Expanded(
              child: _HomeQuickActionCard(
                icon: CupertinoIcons.location_fill,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.victorioNearMe,
                onTap: () => openVictorioNearMe(
                  context,
                  state,
                  allowBooking: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HomeQuickActionCard(
                icon: Icons.health_and_safety_outlined,
                iconBg: p.cat2Bg,
                iconColor: p.cat2Fg,
                title: s.firstAidGuide,
                onTap: () => showFirstAidGuideSheet(
                  context,
                  onFindClinic: () => openVictorioNearMe(
                    context,
                    state,
                    allowBooking: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
        );
      },
    );
  }
}

String _firstName(String fullName, String fallback) {
  final trimmed = fullName.trim();
  if (trimmed.isEmpty) return fallback;
  return trimmed.split(RegExp(r'\s+')).first;
}

class _HomeQuickActionCard extends StatelessWidget {
  const _HomeQuickActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return VabcCard(
      padding: EdgeInsets.zero,
      child: TactilePress(
        onTap: onTap,
        pressScale: 0.975,
        semanticButton: true,
        semanticLabel: title,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcTintedIconBox(
                icon: icon,
                size: 36,
                radius: 10,
                iconSize: 18,
                backgroundColor: iconBg,
                iconColor: iconColor,
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
