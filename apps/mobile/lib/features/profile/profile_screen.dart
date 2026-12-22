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
import '../branches/victorio_near_me_sheet.dart';
import '../family/family_profile_switcher_sheet.dart';
import '../legal/privacy_policy_screen.dart';
import '../settings/settings_screen.dart';
import 'medical_profile_editor_screen.dart';
import 'medical_qr_sheet.dart';

/// Opens the DOH Exposure Categories & Immediate First-Aid Guide sheet.
Future<void> showFirstAidGuideSheet(BuildContext context) {
  return showVabcSheet<void>(
    context: context,
    builder: (context) {
      final p = VabcColors.of(context);
      final s = VabcStrings.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              VabcSheetChrome(
                title: s.dohGuideTitle,
                subtitle: s.firstAidSheetSubtitle,
              ),
              const SizedBox(height: 12),
              AccentInfoStrip(
                accentColor: p.mintText,
                backgroundColor: p.mintSoft,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.firstAidImmediateTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.mintText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.firstAidStepsBody,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: p.heading,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...DohCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VabcCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        DohCategoryBadge(category: cat),
                        const SizedBox(height: 8),
                        Text(
                          s.dohSummary(cat),
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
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

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
      children: <Widget>[
        VabcEntrance(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcSectionHeader(
                title: s.profileEyebrow,
                padding: const EdgeInsets.only(bottom: 4),
              ),
              Text(
                s.profileTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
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
                onTap: () => showFirstAidGuideSheet(context),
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
                subtitle: s.settingsSummary(state.isDarkMode),
                onTap: () => openSettingsScreen(context, state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.slider_horizontal_3,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.notifPrivacyTitle,
                subtitle: s.notifPrivacySubtitle,
                onTap: () => showNotificationPreferencesSheet(context, state),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.offlineModeTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            state.isOfflineMode
                                ? s.offlineActiveSubtitle
                                : s.onlineSyncSubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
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
                    const SizedBox(height: 1),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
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
