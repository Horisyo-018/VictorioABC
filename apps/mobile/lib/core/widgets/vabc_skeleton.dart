import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'ios_motion.dart';
import 'vabc_card.dart';

class _VabcShimmerScope extends InheritedWidget {
  const _VabcShimmerScope({
    required this.animation,
    required this.reduceMotion,
    required super.child,
  });

  final Animation<double> animation;
  final bool reduceMotion;

  static _VabcShimmerScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_VabcShimmerScope>();
  }

  @override
  bool updateShouldNotify(_VabcShimmerScope oldWidget) {
    return animation != oldWidget.animation ||
        reduceMotion != oldWidget.reduceMotion;
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.slidePercent);

  final double slidePercent;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (slidePercent * 2.4 - 1.2),
      0,
      0,
    );
  }
}

/// Theme-aware, reduced-motion-respecting shimmer driver for skeleton surfaces.
class VabcShimmer extends StatefulWidget {
  const VabcShimmer({required this.child, super.key});

  final Widget child;

  @override
  State<VabcShimmer> createState() => _VabcShimmerState();
}

class _VabcShimmerState extends State<VabcShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = VabcMotion.reduceMotion(context);
    if (reduce) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    return _VabcShimmerScope(
      animation: _controller,
      reduceMotion: reduce,
      child: widget.child,
    );
  }
}

/// Rounded rectangular shimmer placeholder.
class VabcSkeletonBox extends StatelessWidget {
  const VabcSkeletonBox({
    this.width,
    required this.height,
    this.radius = 10,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final scope = _VabcShimmerScope.maybeOf(context);
    final reduce = scope?.reduceMotion ?? VabcMotion.reduceMotion(context);
    final baseColor = p.surfaceSubtle;
    final highlightColor = Color.lerp(
          p.surfaceSubtle,
          p.isDark ? p.surfaceElevated : p.surface,
          p.isDark ? 0.72 : 0.85,
        ) ??
        p.surfaceElevated;

    if (scope == null || reduce) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: scope.animation,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: <Color>[baseColor, highlightColor, baseColor],
              stops: const <double>[0.15, 0.5, 0.85],
              transform: _SlidingGradientTransform(scope.animation.value),
            ),
          ),
        );
      },
    );
  }
}

/// Pill-rounded text line placeholder.
class VabcSkeletonLine extends StatelessWidget {
  const VabcSkeletonLine({
    this.width,
    this.height = 14,
    super.key,
  });

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return VabcSkeletonBox(
      width: width,
      height: height,
      radius: height / 2,
    );
  }
}

