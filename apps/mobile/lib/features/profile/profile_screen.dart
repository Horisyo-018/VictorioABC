import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../../core/widgets/vabc_skeleton.dart';
import '../branches/victorio_near_me_sheet.dart';
import '../family/family_profile_switcher_sheet.dart';
import '../legal/privacy_policy_screen.dart';
import '../onboarding/app_guide_sheet.dart';
import '../settings/settings_screen.dart';
import 'medical_profile_editor_screen.dart';
import 'medical_qr_sheet.dart';

/// Opens the DOH Exposure Categories & Immediate First-Aid Guide sheet.
Future<void> showFirstAidGuideSheet(
  BuildContext context, {
  VoidCallback? onFindClinic,
}) {
  return showVabcSheet<void>(
    context: context,
    builder: (sheetCtx) {
      final p = VabcColors.of(sheetCtx);
      final s = VabcStrings.of(sheetCtx);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              VabcSheetChrome(title: s.dohGuideTitle),
              const SizedBox(height: 12),
              _FirstAidStepCard(
                icon: CupertinoIcons.drop_fill,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.firstAidStep1Title,
                subtitle: s.firstAidStep1Sub,
              ),
              const SizedBox(height: 8),
              _FirstAidStepCard(
                icon: Icons.health_and_safety_rounded,
                iconBg: p.mintSoft,
                iconColor: p.mintText,
                title: s.firstAidStep2Title,
                subtitle: s.firstAidStep2Sub,
              ),
              const SizedBox(height: 8),
              _FirstAidStepCard(
                icon: CupertinoIcons.location_fill,
                iconBg: p.navySoft,
                iconColor: p.navyText,
                title: s.firstAidStep3Title,
                subtitle: s.firstAidStep3Sub,
                trailing: onFindClinic != null
                    ? VabcSoftActionButton(
                        label: 'Find Clinic',
                        icon: CupertinoIcons.arrow_up_right,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          onFindClinic();
                        },
                      )
                    : null,
              ),
              const SizedBox(height: 14),
              ...DohCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DohCategoryExpandableTile(category: cat),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _FirstAidStepCard extends StatelessWidget {
  const _FirstAidStepCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return VabcCard(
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
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _DohCategoryExpandableTile extends StatefulWidget {
  const _DohCategoryExpandableTile({required this.category});

  final DohCategory category;

  @override
  State<_DohCategoryExpandableTile> createState() =>
      _DohCategoryExpandableTileState();
}

class _DohCategoryExpandableTileState
    extends State<_DohCategoryExpandableTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final cat = widget.category;
    final (bgColor, fgColor, title, summary) = switch (cat) {
      DohCategory.cat1 => (
          p.cat1Bg,
          p.cat1Fg,
          'Cat I · Wash',
          'Intact skin → Wash',
        ),
      DohCategory.cat2 => (
          p.cat2Bg,
          p.cat2Fg,
          'Cat II · Vaccine',
          'Minor scratch → Vaccine',
        ),
      DohCategory.cat3 => (
          p.cat3Bg,
          p.cat3Fg,
          'Cat III · Vaccine + RIG',
          'Bleeding bite → Vaccine + RIG',
        ),
    };

    return TactilePress(
      onTap: () => setState(() => _expanded = !_expanded),
      pressScale: 0.985,
      semanticButton: true,
      semanticLabel: '$title, $summary',
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: cat.borderColor.withValues(alpha: p.isDark ? 0.65 : 0.5),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: cat.borderColor, width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(cat.icon, size: 18, color: fgColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: fgColor,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            summary,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _expanded
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 16,
                      color: fgColor,
                    ),
                  ],
                ),
                VabcAnimatedSize(
                  child: _expanded
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            s.dohSummary(cat),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 13),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Decluttered iOS Profile hub (Jakob's, Hick's & Miller's Laws).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final patient = state.patient;
    final medical = state.medicalInfo;
    final hasAllergy = medical.allergiesDisplay != 'None known';

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final reduce = VabcMotion.reduceMotion(context);
        return AnimatedSwitcher(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          child: state.isLoadingPatientData
              ? const ProfileSkeletonView(
                  key: ValueKey<String>('profile-skeleton'),
                )
              : ListView(
                  key: const ValueKey<String>('profile-content'),
                  padding: EdgeInsets.fromLTRB(
                      18, pad.top + 16, 18, pad.bottom + 80),
                  children: <Widget>[
        VabcEntrance(
          child: Text(
            s.profileTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 14),
        // Identity Hero + Scannable Medical Info QR CTA
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: VabcColors.navy,
                      border: Border.all(color: VabcColors.mint, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      patient.fullName.isNotEmpty
                          ? patient.fullName.substring(0, 1).toUpperCase()
                          : 'P',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          patient.fullName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              patient.patientUid,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: VabcTheme.monoIdStyleOf(context),
                            ),
                            InlineStatusLabel(
                              label: state.isLiveConnected
                                  ? s.liveSyncBadge
                                  : s.previewModeBadge,
                              color: state.isLiveConnected
                                  ? p.mintText
                                  : p.ceruleanText,
                            ),
                          ],
                        ),
                        Text(
                          '${s.homePrefix}: ${patient.homeBranchCode} · ${patient.homeBranchName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AccentInfoStrip(
                accentColor: hasAllergy ? p.cat3Fg : p.mintText,
                backgroundColor: hasAllergy ? p.cat3Bg : p.mintSoft,
                child: Text(
                  '${s.weightLabel}: ${medical.weightKg.toStringAsFixed(1)} kg · ${s.bloodLabel}: ${medical.bloodType} · ${s.allergiesPrefix(medical.allergiesDisplay)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFeatures: VabcTheme.tabular,
                    fontWeight: FontWeight.w700,
                    color: hasAllergy ? p.cat3Fg : p.mintText,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TactileButton(
                heavyHaptic: true,
                child: ElevatedButton.icon(
                  onPressed: () => showMedicalQrSheet(context, state),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: VabcColors.mint,
                    foregroundColor: VabcColors.navyDark,
                  ),
                  icon: const Icon(CupertinoIcons.qrcode, size: 19),
                  label: Text(s.showScannableMedicalQr),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        // Chunk 1: Health & Clinic
        VabcSectionHeader(title: s.healthRecordsHeader),
        VabcCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _IosSettingsRow(
                icon: CupertinoIcons.person_crop_circle,
                iconBg: p.mintSoft,
                iconColor: p.mintText,
                title: s.medicalProfileRowTitle,
                subtitle: s.medicalProfileRowSub(
                  medical.weightKg.toStringAsFixed(1),
                  medical.bloodType,
                ),
                onTap: () => openMedicalProfileEditor(context, state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.person_2_fill,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title:
                    'Family & Dependents (${state.dependents.length}/${VabcAppState.maxDependents})',
                subtitle: state.activeDependent != null
                    ? 'Active: ${state.activeProfileName} (${state.activeDependent!.relationship})'
                    : 'Manage children & dependent vaccination passes',
                onTap: () => showFamilyProfileSwitcherSheet(context, state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.location_fill,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.victorioNearMe,
                subtitle: s.activeBulacanClinics(state.activeBranches.length),
                onTap: () => openVictorioNearMe(
                  context,
                  state,
                  allowBooking: true,
                ),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: Icons.medical_information_outlined,
                iconBg: p.cat2Bg,
                iconColor: p.cat2Fg,
                title: s.dohGuideTitle,
                subtitle: s.dohGuideSubtitle,
                onTap: () => showFirstAidGuideSheet(
                  context,
                  onFindClinic: () => openVictorioNearMe(
                    context,
                    state,
                    allowBooking: true,
                  ),
                ),
              ),
              if (state.siteSettings.showFaq &&
                  state.siteFaqs.isNotEmpty) ...<Widget>[
                const Divider(indent: 58),
                _IosSettingsRow(
                  icon: CupertinoIcons.question_circle_fill,
                  iconBg: p.ceruleanSoft,
                  iconColor: p.ceruleanText,
                  title: s.clinicFaqTitle,
                  subtitle: s.clinicFaqSub,
                  onTap: () => _showFaqSheet(context, state),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        // Chunk 2: App & Account
        VabcSectionHeader(title: s.appAccountHeader),
        VabcCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _IosSettingsRow(
                icon: CupertinoIcons.gear_solid,
                iconBg: p.navySoft,
                iconColor: p.navyText,
                title: s.settingsTitle,
                trailingText:
                    '${state.isDarkMode ? 'Dark' : 'Light'} · ${state.language.name.toUpperCase()}',
                onTap: () => openSettingsScreen(context, state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.slider_horizontal_3,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.notifPrivacyTitle,
                onTap: () => showNotificationPreferencesSheet(context, state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.compass,
                iconBg: p.mintSoft,
                iconColor: p.mintText,
                title: 'App Guide',
                onTap: () => showAppGuideSheet(context, state),
              ),
              const Divider(indent: 58),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    VabcTintedIconBox(
                      icon: state.isOfflineMode
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      size: 32,
                      radius: 8,
                      iconSize: 17,
                      backgroundColor:
                          state.isOfflineMode ? p.cat2Bg : p.mintSoft,
                      iconColor: state.isOfflineMode ? p.cat2Fg : p.mintText,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.offlineModeTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoSwitch(
                      value: state.isOfflineMode,
                      activeTrackColor: VabcColors.cerulean,
                      inactiveTrackColor: p.surfaceSubtle,
                      onChanged: (_) => state.toggleOfflineMode(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TactileButton(
          child: OutlinedButton.icon(
            onPressed: state.signOut,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.cat3Fg,
            ),
            icon: const Icon(Icons.logout_rounded),
            label: Text(s.signOutPreview),
          ),
        ),
        const SizedBox(height: 14),
        // Cardless grey legal & account-deletion links at bottom of Profile tab
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 0,
          children: <Widget>[
            TextButton(
              onPressed: () => showPrivacyPolicySheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.privacyPolicyLabel,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showTermsOfServiceSheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.termsOfService,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showAccessibilitySupportSheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.accessibilitySupport,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showDeleteAccountSheet(context, state),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.deleteAccount,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          s.policyVersionFooter(state.acceptedPolicyVersion ?? 'v2026.1'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            color: p.textMuted,
          ),
        ),
      ],
    ),
        );
      },
    );
  }
  Future<void> _showFaqSheet(
    BuildContext context,
    VabcAppState state,
  ) {
    final s = state.strings;
    return showVabcSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              VabcSheetChrome(
                title: s.clinicFaqTitle,
                subtitle: s.clinicFaqSub,
              ),
              const SizedBox(height: 12),
              ...state.siteFaqs.map(
                (faq) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VabcCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          faq.question,
                          style: Theme.of(sheetCtx).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          faq.answer,
                          style: Theme.of(sheetCtx).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IosSettingsRow extends StatelessWidget {
  const _IosSettingsRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return TactilePress(
      onTap: onTap,
      pressScale: 0.985,
      semanticButton: true,
      semanticLabel:
          subtitle != null ? '$title, $subtitle' : title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: icon,
                size: 32,
                radius: 8,
                iconSize: 17,
                backgroundColor: iconBg,
                iconColor: iconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 1),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailingText != null) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  trailingText!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textSecondary),
                ),
              ],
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
