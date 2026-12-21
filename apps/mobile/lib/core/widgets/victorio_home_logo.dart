import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Minimalist Victorio ABC post-login / homepage emblem rendered from the
/// transparent shield-V mark PNG, with optional adaptive framing and elevation.
class VictorioHomeLogo extends StatelessWidget {
  const VictorioHomeLogo({
    this.size = 40,
    this.elevated = false,
    this.framed = true,
    super.key,
  });

  final double size;
  final bool elevated;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final radius = BorderRadius.circular(size * 0.28);

    final image = Image.asset(
      'assets/images/victorio_home_logo.png',
      width: framed ? size * 0.82 : size,
      height: framed ? size * 0.82 : size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    final shadows = elevated
        ? <BoxShadow>[
            BoxShadow(
              color: (p.isDark ? Colors.black : VabcColors.navyDark).withValues(
                alpha: p.isDark ? 0.42 : 0.12,
              ),
              blurRadius: size * 0.36,
              offset: Offset(0, size * 0.12),
            ),
            BoxShadow(
              color: (p.isDark ? VabcColors.mint : VabcColors.cerulean)
                  .withValues(alpha: p.isDark ? 0.14 : 0.10),
              blurRadius: size * 0.28,
              spreadRadius: 0.5,
            ),
          ]
        : framed
            ? <BoxShadow>[
                BoxShadow(
                  color: (p.isDark ? Colors.black : VabcColors.navyDark)
                      .withValues(alpha: p.isDark ? 0.26 : 0.06),
                  blurRadius: size * 0.22,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null;

    return Semantics(
      image: true,
      label: 'Victorio ABC home emblem',
      child: framed
          ? Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.09),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: p.isDark
                      ? <Color>[p.surfaceElevated, p.surface]
                      : <Color>[VabcColors.surface, VabcColors.ceruleanSoft],
                ),
                border: Border.all(
                  color: (p.isDark ? VabcColors.mint : VabcColors.cerulean)
                      .withValues(alpha: p.isDark ? 0.38 : 0.28),
                  width: size >= 64 ? 1.4 : 1.0,
                ),
                boxShadow: shadows,
              ),
              child: Center(child: image),
            )
          : Container(
              width: size,
              height: size,
              decoration: shadows == null
                  ? null
                  : BoxDecoration(borderRadius: radius, boxShadow: shadows),
              child: Center(child: image),
            ),
    );
  }
}
