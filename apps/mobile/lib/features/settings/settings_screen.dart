import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../legal/privacy_policy_screen.dart';

/// Pushes the dedicated iOS Settings screen from Profile -> Clinic Utilities.
Future<void> openSettingsScreen(BuildContext context, VabcAppState state) {
  return Navigator.of(context).push<void>(
    CupertinoPageRoute<void>(
      builder: (_) => SettingsScreen(state: state),
    ),
  );
}

/// Opens the Philippine & English language selector sheet from Settings.
Future<void> showLanguagePickerSheet(BuildContext context, VabcAppState state) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;
        final current = state.language;

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.78,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                  child: VabcSheetChrome(
                    title: s.languagePickerTitle,
                    subtitle: s.languagePickerSubtitle,
                    leading: VabcTintedIconBox(
                      icon: CupertinoIcons.globe,
                      size: 36,
                      radius: 10,
                      backgroundColor: p.ceruleanSoft,
                      iconColor: p.ceruleanText,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: <Widget>[
                      VabcCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: AppLanguage.values
                              .asMap()
                              .entries
                              .map((entry) {
                            final idx = entry.key;
                            final lang = entry.value;
                            final selected = lang == current;
                            final isLast = idx == AppLanguage.values.length - 1;

                            return Column(
                              children: <Widget>[
                                TactilePress(
                                  onTap: () {
                                    state.setLanguage(lang);
                                    Navigator.of(context).pop();
                                  },
                                  pressScale: 0.985,
                                  semanticButton: true,
                                  semanticLabel:
                                      '${lang.nativeName}, ${lang.regionLabel}',
                                  child: Container(
                                    color: selected
                                        ? p.ceruleanSoft.withValues(alpha: 0.72)
                                        : Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Row(
                                      children: <Widget>[
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? VabcColors.cerulean
                                                : p.surfaceSubtle,
                                            borderRadius:
                                                BorderRadius.circular(9),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            lang.name.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.3,
                                              color: selected
                                                  ? Colors.white
                                                  : p.heading,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(
                                                lang.nativeName,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      color: selected
                                                          ? p.ceruleanText
                                                          : p.heading,
                                                    ),
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                lang.regionLabel,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected)
                                          Icon(
                                            CupertinoIcons
                                                .check_mark_circled_solid,
                                            size: 20,
                                            color: p.ceruleanText,
                                          )
                                        else
                                          Icon(
                                            CupertinoIcons.circle,
                                            size: 18,
                                            color: p.border,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (!isLast) const Divider(indent: 60),
                              ],
                            );
                          }).toList(growable: false),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Opens preferred Bulacan clinic branch picker sheet from Settings.
Future<void> showBranchPickerSheet(BuildContext context, VabcAppState state) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;
        final active = state.activeBranches;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                VabcSheetChrome(
                  title: s.chooseBranchTitle,
                  subtitle: s.qrWorksAllBranches,
                ),
                const SizedBox(height: 12),
                VabcCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: active.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final branch = entry.value;
                      final selected =
                          branch.code == state.patient.homeBranchCode;
                      final isLast = idx == active.length - 1;

                      return Column(
                        children: <Widget>[
                          TactilePress(
                            onTap: () {
                              state.setHomeBranch(branch);
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: p.snackBarBg,
                                  content: Text(
                                    s.branchUpdatedToast(
                                      '${branch.code} · ${branch.displayName}',
                                    ),
                                  ),
                                ),
                              );
                            },
                            pressScale: 0.985,
                            semanticButton: true,
                            semanticLabel: '${branch.code} ${branch.displayName}',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: <Widget>[
                                  VabcTintedIconBox(
                                    icon: CupertinoIcons.location_fill,
                                    size: 32,
                                    radius: 8,
                                    iconSize: 16,
                                    backgroundColor:
                                        selected ? p.ceruleanSoft : p.navySoft,
                                    iconColor:
                                        selected ? p.ceruleanText : p.navyText,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${branch.code} · ${branch.displayName}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          branch.hours,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      CupertinoIcons.check_mark_circled_solid,
                                      size: 20,
                                      color: p.ceruleanText,
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (!isLast) const Divider(indent: 58),
                        ],
                      );
                    }).toList(growable: false),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Dedicated iOS Settings view hosting Dark Mode, Philippine languages, and demo controls.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;
        final topPad = MediaQuery.paddingOf(context).top;
        final bottomPad = MediaQuery.paddingOf(context).bottom;

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: VabcFrostedBar(
              opacity: 0.88,
              blurSigma: 22,
              border: Border(
                bottom: BorderSide(
                  color: p.border.withValues(alpha: 0.65),
                  width: 0.5,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: AppBar(
                  title: Text(
                    s.settingsTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  centerTitle: true,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(16, topPad + 70, 16, bottomPad + 28),
            children: <Widget>[
              VabcSectionHeader(title: s.settingsAppearanceHeader),
              VabcCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    _SettingsSwitchRow(
                      icon: p.isDark
                          ? CupertinoIcons.moon_fill
                          : CupertinoIcons.sun_max_fill,
                      iconBg: p.isDark ? p.navySoft : p.cat2Bg,
                      iconColor: p.isDark ? p.navyText : p.cat2Fg,
                      title: s.darkModeTitle,
                      subtitle: p.isDark ? s.darkModeOnSub : s.darkModeOffSub,
                      value: state.isDarkMode,
                      onChanged: state.setDarkMode,
                    ),
                    const Divider(indent: 58),
                    _SettingsNavRow(
                      icon: CupertinoIcons.globe,
                      iconBg: p.ceruleanSoft,
                      iconColor: p.ceruleanText,
                      title: s.appLanguageTitle,
                      subtitle:
                          '${state.language.nativeName} · ${state.language.regionLabel}',
                      onTap: () => showLanguagePickerSheet(context, state),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              VabcSectionHeader(title: s.settingsClinicHeader),
              VabcCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _SettingsSwitchRow(
                      icon: CupertinoIcons.sun_min_fill,
                      iconBg: p.mintSoft,
                      iconColor: p.mintText,
                      title: s.autoBoostQrTitle,
                      subtitle: s.autoBoostQrSub,
                      value: state.autoBoostQr,
                      onChanged: state.setAutoBoostQr,
                    ),
                    const Divider(indent: 58),
                    _SettingsNavRow(
                      icon: CupertinoIcons.building_2_fill,
                      iconBg: p.ceruleanSoft,
                      iconColor: p.ceruleanText,
                      title: s.preferredBranchTitle,
                      subtitle:
                          '${state.patient.homeBranchCode} · ${state.patient.homeBranchName}',
                      onTap: () => showBranchPickerSheet(context, state),
                    ),
                    const Divider(indent: 58),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              VabcTintedIconBox(
                                icon: CupertinoIcons.alarm,
                                size: 32,
                                radius: 8,
                                iconSize: 17,
                                backgroundColor: p.navySoft,
                                iconColor: p.navyText,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      s.reminderLeadTitle,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      s.reminderLeadSub,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.only(left: 44),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                SelectableBox(
                                  label: s.lead1Hr,
                                  selected: state.reminderLeadTime == '1h',
                                  onTap: () => state.setReminderLeadTime('1h'),
                                ),
                                SelectableBox(
                                  label: s.lead3Hrs,
                                  selected: state.reminderLeadTime == '3h',
                                  onTap: () => state.setReminderLeadTime('3h'),
                                ),
                                SelectableBox(
                                  label: s.lead1Day,
                                  selected: state.reminderLeadTime == '1d',
                                  onTap: () => state.setReminderLeadTime('1d'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(indent: 58),
                    _SettingsSwitchRow(
                      icon: Icons.vibration_rounded,
                      iconBg: p.ceruleanSoft,
                      iconColor: p.ceruleanText,
                      title: s.hapticsTitle,
                      subtitle: s.hapticsSub,
                      value: state.hapticsEnabled,
                      onChanged: state.setHapticsEnabled,
                    ),
                    const Divider(indent: 58),
                    _SettingsSwitchRow(
                      icon: Icons.animation_rounded,
                      iconBg: p.navySoft,
                      iconColor: p.navyText,
                      title: s.reduceMotionTitle,
                      subtitle: s.reduceMotionSub,
                      value: state.reduceMotionDemo,
                      onChanged: state.setReduceMotionDemo,
                    ),
                    const Divider(indent: 58),
                    _SettingsSwitchRow(
                      icon: CupertinoIcons.lock_shield_fill,
                      iconBg: p.mintSoft,
                      iconColor: p.mintText,
                      title: s.biometricLockTitle,
                      subtitle: s.biometricLockSub,
                      value: state.biometricLockDemo,
                      onChanged: (bool value) async {
                        final ok = await state.toggleBiometricLock(value);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: p.snackBarBg,
                              content: Text(
                                '${s.biometricLockTitle}: unavailable or cancelled.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const Divider(indent: 58),
                    _SettingsSwitchRow(
                      icon: state.isOfflineMode
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      iconBg: state.isOfflineMode ? p.cat2Bg : p.mintSoft,
                      iconColor: state.isOfflineMode ? p.cat2Fg : p.mintText,
                      title: s.offlineModeTitle,
                      subtitle: state.isOfflineMode
                          ? s.offlineActiveSubtitle
                          : s.onlineSyncSubtitle,
                      value: state.isOfflineMode,
                      onChanged: (_) => state.toggleOfflineMode(),
                    ),
                    const Divider(indent: 58),
                    _SettingsNavRow(
                      icon: CupertinoIcons.bell_fill,
                      iconBg: p.navySoft,
                      iconColor: p.navyText,
                      title: s.notifPrivacyTitle,
                      subtitle: s.notifPrivacySubtitle,
                      onTap: () =>
                          showNotificationPreferencesSheet(context, state),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              VabcSectionHeader(title: s.settingsDemoHeader),
              VabcCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    _SettingsNavRow(
                      icon: CupertinoIcons.compass,
                      iconBg: p.mintSoft,
                      iconColor: p.mintText,
                      title: s.resetGuideTitle,
                      subtitle: s.resetGuideSub,
                      onTap: () {
                        state.resetOnboardingGuide();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: p.snackBarBg,
                            content: Text(s.guideResetToast),
                          ),
                        );
                      },
                    ),
                    const Divider(indent: 58),
                    _SettingsNavRow(
                      icon: CupertinoIcons.arrow_counterclockwise_circle,
                      iconBg: p.ceruleanSoft,
                      iconColor: p.ceruleanText,
                      title: s.restoreDemoDataTitle,
                      subtitle: s.restoreDemoDataSub,
                      onTap: () {
                        state.resetDemoData();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: p.snackBarBg,
                            content: Text(s.demoDataRestoredToast),
                          ),
                        );
                      },
                    ),
                    const Divider(indent: 58),
                    _SettingsNavRow(
                      icon: CupertinoIcons.trash_circle,
                      iconBg: p.cat2Bg,
                      iconColor: p.cat2Fg,
                      title: s.clearCacheTitle,
                      subtitle: s.clearCacheSub,
                      onTap: () async {
                        await state.clearLocalCache();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: p.snackBarBg,
                            content: Text(s.cacheClearedToast),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              VabcSectionHeader(title: s.aboutAppHeader),
              VabcCard(
                child: Row(
                  children: <Widget>[
                    VabcTintedIconBox(
                      icon: Icons.verified_user_outlined,
                      size: 36,
                      radius: 10,
                      backgroundColor: p.navySoft,
                      iconColor: p.navyText,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.appVersionTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.appVersionSub,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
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
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          CupertinoSwitch(
            value: value,
            activeTrackColor: VabcColors.cerulean,
            inactiveTrackColor: p.surfaceSubtle,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
