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
    final patient = widget.state.patient;
    final activeName = widget.state.activeProfileName;
    final activeDep = widget.state.activeDependent;
    final medical = widget.state.activeMedicalInfo;
    final nextDose = widget.state.nextScheduledDose;
    final boostActive = _manualBrightnessBoost ?? widget.state.autoBoostQr;
    final hasAllergy = medical.allergiesDisplay != 'None known';

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 14, 18, pad.bottom + 80),
      children: <Widget>[
        Text(
          s.qrTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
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
                padding: const EdgeInsets.all(18),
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
                        const Icon(
                          Icons.verified_user_rounded,
                          color: VabcColors.mint,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.digitalPassportHeader,
                            style: const TextStyle(
                              color: VabcColors.mint,
                              fontSize: 11,
                              letterSpacing: 0.9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InlineStatusLabel(
                          label: widget.state.isOfflineMode
                              ? s.offlineReady
                              : s.synced,
                          color: VabcColors.mint,
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                      const SizedBox(height: 4),
                      InlineStatusLabel(
                        label: 'Child / Dependent Pass · ${activeDep.relationship}',
                        color: VabcColors.mint,
                        icon: CupertinoIcons.person_crop_circle,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.state.activeProfileUid,
                            style: VabcTheme.monoIdStyle.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        TactilePress(
                          onTap: () =>
                              _copyPatientId(widget.state.activeProfileUid),
                          pressScale: 0.95,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  CupertinoIcons.doc_on_doc,
                                  size: 14,
                                  color: VabcColors.mint,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    s.copyId,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: VabcColors.mint,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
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
                    const SizedBox(height: 10),
                    Text(
                      s.homeBranchLine(
                        patient.homeBranchCode,
                        patient.homeBranchName,
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: boostActive ? VabcColors.textSecondary : null,
                          ),
                    ),
                    const SizedBox(height: 10),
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
                            ? s.nextDoseBanner(
                                nextDose.doseNumber,
                                s.dayLabelText(nextDose.dayLabel),
                                nextDose.scheduledDateLabel,
                                nextDose.branchCode,
                                nextDose.branchName,
                              )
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
                  label: Text(s.openFullMedicalQr),
                ),
              ),
            ],
          ),
        ),
      ],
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
