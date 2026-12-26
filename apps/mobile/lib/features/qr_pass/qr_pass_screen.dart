import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/qr_pass_matrix.dart';
import '../../core/widgets/vabc_card.dart';
import '../../core/widgets/vabc_skeleton.dart';
import '../family/family_profile_switcher_sheet.dart';
import '../profile/medical_qr_sheet.dart';

/// Digital QR Vaccination Passport above the fold (Apple Wallet pattern — Jakob's Law).
class QrPassScreen extends StatefulWidget {
  const QrPassScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<QrPassScreen> createState() => _QrPassScreenState();
}

class _QrPassScreenState extends State<QrPassScreen> {
  bool? _manualBrightnessBoost;

  Future<void> _copyPatientId(String uid) async {
    final s = VabcStrings.of(context);
    final p = VabcColors.of(context);
    if (VabcMotion.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    await Clipboard.setData(ClipboardData(text: uid));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.copiedPatientId(uid)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final reduce = VabcMotion.reduceMotion(context);
    final activeName = widget.state.activeProfileName;
    final activeDep = widget.state.activeDependent;
    final medical = widget.state.activeMedicalInfo;
    final nextDose = widget.state.nextScheduledDose;
    final boostActive = _manualBrightnessBoost ?? widget.state.autoBoostQr;
    final hasAllergy = medical.allergiesDisplay != 'None known';

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return AnimatedSwitcher(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          child: widget.state.isLoadingPatientData
              ? const QrPassSkeletonView(key: ValueKey<String>('qr-skeleton'))
              : ListView(
                  key: const ValueKey<String>('qr-content'),
                  padding: EdgeInsets.fromLTRB(
                      18, pad.top + 14, 18, pad.bottom + 80),
                  children: <Widget>[
        // Apple Wallet-inspired Digital Passport card (QR immediately above the fold)
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: p.border.withValues(alpha: p.isDark ? 0.9 : 0.72),
              width: 0.8,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: (p.isDark ? Colors.black : VabcColors.navy).withValues(
                  alpha: p.isDark ? 0.42 : 0.14,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: VabcColors.navy.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[VabcColors.navy, VabcColors.navyDark],
                  ),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 0.8,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            activeName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              letterSpacing: -0.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => showFamilyProfileSwitcherSheet(
                            context,
                            widget.state,
                          ),
                          icon: const Icon(
                            CupertinoIcons.person_2,
                            size: 15,
                            color: VabcColors.mint,
                          ),
                          label: Text(
                            s.switchLabel,
                            style: const TextStyle(
                              color: VabcColors.mint,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (activeDep != null) ...<Widget>[
                      const SizedBox(height: 2),
                      InlineStatusLabel(
                        label: activeDep.relationship,
                        color: VabcColors.mint,
                        icon: CupertinoIcons.person_crop_circle,
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedContainer(
                duration: reduce ? Duration.zero : VabcMotion.quick,
                curve: VabcMotion.easeOut,
                color: boostActive ? Colors.white : p.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                child: Column(
                  children: <Widget>[
                    AnimatedContainer(
                      duration: reduce ? Duration.zero : VabcMotion.quick,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: boostActive
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: VabcColors.cerulean.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 18,
                                  spreadRadius: 2,
                                ),
                              ]
                            : const <BoxShadow>[],
                      ),
                      child: QrPassMatrix(
                        payload: widget.state.scannableMedicalQrPayload,
                        size: 196,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        TactilePress(
                          onTap: () =>
                              _copyPatientId(widget.state.activeProfileUid),
                          pressScale: 0.95,
                          semanticButton: true,
                          semanticLabel: s.copyId,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: boostActive
                                  ? VabcColors.navy.withValues(alpha: 0.08)
                                  : p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: p.border.withValues(alpha: 0.7),
                                width: 0.7,
                              ),
                            ),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  widget.state.activeProfileUid,
                                  style: VabcTheme.monoIdStyle.copyWith(
                                    fontSize: 12.5,
                                    color: boostActive
                                        ? VabcColors.navyDark
                                        : p.heading,
                                  ),
                                ),
                                Icon(
                                  CupertinoIcons.doc_on_doc,
                                  size: 13.5,
                                  color: p.ceruleanText,
                                ),
                              ],
                            ),
                          ),
                        ),
                        SelectableBox(
                          label: boostActive ? s.boostOn : s.boostOff,
                          selected: boostActive,
                          icon: CupertinoIcons.sun_max_fill,
                          onTap: () => setState(
                            () => _manualBrightnessBoost = !boostActive,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _PassPerforationDivider(
                topColor: boostActive ? Colors.white : p.surface,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                color: VabcColors.mint,
                child: Row(
                  children: <Widget>[
                    const Icon(
                      CupertinoIcons.calendar_today,
                      size: 18,
                      color: VabcColors.navyDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nextDose != null
                            ? 'Next: ${s.dayLabelText(nextDose.dayLabel)} · ${nextDose.scheduledDateLabel} · ${nextDose.branchName}'
                            : s.allDosesComplete,
                        style: const TextStyle(
                          fontSize: 13,
                          letterSpacing: -0.1,
                          fontFeatures: VabcTheme.tabular,
                          fontWeight: FontWeight.w700,
                          color: VabcColors.navyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Chunk 2: Single scannable Medical Intake summary card (Miller's Law)
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AccentInfoStrip(
                accentColor: hasAllergy ? p.cat3Fg : p.mintText,
                backgroundColor: hasAllergy ? p.cat3Bg : p.mintSoft,
                child: Text(
                  '${medical.weightKg.toStringAsFixed(1)} kg · ${medical.bloodType} · ${s.allergiesPrefix(medical.allergiesDisplay)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontFeatures: VabcTheme.tabular,
                    fontWeight: FontWeight.w700,
                    color: hasAllergy ? p.cat3Fg : p.mintText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TactileButton(
                child: OutlinedButton.icon(
                  onPressed: () => showMedicalQrSheet(context, widget.state),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  icon: const Icon(CupertinoIcons.qrcode_viewfinder, size: 18),
                  label: const Text('Medical Info'),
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

class _PassPerforationDivider extends StatelessWidget {
  const _PassPerforationDivider({required this.topColor});

  final Color topColor;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return SizedBox(
      height: 16,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Container(
            height: 16,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[topColor, VabcColors.mint],
                stops: const <double>[0.5, 0.5],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: CustomPaint(
              size: const Size(double.infinity, 1),
              painter: _HorizontalDashPainter(
                color: p.heading.withValues(alpha: 0.22),
              ),
            ),
          ),
          Positioned(
            left: -8,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: p.canvas,
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.border.withValues(alpha: 0.7),
                  width: 0.6,
                ),
              ),
            ),
          ),
          Positioned(
            right: -8,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: p.canvas,
                shape: BoxShape.circle,
                border: Border.all(
                  color: p.border.withValues(alpha: 0.7),
                  width: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HorizontalDashPainter extends CustomPainter {
  const _HorizontalDashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    var x = 0.0;
    const dash = 5.0;
    const gap = 4.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + dash).clamp(0.0, size.width), 0),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_HorizontalDashPainter oldDelegate) =>
      oldDelegate.color != color;
}
