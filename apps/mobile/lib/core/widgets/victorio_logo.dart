import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Official Victorio Animal Bite Center seal rendered from the transparent emblem PNG.
class VictorioLogo extends StatelessWidget {
  const VictorioLogo({
    this.size = 116,
    this.showTextRing = true,
    this.elevated = false,
    super.key,
  });

  final double size;
  final bool showTextRing;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);

    return Semantics(
      image: true,
      label: 'Victorio Animal Bite Center logo',
      child: showTextRing
          ? SizedBox(
              width: size,
              height: elevated ? size + 16 : size,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  p.isDark
                      ? Container(
                          width: size,
                          height: size,
                          padding: EdgeInsets.all(size * 0.045),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: VabcColors.surface,
                            border: Border.all(
                              color: VabcColors.mint.withValues(alpha: 0.45),
                              width: 1.4,
                            ),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.42),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                              BoxShadow(
                                color: VabcColors.cerulean.withValues(
                                  alpha: 0.14,
                                ),
                                blurRadius: 18,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/images/victorio_abc_logo.png',
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        )
                      : Image.asset(
                          'assets/images/victorio_abc_logo.png',
                          width: size,
                          height: size,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                  if (elevated) ...<Widget>[
                    const SizedBox(height: 4),
                    Container(
                      width: size * 0.54,
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: (p.isDark ? Colors.black : VabcColors.navyDark)
                                .withValues(alpha: p.isDark ? 0.35 : 0.09),
                            blurRadius: 16,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            )
          : Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VabcColors.surface,
                border: Border.all(
                  color: (p.isDark ? VabcColors.mint : VabcColors.border)
                      .withValues(alpha: 0.72),
                  width: 0.9,
                ),
              ),
              child: ClipOval(
                child: Transform.scale(
                  scale: 1.34,
                  child: Image.asset(
                    'assets/images/victorio_abc_logo.png',
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),
    );
  }
}
