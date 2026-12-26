import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/qr_pass_matrix.dart';
import '../../core/widgets/vabc_card.dart';

/// Shows the patient's scannable Medical Intake QR Code.
Future<void> showMedicalQrSheet(BuildContext context, VabcAppState state) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => _MedicalQrSheet(state: state),
  );
}

class _MedicalQrSheet extends StatelessWidget {
  const _MedicalQrSheet({required this.state});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final activeMedical = state.activeMedicalInfo;
    final hasAllergy = activeMedical.allergiesDisplay != 'None known';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    state.activeProfileName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    state.activeProfileUid,
                    style: VabcTheme.monoIdStyleOf(context),
                  ),
                  const SizedBox(height: 14),
                  QrPassMatrix(
                    payload: state.scannableMedicalQrPayload,
                    size: 184,
                  ),
                  if (hasAllergy) ...<Widget>[
                    const SizedBox(height: 14),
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
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
