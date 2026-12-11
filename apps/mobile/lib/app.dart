import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'core/config/app_strings.dart';
import 'core/services/app_state.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/ios_motion.dart';
import 'core/widgets/phone_preview_frame.dart';
import 'core/widgets/victorio_logo.dart';
import 'features/auth/auth_screen.dart';
import 'features/branches/victorio_near_me_sheet.dart';
import 'features/home/home_screen.dart';
import 'features/notifications/notifications_sheet.dart';
import 'features/onboarding/app_guide_sheet.dart';
import 'features/profile/profile_screen.dart';
import 'features/qr_pass/qr_pass_screen.dart';
import 'features/visits/visits_screen.dart';
import 'features/wound_triage/wound_check_screen.dart';

/// Root Victorio ABC Patient Mobile Application with desktop Chrome phone preview.
class VictorioAbcApp extends StatefulWidget {
  const VictorioAbcApp({
    this.state,
    this.forcePhoneFrame = false,
    super.key,
  });

  final VabcAppState? state;
  final bool forcePhoneFrame;

  @override
  State<VictorioAbcApp> createState() => _VictorioAbcAppState();
}

class _VictorioAbcAppState extends State<VictorioAbcApp> {
  late final VabcAppState _ownedState;

  VabcAppState get _state => widget.state ?? _ownedState;

  @override
  void initState() {
    super.initState();
    _ownedState = VabcAppState();
  }

