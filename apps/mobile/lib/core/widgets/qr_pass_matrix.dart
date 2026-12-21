import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_colors.dart';

/// Real scannable QR pass matrix with a pure #FFFFFF 16px quiet zone.
class QrPassMatrix extends StatelessWidget {
  const QrPassMatrix({
    required this.payload,
    this.size = 200,
    super.key,
  });

  final String payload;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    // Always preserve pure #FFFFFF quiet zone even in Dark Mode so clinic barcode scanners can read it.
    return Container(
      width: size + 32,
      height: size + 32,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VabcColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: QrImageView(
        data: payload,
        version: QrVersions.auto,
        size: size,
        padding: EdgeInsets.zero,
        backgroundColor: VabcColors.surface,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: VabcColors.navyDark,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: VabcColors.navyDark,
        ),
      ),
    );
  }
}
