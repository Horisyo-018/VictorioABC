import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'ios_motion.dart';

/// Borderless inline status label (icon + crisp text, zero pill shape).
class InlineStatusLabel extends StatelessWidget {
  const InlineStatusLabel({
    required this.label,
    required this.color,
    this.icon,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.05,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Flat 10px-radius information strip with a 3.5px solid left accent bar.
class AccentInfoStrip extends StatelessWidget {
  const AccentInfoStrip({
    required this.child,
    required this.accentColor,
    required this.backgroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.borderRadius = 10,
    super.key,
  });

  final Widget child;
  final Color accentColor;
  final Color backgroundColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border(left: BorderSide(color: accentColor, width: 3.5)),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Tactile rectangular 10px-radius option selector with zero layout shift on select.
/// Fixed border width, font weight, and optional icon keep width/height constant.
class SelectableBox extends StatelessWidget {
  const SelectableBox({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    final p = VabcColors.of(context);
    final bg = !enabled
        ? p.surfaceSubtle
        : selected
            ? p.ceruleanSoft
            : p.surface;
    final fg = !enabled
        ? p.textMuted
        : selected
            ? p.ceruleanText
            : p.textPrimary;
    final border = selected
        ? VabcColors.cerulean
        : p.border.withValues(alpha: 0.72);

    return Semantics(
      selected: selected,
      child: TactilePress(
        onTap: enabled ? onTap : null,
        pressScale: 0.96,
        borderRadius: BorderRadius.circular(10),
        semanticLabel: label,
        semanticButton: true,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          curve: VabcMotion.easeOut,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: 1.5),
            boxShadow: selected && enabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: VabcColors.cerulean.withValues(
                        alpha: p.isDark ? 0.22 : 0.14,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    letterSpacing: -0.1,
                    fontWeight: FontWeight.w600,
                    color: fg,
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

/// Dashed border container visually isolating unverified AI triage outputs.
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    required this.child,
    this.color,
    this.backgroundColor,
    this.borderRadius = 16,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final Color? color;
  final Color? backgroundColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: color ?? p.navyText,
        borderRadius: borderRadius,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor ?? p.surface,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.borderRadius,
  });

  final Color color;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(borderRadius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.5;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.borderRadius != borderRadius;
  }
}
