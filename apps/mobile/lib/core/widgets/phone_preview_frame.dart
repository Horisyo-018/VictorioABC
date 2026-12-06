import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Wraps the app in an elevated iPhone-grade showcase bezel on desktop Chrome viewports.
class PhonePreviewFrame extends StatelessWidget {
  const PhonePreviewFrame({
    required this.child,
    this.forceFrame = false,
    this.isDarkMode = false,
    super.key,
  });

  final Widget child;
  final bool forceFrame;
  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.fromBrightness(
      isDarkMode ? Brightness.dark : Brightness.light,
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showFrame =
              (kIsWeb || forceFrame) && constraints.maxWidth >= 520;
          if (!showFrame) return child;

          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDarkMode
                    ? const <Color>[Color(0xFF0A0D15), Color(0xFF141826)]
                    : const <Color>[
                        VabcColors.canvas,
                        VabcColors.surfaceSubtle,
                      ],
              ),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 424,
                    height: 904,
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        // Subtle hardware side buttons
                        Positioned(
                          left: 2,
                          top: 158,
                          child: Container(
                            width: 4,
                            height: 28,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A3F5B),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 2,
                          top: 204,
                          child: Container(
                            width: 4,
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A3F5B),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 2,
                          top: 266,
                          child: Container(
                            width: 4,
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A3F5B),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 2,
                          top: 224,
                          child: Container(
                            width: 4,
                            height: 74,
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A3F5B),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Main titanium-navy outer phone shell
                        Container(
                          width: 414,
                          height: 902,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                Color(0xFF282C42),
                                Color(0xFF191C2B),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(48),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 1.5,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: (isDarkMode
                                        ? Colors.black
                                        : VabcColors.navyDark)
                                    .withValues(alpha: isDarkMode ? 0.52 : 0.28),
                                blurRadius: 42,
                                offset: const Offset(0, 22),
                              ),
                              BoxShadow(
                                color: VabcColors.navy.withValues(alpha: 0.14),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(37),
                            child: Stack(
                              children: <Widget>[
                                Column(
                                  children: <Widget>[
                                    _SimulatedPhoneStatusBar(palette: p),
                                    Expanded(child: child),
                                  ],
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 5,
                                  child: IgnorePointer(
                                    child: _SimulatedHomeIndicator(
                                      isDark: isDarkMode,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SimulatedPhoneStatusBar extends StatelessWidget {
  const _SimulatedPhoneStatusBar({required this.palette});

  final VabcPalette palette;

  @override
  Widget build(BuildContext context) {
    final fg = palette.heading;

    return Container(
      height: 44,
      color: palette.surface,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: <Widget>[
          Text(
            '9:41',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              fontFeatures: VabcTheme.tabular,
              color: fg,
              decoration: TextDecoration.none,
            ),
          ),
          const Spacer(),
          // Dynamic Island capsule with subtle camera lens glint
          Container(
            width: 96,
            height: 24,
            padding: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0C12),
              borderRadius: BorderRadius.circular(14),
              border: palette.isDark
                  ? Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 0.7,
                    )
                  : null,
            ),
            alignment: Alignment.centerRight,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF282E4A),
                border: Border.all(
                  color: VabcColors.cerulean.withValues(alpha: 0.45),
                  width: 0.8,
                ),
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.signal_cellular_alt_rounded, size: 14, color: fg),
              const SizedBox(width: 4),
              Icon(Icons.wifi_rounded, size: 14, color: fg),
              const SizedBox(width: 4),
              Icon(Icons.battery_full_rounded, size: 16, color: fg),
            ],
          ),
        ],
      ),
    );
  }
}

class _SimulatedHomeIndicator extends StatelessWidget {
  const _SimulatedHomeIndicator({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 126,
        height: 4.5,
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : VabcColors.navyDark)
              .withValues(alpha: isDark ? 0.34 : 0.28),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