/// Circular avatar or icon placeholder.
class VabcSkeletonCircle extends StatelessWidget {
  const VabcSkeletonCircle({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return VabcSkeletonBox(
      width: size,
      height: size,
      radius: size / 2,
    );
  }
}

Widget _wrapSkeleton({required Widget child}) {
  return Semantics(
    label: 'Loading...',
    excludeSemantics: true,
    child: VabcShimmer(child: child),
  );
}

/// Skeleton layout matching [HomeScreen].
class HomeSkeletonView extends StatelessWidget {
  const HomeSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return _wrapSkeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
        children: <Widget>[
          const Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              VabcSkeletonCircle(size: 42),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    VabcSkeletonLine(width: 110, height: 11),
                    SizedBox(height: 8),
                    VabcSkeletonLine(width: 210, height: 22),
                    SizedBox(height: 8),
                    VabcSkeletonLine(width: 165, height: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    VabcSkeletonLine(width: 120, height: 12),
                    VabcSkeletonBox(width: 72, height: 22, radius: 11),
                  ],
                ),
                const SizedBox(height: 12),
                const VabcSkeletonLine(width: 190, height: 20),
                const SizedBox(height: 8),
                const VabcSkeletonLine(width: 240, height: 14),
                const SizedBox(height: 14),
                const VabcSkeletonBox(height: 10, radius: 5),
                const SizedBox(height: 14),
                VabcSkeletonBox(height: 46, radius: 12),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: <Widget>[
              Expanded(
                child: VabcCard(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      VabcSkeletonCircle(size: 36),
                      SizedBox(height: 12),
                      VabcSkeletonLine(width: 96, height: 15),
                      SizedBox(height: 6),
                      VabcSkeletonLine(width: 76, height: 12),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: VabcCard(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      VabcSkeletonCircle(size: 36),
                      SizedBox(height: 12),
                      VabcSkeletonLine(width: 96, height: 15),
                      SizedBox(height: 6),
                      VabcSkeletonLine(width: 76, height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Skeleton layout matching [QrPassScreen].
class QrPassSkeletonView extends StatelessWidget {
  const QrPassSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final pad = MediaQuery.paddingOf(context);
    return _wrapSkeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, pad.top + 14, 18, pad.bottom + 80),
        children: <Widget>[
          const VabcSkeletonLine(width: 150, height: 24),
          const SizedBox(height: 12),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: p.border.withValues(alpha: p.isDark ? 0.9 : 0.72),
                width: 0.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[VabcColors.navy, VabcColors.navyDark],
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          VabcSkeletonLine(width: 135, height: 11),
                          VabcSkeletonLine(width: 70, height: 11),
                        ],
                      ),
                      SizedBox(height: 12),
                      VabcSkeletonLine(width: 190, height: 20),
                      SizedBox(height: 8),
                      VabcSkeletonLine(width: 130, height: 12),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Center(
                    child: VabcSkeletonBox(width: 196, height: 196, radius: 16),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  color: p.mintSoft,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      VabcSkeletonLine(width: 140, height: 12),
                      VabcSkeletonLine(width: 72, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                VabcSkeletonLine(width: 140, height: 15),
                SizedBox(height: 10),
                VabcSkeletonLine(height: 12),
                SizedBox(height: 8),
                VabcSkeletonLine(width: 220, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton layout matching [PepScheduleView].
class PepScheduleSkeletonView extends StatelessWidget {
  const PepScheduleSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return _wrapSkeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
        children: <Widget>[
          const VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    VabcSkeletonLine(width: 155, height: 18),
                    VabcSkeletonBox(width: 74, height: 22, radius: 11),
                  ],
                ),
                SizedBox(height: 10),
                VabcSkeletonLine(width: 210, height: 14),
                SizedBox(height: 12),
                VabcSkeletonBox(height: 10, radius: 5),
                SizedBox(height: 12),
                VabcSkeletonBox(width: 130, height: 24, radius: 12),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < 3 ? 12 : 0),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: VabcSkeletonCircle(size: 28),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: VabcCard(
                      padding: EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          VabcSkeletonLine(width: 135, height: 15),
                          SizedBox(height: 8),
                          VabcSkeletonLine(width: 190, height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Skeleton layout matching [AppointmentsView].
class AppointmentsSkeletonView extends StatelessWidget {
  const AppointmentsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return _wrapSkeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
        children: const <Widget>[
          VabcSkeletonBox(height: 52, radius: 14),
          SizedBox(height: 18),
          VabcSkeletonLine(width: 120, height: 12),
          SizedBox(height: 10),
          _AppointmentCardSkeleton(),
          SizedBox(height: 12),
          _AppointmentCardSkeleton(),
        ],
      ),
    );
  }
}

class _AppointmentCardSkeleton extends StatelessWidget {
  const _AppointmentCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const VabcCard(
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              VabcSkeletonBox(width: 34, height: 34, radius: 9),
              SizedBox(width: 10),
              Expanded(child: VabcSkeletonLine(width: 150, height: 15)),
              SizedBox(width: 8),
              VabcSkeletonBox(width: 64, height: 22, radius: 11),
            ],
          ),
          SizedBox(height: 10),
          VabcSkeletonLine(width: 200, height: 13),
          SizedBox(height: 6),
          VabcSkeletonLine(width: 140, height: 12),
        ],
      ),
    );
  }
}

/// Skeleton layout matching Step 3 time slots inside [BookVisitSheet].
class BookingSlotsSkeletonView extends StatelessWidget {
  const BookingSlotsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return _wrapSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const SizedBox(height: 10),
          const Row(
            children: <Widget>[
              VabcSkeletonCircle(size: 16),
              SizedBox(width: 6),
              VabcSkeletonLine(width: 90, height: 12),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List<Widget>.generate(
              6,
              (_) => const VabcSkeletonBox(width: 88, height: 44, radius: 12),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: <Widget>[
              VabcSkeletonCircle(size: 16),
              SizedBox(width: 6),
              VabcSkeletonLine(width: 96, height: 12),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List<Widget>.generate(
              6,
              (_) => const VabcSkeletonBox(width: 88, height: 44, radius: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton layout matching clinic branch cards in [VictorioNearMeSheet] and [BookVisitSheet].
class BranchListSkeletonView extends StatelessWidget {
  const BranchListSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return _wrapSkeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 3; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < 2 ? 10 : 0),
              child: const VabcCard(
                padding: EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    VabcSkeletonBox(width: 38, height: 38, radius: 10),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          VabcSkeletonLine(width: 150, height: 15),
                          SizedBox(height: 7),
                          VabcSkeletonLine(width: 210, height: 12),
                          SizedBox(height: 6),
                          VabcSkeletonLine(width: 110, height: 11),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    VabcSkeletonBox(width: 54, height: 22, radius: 11),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Skeleton layout matching [NotificationsSheet].
class NotificationsSkeletonView extends StatelessWidget {
  const NotificationsSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return _wrapSkeleton(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => const VabcCard(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  VabcSkeletonBox(width: 32, height: 32, radius: 9),
                  SizedBox(width: 10),
                  Expanded(child: VabcSkeletonLine(width: 165, height: 14)),
                ],
              ),
              SizedBox(height: 10),
              VabcSkeletonLine(height: 12),
              SizedBox(height: 6),
              VabcSkeletonLine(width: 185, height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton layout matching [ProfileScreen].
class ProfileSkeletonView extends StatelessWidget {
  const ProfileSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return _wrapSkeleton(
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
        children: const <Widget>[
          VabcSkeletonLine(width: 105, height: 11),
          SizedBox(height: 8),
          VabcSkeletonLine(width: 170, height: 24),
          SizedBox(height: 16),
          VabcCard(
            child: Row(
              children: <Widget>[
                VabcSkeletonCircle(size: 52),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      VabcSkeletonLine(width: 165, height: 17),
                      SizedBox(height: 8),
                      VabcSkeletonLine(width: 130, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          _SettingsGroupSkeleton(),
          SizedBox(height: 14),
          _SettingsGroupSkeleton(),
        ],
      ),
    );
  }
}

class _SettingsGroupSkeleton extends StatelessWidget {
  const _SettingsGroupSkeleton();

  @override
  Widget build(BuildContext context) {
    return VabcCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: <Widget>[
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 14),
            const Row(
              children: <Widget>[
                VabcSkeletonBox(width: 32, height: 32, radius: 9),
                SizedBox(width: 12),
                Expanded(child: VabcSkeletonLine(width: 155, height: 14)),
                SizedBox(width: 8),
                VabcSkeletonBox(width: 18, height: 18, radius: 6),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
