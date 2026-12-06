import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/permission_rationale.dart';
import '../../core/widgets/vabc_card.dart';
import '../appointments/book_visit_sheet.dart';

/// Opens the "Victorio Near Me" clinic finder from Login, Home, or Profile.
Future<void> openVictorioNearMe(
  BuildContext context,
  VabcAppState state, {
  required bool allowBooking,
}) {
  state.completeOnboardingStep(OnboardingStep.findNearMe);
  return showVabcSheet<void>(
    context: context,
    builder: (_) => VictorioNearMeSheet(
      state: state,
      allowBooking: allowBooking,
    ),
  );
}

class VictorioNearMeSheet extends StatelessWidget {
  const VictorioNearMeSheet({
    required this.state,
    required this.allowBooking,
    super.key,
  });

  final VabcAppState state;
  final bool allowBooking;

  void _showDirectionsPreview(
    BuildContext context,
    BranchDistanceEstimate estimate,
  ) {
    final p = VabcColors.of(context);
    final s = state.strings;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(
          s.directionsTitle(estimate.branch.code, estimate.branch.name),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              estimate.branch.address,
              style: Theme.of(dialogCtx).textTheme.bodyLarge,
            ),
            const SizedBox(height: 10),
            AccentInfoStrip(
              accentColor: VabcColors.cerulean,
              backgroundColor: p.ceruleanSoft,
              child: Text(
                '${s.directionsDrive(estimate.distanceKm, estimate.travelMinutes)}\n${estimate.routeHint}',
                style: TextStyle(
                  fontSize: 13,
                  fontFeatures: VabcTheme.tabular,
                  color: p.heading,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.directionsDemoNote,
              style: Theme.of(dialogCtx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(s.closeTooltip),
          ),
        ],
      ),
    );
  }

  void _handleBookOrPrompt(
    BuildContext context,
    ClinicBranch branch,
  ) {
    final p = VabcColors.of(context);
    final s = state.strings;
    Navigator.of(context).pop();
    if (allowBooking) {
      showBookVisitSheet(context, state, initialBranch: branch);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(
          s.selectedBranchSignInToast(branch.code, branch.name),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;
        final estimates = state.branchesByDistance;

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.88,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                  child: VabcSheetChrome(
                    title: s.victorioNearMe,
                    subtitle: s.nearMeSubtitle(state.selectedArea),
                    leading: VabcTintedIconBox(
                      icon: CupertinoIcons.location_fill,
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
                      _BulacanMapPreview(
                        selectedArea: state.selectedArea,
                        strings: s,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              s.yourCurrentArea,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final allowed = await ensureDemoPermission(
                                context,
                                state,
                                DemoPermission.location,
                              );
                              if (!context.mounted || !allowed) return;
                              state.setSelectedArea('Baliwag');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: p.snackBarBg,
                                  content: Text(s.gpsSetToast),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: p.ceruleanText,
                            ),
                            icon: const Icon(
                              CupertinoIcons.location_circle,
                              size: 16,
                            ),
                            label: Text(s.useGpsDemo),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: VabcAppState.nearMeAreas
                            .map(
                              (area) => SelectableBox(
                                label: area,
                                selected: state.selectedArea == area,
                                onTap: () => state.setSelectedArea(area),
                              ),
                            )
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 18),
                      VabcSectionHeader(
                        title: s.clinicDistanceRanking,
                        padding: const EdgeInsets.only(bottom: 4),
                      ),
                      Text(
                        s.closestClinics,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      ...estimates.asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _NearestBranchCard(
                                rank: entry.key + 1,
                                estimate: entry.value,
                                allowBooking: allowBooking,
                                onDirections: () =>
                                    _showDirectionsPreview(context, entry.value),
                                onBook: () => _handleBookOrPrompt(
                                  context,
                                  entry.value.branch,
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
        );
      },
    );
  }
}

class _BulacanMapPreview extends StatelessWidget {
  const _BulacanMapPreview({
    required this.selectedArea,
    required this.strings,
  });

  final String selectedArea;
  final VabcStrings strings;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Container(
      height: 158,
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF14212C) : VabcColors.mintSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.border.withValues(alpha: 0.72),
          width: 0.8,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: (p.isDark ? Colors.black : VabcColors.navy)
                .withValues(alpha: p.isDark ? 0.28 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: CustomPaint(
                painter: _BulacanMapPainter(
                  selectedArea: selectedArea,
                  isDark: p.isDark,
                ),
              ),
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: p.border.withValues(alpha: 0.7),
                    width: 0.6,
                  ),
                ),
                child: Text(
                  strings.mapPreviewLabel(selectedArea),
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: -0.1,
                    fontWeight: FontWeight.w700,
                    color: p.heading,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: p.border.withValues(alpha: 0.7),
                    width: 0.6,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.circle,
                      size: 9,
                      color: VabcColors.cerulean,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      strings.mapLegendYou,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.heading,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.location_on,
                      size: 12,
                      color: p.navyText,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Victorio ABC',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.heading,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulacanMapPainter extends CustomPainter {
  const _BulacanMapPainter({
    required this.selectedArea,
    required this.isDark,
  });

  final String selectedArea;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.24)
          : Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : VabcColors.border)
          .withValues(alpha: isDark ? 0.08 : 0.35)
      ..strokeWidth = 0.8;

    for (var i = 1; i < 6; i++) {
      final y = size.height * (i / 6);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = 1; i < 6; i++) {
      final x = size.width * (i / 6);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    canvas.drawPath(
      Path()
        ..moveTo(0, size.height * 0.72)
        ..quadraticBezierTo(
          size.width * 0.48,
          size.height * 0.48,
          size.width,
          size.height * 0.25,
        ),
      roadPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width * 0.24, 0)
        ..lineTo(size.width * 0.68, size.height),
      roadPaint,
    );

    const branchPoints = <String, Offset>{
      'Baliwag': Offset(0.32, 0.38),
      'Santa Maria': Offset(0.55, 0.64),
      'Pandi': Offset(0.47, 0.50),
      'DRT': Offset(0.75, 0.28),
      'Meycauayan': Offset(0.62, 0.80),
      'Pulilan': Offset(0.21, 0.56),
    };

    final clinicOuter =
        Paint()..color = isDark ? VabcColors.ceruleanHover : VabcColors.navy;
    final clinicInner = Paint()..color = VabcColors.mint;
    for (final entry in branchPoints.entries) {
      final p = Offset(
        size.width * entry.value.dx,
        size.height * entry.value.dy,
      );
      canvas.drawCircle(p, 7, clinicOuter);
      canvas.drawCircle(p, 3, clinicInner);
    }

    final userRel = branchPoints[selectedArea] ?? const Offset(0.32, 0.38);
    final userPos = Offset(
      (size.width * userRel.dx) - 10,
      (size.height * userRel.dy) + 8,
    );
    canvas.drawCircle(
      userPos,
      20,
      Paint()..color = VabcColors.cerulean.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      userPos,
      11,
      Paint()..color = VabcColors.cerulean.withValues(alpha: 0.26),
    );
    canvas.drawCircle(userPos, 5.5, Paint()..color = VabcColors.cerulean);
  }

