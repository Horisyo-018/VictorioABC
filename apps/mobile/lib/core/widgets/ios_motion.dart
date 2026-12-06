import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_strings.dart';
import '../theme/app_colors.dart';

/// Shared iOS motion curves, durations, and reduced-motion query helper.
class VabcMotion {
  const VabcMotion._();

  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Curve iosSheet = Cubic(0.32, 0.72, 0, 1);

  static const Duration press = Duration(milliseconds: 110);
  static const Duration quick = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 260);

  static bool hapticsEnabled = true;
  static bool forceReduceMotion = false;

  static bool reduceMotion(BuildContext context) {
    return forceReduceMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
  }
}

/// Finite one-shot fade + 8px rise entrance animation for inner screen headers/cards.
class VabcEntrance extends StatefulWidget {
  const VabcEntrance({
    required this.child,
    this.delayMs = 0,
    super.key,
  });

  final Widget child;
  final int delayMs;

  @override
  State<VabcEntrance> createState() => _VabcEntranceState();
}

class _VabcEntranceState extends State<VabcEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: VabcMotion.standard,
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: VabcMotion.easeOut);
    if (widget.delayMs == 0) {
      _ctrl.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (VabcMotion.reduceMotion(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _anim,
      child: widget.child,
      builder: (context, child) {
        final t = _anim.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 8 * (1.0 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Immediate pointer-down scale + opacity feedback with optional haptics.
class TactilePress extends StatefulWidget {
  const TactilePress({
    required this.child,
    this.onTap,
    this.pressScale = 0.97,
    this.haptic = true,
    this.heavyHaptic = false,
    this.borderRadius,
    this.semanticLabel,
    this.semanticButton = false,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressScale;
  final bool haptic;
  final bool heavyHaptic;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool semanticButton;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onTap == null) return;
    _setPressed(true);
    if (widget.haptic && VabcMotion.hapticsEnabled) {
      if (widget.heavyHaptic) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduce = VabcMotion.reduceMotion(context);
    final targetScale =
        enabled && _pressed && !reduce ? widget.pressScale : 1.0;
    final targetOpacity = enabled && _pressed ? 0.88 : 1.0;

    Widget content = AnimatedScale(
      scale: targetScale,
      duration: reduce ? Duration.zero : VabcMotion.press,
      curve: VabcMotion.easeOut,
      child: AnimatedOpacity(
        opacity: targetOpacity,
        duration: reduce ? Duration.zero : VabcMotion.press,
        curve: VabcMotion.easeOut,
        child: widget.child,
      ),
    );

    if (widget.borderRadius != null) {
      content = ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: content,
      );
    }

    content = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? _handleTapDown : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      child: content,
    );

    if (enabled || widget.semanticLabel != null) {
      return Semantics(
        button: widget.semanticButton || enabled,
        enabled: enabled,
        label: widget.semanticLabel,
        onTap: widget.onTap,
        child: content,
      );
    }
    return content;
  }
}

/// Zero-conflict pointer-down press scale + haptic wrapper for Material buttons.
class TactileButton extends StatefulWidget {
  const TactileButton({
    required this.child,
    this.pressScale = 0.97,
    this.heavyHaptic = false,
    super.key,
  });

  final Widget child;
  final double pressScale;
  final bool heavyHaptic;

  @override
  State<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends State<TactileButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    return Listener(
      onPointerDown: (_) {
        _setPressed(true);
        if (VabcMotion.hapticsEnabled) {
          if (widget.heavyHaptic) {
            HapticFeedback.mediumImpact();
          } else {
            HapticFeedback.lightImpact();
          }
        }
      },
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && !reduce ? widget.pressScale : 1.0,
        duration: reduce ? Duration.zero : VabcMotion.press,
        curve: VabcMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Translucent blurred iOS chrome surface with high-contrast solid fallback.
class VabcFrostedBar extends StatelessWidget {
  const VabcFrostedBar({
    required this.child,
    this.backgroundColor,
    this.opacity = 0.84,
    this.blurSigma = 20,
    this.border,
    super.key,
  });

  final Widget child;
  final Color? backgroundColor;
  final double opacity;
  final double blurSigma;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final effectiveBg = backgroundColor ?? p.surface;
    final highContrast = MediaQuery.highContrastOf(context);
    if (highContrast) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveBg,
          border: border,
        ),
        child: child,
      );
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: effectiveBg.withValues(alpha: opacity),
            border: border,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Standard iOS sheet top handle, optional header, and 44x44 close control.
class VabcSheetChrome extends StatelessWidget {
  const VabcSheetChrome({
    this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.showClose = true,
    this.onClose,
    super.key,
  });

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showClose;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final hasHeader = title != null || trailing != null || showClose;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: Container(
            width: 36,
            height: 5,
            decoration: BoxDecoration(
              color: (p.isDark ? Colors.white : VabcColors.navy).withValues(
                alpha: 0.24,
              ),
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        ),
        if (hasHeader) ...<Widget>[
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[
                leading ?? const SizedBox.shrink(),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (title != null)
                      Text(
                        title ?? '',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing ?? const SizedBox.shrink(),
              if (showClose)
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: s.closeTooltip,
                    padding: EdgeInsets.zero,
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                    icon: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: p.surfaceSubtle,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: p.heading,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Uppercase grouped-list section header in iOS Settings / Health style.
class VabcSectionHeader extends StatelessWidget {
  const VabcSectionHeader({
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 8),
    super.key,
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.25,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: p.textSecondary,
              ),
            ),
          ),
          if (trailing != null) trailing ?? const SizedBox.shrink(),
        ],
      ),
    );
  }
}

/// Concentric squircle icon tile using existing soft-tinted VabcColors.
class VabcTintedIconBox extends StatelessWidget {
  const VabcTintedIconBox({
    required this.icon,
    this.size = 36,
    this.radius = 10,
    this.iconSize = 19,
    this.backgroundColor,
    this.iconColor,
    super.key,
  });

  final IconData icon;
  final double size;
  final double radius;
  final double iconSize;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? p.ceruleanSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor ?? p.ceruleanText,
      ),
    );
  }
}

/// Segmented horizontal progress bar (non-pill 4px radius segments).
class VabcSegmentedProgressBar extends StatelessWidget {
  const VabcSegmentedProgressBar({
    required this.completed,
    required this.total,
    this.activeIndex,
    super.key,
  });

  final int completed;
  final int total;
  final int? activeIndex;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    final reduce = VabcMotion.reduceMotion(context);
    final p = VabcColors.of(context);

    return Row(
      children: List<Widget>.generate(total, (index) {
        final isDone = index < completed;
        final isActive = !isDone && activeIndex == index;
        final color = isDone
            ? VabcColors.mint
            : isActive
                ? VabcColors.cerulean
                : p.surfaceSubtle;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == total - 1 ? 0 : 5),
            child: AnimatedContainer(
              duration: reduce ? Duration.zero : VabcMotion.standard,
              curve: VabcMotion.easeOut,
              height: 7,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Reduced-motion-safe [AnimatedSize] that omits the animator when animations are disabled.
class VabcAnimatedSize extends StatelessWidget {
  const VabcAnimatedSize({
    required this.child,
    this.duration = VabcMotion.standard,
    this.curve = VabcMotion.easeOut,
    this.alignment = Alignment.topCenter,
    super.key,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (VabcMotion.reduceMotion(context)) {
      return child;
    }
    return AnimatedSize(
      duration: duration,
      curve: curve,
      alignment: alignment,
      child: child,
    );
  }
}

/// iOS-style bouncing scroll physics across touch, trackpad, and mouse preview.
class VabcScrollBehavior extends MaterialScrollBehavior {
  const VabcScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }
}

/// Opens a unified iOS-styled modal bottom sheet with 24px corners and subtle scrim.
Future<T?> showVabcSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
}) {
  final p = VabcColors.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    barrierColor: (p.isDark ? Colors.black : VabcColors.navyDark).withValues(
      alpha: p.isDark ? 0.62 : 0.36,
    ),
    backgroundColor: backgroundColor ?? p.canvas,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: builder,
  );
}