  @override
  void dispose() {
    if (widget.state == null) {
      _ownedState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final strings = _state.strings;
        return PhonePreviewFrame(
          forceFrame: widget.forcePhoneFrame,
          isDarkMode: _state.isDarkMode,
          child: VabcStringsScope(
            strings: strings,
            child: MaterialApp(
              title: 'Victorio ABC',
              debugShowCheckedModeBanner: false,
              scrollBehavior: const VabcScrollBehavior(),
              theme: VabcTheme.light(),
              darkTheme: VabcTheme.dark(),
              themeMode: _state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
              home: AnimatedSwitcher(
                duration: VabcMotion.reduceMotion(context)
                    ? Duration.zero
                    : VabcMotion.standard,
                switchInCurve: VabcMotion.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _state.isAuthenticated
                    ? KeyedSubtree(
                        key: const ValueKey<String>('shell'),
                        child: PatientShell(state: _state),
                      )
                    : KeyedSubtree(
                        key: const ValueKey<String>('auth'),
                        child: AuthScreen(state: _state),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Persistent 5-tab Patient Mobile shell with frosted iOS bars & circular Scanner.
class PatientShell extends StatelessWidget {
  const PatientShell({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final unread = state.unreadNotificationsCount;
    final patient = state.patient;

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(58),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: VabcFrostedBar(
            opacity: p.isDark ? 0.88 : 0.86,
            blurSigma: 22,
            border: Border(
              bottom: BorderSide(
                color: p.border.withValues(alpha: 0.65),
                width: 0.5,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  height: 58,
                  child: Row(
                    children: <Widget>[
                      const VictorioLogo(size: 34, showTextRing: false),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Victorio ABC',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                height: 1.15,
                                letterSpacing: -0.35,
                                fontWeight: FontWeight.w700,
                                color: p.heading,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: state.isOfflineMode
                                        ? p.cat2Fg
                                        : p.mintText,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    '${patient.homeBranchName} (${patient.homeBranchCode}) · ${state.isOfflineMode ? s.offline : s.online}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      letterSpacing: -0.05,
                                      fontFeatures: VabcTheme.tabular,
                                      fontWeight: FontWeight.w600,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _FrostedAppBarAction(
                        tooltip: s.nearMeTooltip,
                        onTap: () => openVictorioNearMe(
                          context,
                          state,
                          allowBooking: true,
                        ),
                        icon: Icon(
                          CupertinoIcons.location,
                          size: 19,
                          color: p.heading,
                        ),
                      ),
                      _FrostedAppBarAction(
                        tooltip: s.remindersTooltip,
                        onTap: () => showNotificationsSheet(context, state),
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Icon(
                              CupertinoIcons.bell,
                              size: 19,
                              color: p.heading,
                            ),
                            if (unread > 0)
                              Positioned(
                                right: -1,
                                top: -1,
                                child: Container(
                                  width: 8.5,
                                  height: 8.5,
                                  decoration: BoxDecoration(
                                    color: p.cat3Fg,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: p.surface,
                                      width: 1.3,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: state.currentTab,
        children: <Widget>[
          _TabTransitionPane(
            active: state.currentTab == 0,
            child: HomeScreen(state: state),
          ),
          _TabTransitionPane(
            active: state.currentTab == 1,
            child: QrPassScreen(state: state),
          ),
          _TabTransitionPane(
            active: state.currentTab == 2,
            child: WoundCheckScreen(state: state),
          ),
          _TabTransitionPane(
            active: state.currentTab == 3,
            child: VisitsScreen(state: state),
          ),
          _TabTransitionPane(
            active: state.currentTab == 4,
            child: ProfileScreen(state: state),
          ),
        ],
      ),
      floatingActionButton: AppGuideFloatingButton(state: state),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: _PatientBottomBar(
          currentTab: state.currentTab,
          onSelectTab: state.setTab,
        ),
      ),
    );
  }
}

class _FrostedAppBarAction extends StatelessWidget {
  const _FrostedAppBarAction({
    required this.tooltip,
    required this.onTap,
    required this.icon,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Tooltip(
      message: tooltip,
      child: TactilePress(
        onTap: onTap,
        pressScale: 0.92,
        semanticButton: true,
        semanticLabel: tooltip,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.canvas.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: p.border.withValues(alpha: 0.65),
                  width: 0.6,
                ),
              ),
              alignment: Alignment.center,
              child: icon,
            ),
          ),
        ),
      ),
    );
  }
}

class _TabTransitionPane extends StatelessWidget {
  const _TabTransitionPane({
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    if (reduce) return child;

    return AnimatedOpacity(
      opacity: active ? 1.0 : 0.0,
      duration: VabcMotion.quick,
      curve: VabcMotion.easeOut,
      child: AnimatedSlide(
        offset: active ? Offset.zero : const Offset(0, 0.012),
        duration: VabcMotion.quick,
        curve: VabcMotion.easeOut,
        child: child,
      ),
    );
  }
}

class _PatientBottomBar extends StatelessWidget {
  const _PatientBottomBar({
    required this.currentTab,
    required this.onSelectTab,
  });

  final int currentTab;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final isScannerActive = currentTab == 2;
    final reduce = VabcMotion.reduceMotion(context);
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: SizedBox(
          height: 82,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: <Widget>[
              VabcFrostedBar(
                backgroundColor: p.isDark ? p.surfaceElevated : p.surface,
                opacity: p.isDark ? 0.88 : 0.90,
                blurSigma: 26,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: p.isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : p.border.withValues(alpha: 0.72),
                  width: 0.9,
                ),
                boxShadow: p.isDark
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 26,
                          spreadRadius: -2,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : <BoxShadow>[
                        BoxShadow(
                          color: VabcColors.navyDark.withValues(alpha: 0.14),
                          blurRadius: 24,
                          spreadRadius: -2,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: VabcColors.navyDark.withValues(alpha: 0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                child: SizedBox(
                  height: 64,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _NavTabButton(
                            icon: CupertinoIcons.house,
                            activeIcon: CupertinoIcons.house_fill,
                            label: s.navHome,
                            selected: currentTab == 0,
                            onTap: () => onSelectTab(0),
                          ),
                        ),
                        Expanded(
                          child: _NavTabButton(
                            icon: CupertinoIcons.qrcode,
                            activeIcon: CupertinoIcons.qrcode,
                            label: s.navQrPass,
                            selected: currentTab == 1,
                            onTap: () => onSelectTab(1),
                          ),
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: AnimatedDefaultTextStyle(
                                duration: reduce
                                    ? Duration.zero
                                    : VabcMotion.quick,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  letterSpacing: -0.05,
                                  fontWeight: isScannerActive
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isScannerActive
                                      ? p.heading
                                      : p.ceruleanText,
                                ),
                                child: Text(
                                  s.navScan,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _NavTabButton(
                            icon: CupertinoIcons.calendar,
                            activeIcon: CupertinoIcons.calendar_today,
                            label: s.navVisits,
                            selected: currentTab == 3,
                            onTap: () => onSelectTab(3),
                          ),
                        ),
                        Expanded(
                          child: _NavTabButton(
                            icon: CupertinoIcons.person,
                            activeIcon: CupertinoIcons.person_fill,
                            label: s.navProfile,
                            selected: currentTab == 4,
                            onTap: () => onSelectTab(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: TactilePress(
                  onTap: () => onSelectTab(2),
                  pressScale: 0.93,
                  heavyHaptic: true,
                  semanticButton: true,
                  semanticLabel: s.woundCheckSemantic,
                  child: AnimatedContainer(
                    duration: reduce ? Duration.zero : VabcMotion.quick,
                    curve: VabcMotion.easeOut,
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isScannerActive
                            ? const <Color>[
                                VabcColors.navy,
                                VabcColors.navyDark,
                              ]
                            : const <Color>[
                                VabcColors.cerulean,
                                VabcColors.ceruleanHover,
                              ],
                      ),
                      border: Border.all(
                        color: isScannerActive
                            ? VabcColors.mint
                            : (p.isDark ? p.surfaceElevated : p.surface),
                        width: 3.0,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: (isScannerActive
                                  ? VabcColors.navyDark
                                  : VabcColors.ceruleanHover)
                              .withValues(alpha: p.isDark ? 0.42 : 0.30),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                        BoxShadow(
                          color: VabcColors.navy.withValues(alpha: 0.1),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.document_scanner_rounded,
                      size: 26,
                      color: isScannerActive ? VabcColors.mint : Colors.white,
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

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    final p = VabcColors.of(context);
    final color = selected ? p.ceruleanText : p.textMuted;

    return TactilePress(
      onTap: onTap,
      pressScale: 0.92,
      semanticButton: true,
      semanticLabel: label,
      child: AnimatedContainer(
        duration: reduce ? Duration.zero : VabcMotion.quick,
        curve: VabcMotion.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: selected
              ? (p.isDark
                  ? VabcColors.cerulean.withValues(alpha: 0.22)
                  : p.ceruleanSoft.withValues(alpha: 0.85))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedScale(
              scale: selected && !reduce ? 1.06 : 1.0,
              duration: reduce ? Duration.zero : VabcMotion.quick,
              curve: VabcMotion.easeOut,
              child: Icon(
                selected ? activeIcon : icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: reduce ? Duration.zero : VabcMotion.quick,
              style: TextStyle(
                fontSize: 10.5,
                letterSpacing: -0.05,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
