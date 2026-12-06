import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Standard iOS-refined surface card with hairline border & adaptive layered depth.
class VabcCard extends StatelessWidget {
  const VabcCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 16,
    this.borderColor,
    this.backgroundColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final isDefaultBorder = borderColor == null;
    final resolvedBorder = borderColor ?? p.border;
    final resolvedBg = backgroundColor ?? p.surface;

    return Container(
      decoration: BoxDecoration(
        color: resolvedBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isDefaultBorder
              ? resolvedBorder.withValues(alpha: p.isDark ? 0.9 : 0.72)
              : resolvedBorder,
          width: isDefaultBorder ? 0.75 : 1.25,
        ),
        boxShadow: p.isDark
            ? <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : <BoxShadow>[
                BoxShadow(
                  color: VabcColors.navy.withValues(alpha: 0.045),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: VabcColors.navy.withValues(alpha: 0.05),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
