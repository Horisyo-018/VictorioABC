import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/qr_pass_matrix.dart';
import '../../core/widgets/vabc_card.dart';

/// Shows the patient's scannable Medical Intake QR Code + Nurse Scan Simulator.
Future<void> showMedicalQrSheet(BuildContext context, VabcAppState state) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => _MedicalQrSheet(state: state),
  );
}

class _MedicalQrSheet extends StatefulWidget {
  const _MedicalQrSheet({required this.state});

  final VabcAppState state;

  @override
  State<_MedicalQrSheet> createState() => _MedicalQrSheetState();
}

class _MedicalQrSheetState extends State<_MedicalQrSheet> {
  bool _showSimulatedNurseScan = false;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final reduce = VabcMotion.reduceMotion(context);
    final summary = widget.state.scannableMedicalSummary;
    final activeMedical = widget.state.activeMedicalInfo;
    final hasAllergy = activeMedical.allergiesDisplay != 'None known';

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.86,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: <Widget>[
            VabcSheetChrome(
              title: s.medicalQrTitle,
              subtitle: s.medicalQrSubtitle,
            ),
            const SizedBox(height: 14),
            VabcCard(
              child: Column(
                children: <Widget>[
                  Text(
                    widget.state.activeProfileName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.state.activeProfileUid,
                    style: VabcTheme.monoIdStyleOf(context),
                  ),
                  const SizedBox(height: 14),
                  QrPassMatrix(
                    payload: widget.state.scannableMedicalQrPayload,
                    size: 184,
                  ),
                  const SizedBox(height: 12),
                  if (hasAllergy)
                    AccentInfoStrip(
                      accentColor: p.cat3Fg,
                      backgroundColor: p.cat3Bg,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                            color: p.cat3Fg,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.allergyAlertEncoded(
                                activeMedical.allergiesDisplay,
                              ),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: p.cat3Fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TactileButton(
                      child: ElevatedButton.icon(
                        onPressed: () => setState(
                          () =>
                              _showSimulatedNurseScan = !_showSimulatedNurseScan,
                        ),
                        icon: const Icon(CupertinoIcons.qrcode_viewfinder),
                        label: Text(
                          _showSimulatedNurseScan
                              ? s.hideClinicScanPreview
                              : s.simulateClinicScan,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VabcAnimatedSize(
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : VabcMotion.standard,
                transitionBuilder: (child, animation) {
                  if (reduce) return child;
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: VabcMotion.easeOut,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.96, end: 1.0)
                          .animate(curved),
                      child: child,
                    ),
                  );
                },
                child: _showSimulatedNurseScan
                    ? Padding(
                        key: const ValueKey<String>('nurse-scan-card'),
                        padding: const EdgeInsets.only(top: 14),
                        child: VabcCard(
                          borderColor: p.navyText,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              AccentInfoStrip(
                                accentColor: p.navyText,
                                backgroundColor: p.navySoft,
                                child: Text(
                                  s.nurseScanResultTitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.navyText,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...summary.entries.toList().asMap().entries.map((
                                item,
                              ) {
                                final entry = item.value;
                                final isLast = item.key == summary.length - 1;
                                final isAllergyRow =
                                    entry.key == 'Known Allergies' &&
                                    hasAllergy;

                                return Column(
                                  children: <Widget>[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          SizedBox(
                                            width: 128,
                                            child: Text(
                                              entry.key,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              entry.value,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    fontSize: 13.5,
                                                    fontFeatures:
                                                        VabcTheme.tabular,
                                                    fontWeight: isAllergyRow
                                                        ? FontWeight.w700
                                                        : FontWeight.w600,
                                                    color: isAllergyRow
                                                        ? p.cat3Fg
                                                        : p.heading,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!isLast) const Divider(),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey<String>('nurse-scan-hidden'),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