  @override
  bool shouldRepaint(_BulacanMapPainter oldDelegate) =>
      oldDelegate.selectedArea != selectedArea || oldDelegate.isDark != isDark;
}

class _NearestBranchCard extends StatelessWidget {
  const _NearestBranchCard({
    required this.rank,
    required this.estimate,
    required this.allowBooking,
    required this.onDirections,
    required this.onBook,
  });

  final int rank;
  final BranchDistanceEstimate estimate;
  final bool allowBooking;
  final VoidCallback onDirections;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final branch = estimate.branch;
    final isNearestActive = rank == 1 && branch.isBookable;

    return VabcCard(
      borderColor: isNearestActive ? VabcColors.cerulean : null,
      backgroundColor: branch.isBookable ? p.surface : p.surfaceSubtle,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${branch.code} · ${branch.name}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              InlineStatusLabel(
                label: s.branchStatus(branch.status),
                color: branch.isBookable ? p.mintText : p.cat2Fg,
                icon: branch.isBookable
                    ? Icons.check_circle_outline_rounded
                    : Icons.schedule_rounded,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                '${estimate.distanceKm.toStringAsFixed(1)} km · ~${estimate.travelMinutes} min',
                style: VabcTheme.monoIdStyleOf(context).copyWith(
                  fontSize: 13,
                  color: p.ceruleanText,
                ),
              ),
              if (isNearestActive)
                InlineStatusLabel(
                  label: s.nearestOpen,
                  color: p.mintText,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            branch.address,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 3),
          Text(
            '${branch.hours} · ${branch.contactNo}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TactileButton(
                  child: OutlinedButton.icon(
                    onPressed: onDirections,
                    icon: const Icon(Icons.directions_outlined, size: 17),
                    label: Text(s.directions),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TactileButton(
                  child: ElevatedButton.icon(
                    onPressed: branch.isBookable ? onBook : null,
                    icon: const Icon(CupertinoIcons.calendar_badge_plus, size: 17),
                    label: Text(allowBooking ? s.bookHere : s.selectClinic),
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
