import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Crisp high-contrast QR-style pass matrix with 16px white quiet zone.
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
    // shortcut: deterministic visual QR matrix; swap for qr_flutter when signed backend QR tokens are wired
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
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrMatrixPainter(payload: payload),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter({required this.payload});

  final String payload;
  static const int _gridSize = 21;

  bool _inFinder(int row, int col) {
    final topLeft = row < 7 && col < 7;
    final topRight = row < 7 && col >= _gridSize - 7;
    final bottomLeft = row >= _gridSize - 7 && col < 7;
    return topLeft || topRight || bottomLeft;
  }

  void _drawFinder(Canvas canvas, int startRow, int startCol, double cell, Paint dark, Paint light) {
    canvas.drawRect(
      Rect.fromLTWH(startCol * cell, startRow * cell, 7 * cell, 7 * cell),
      dark,
    );
    canvas.drawRect(
      Rect.fromLTWH((startCol + 1) * cell, (startRow + 1) * cell, 5 * cell, 5 * cell),
      light,
    );
    canvas.drawRect(
      Rect.fromLTWH((startCol + 2) * cell, (startRow + 2) * cell, 3 * cell, 3 * cell),
      dark,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _gridSize;
    final dark = Paint()..color = VabcColors.navyDark;
    final light = Paint()..color = VabcColors.surface;

    canvas.drawRect(Offset.zero & size, light);

    _drawFinder(canvas, 0, 0, cell, dark, light);
    _drawFinder(canvas, 0, _gridSize - 7, cell, dark, light);
    _drawFinder(canvas, _gridSize - 7, 0, cell, dark, light);

    var seed = 2166136261;
    for (final unit in payload.codeUnits) {
      seed ^= unit;
      seed = (seed * 16777619) & 0x7fffffff;
    }

    for (var row = 0; row < _gridSize; row++) {
      for (var col = 0; col < _gridSize; col++) {
        if (_inFinder(row, col)) continue;
        // Skip 1-cell separator bands around finders for visual clarity
        final nearFinder = (row == 7 && col < 8) ||
            (col == 7 && row < 8) ||
            (row == 7 && col >= _gridSize - 8) ||
            (col == _gridSize - 8 && row < 8) ||
            (row == _gridSize - 8 && col < 8) ||
            (col == 7 && row >= _gridSize - 8);
        if (nearFinder) continue;

        final timing = (row == 6 || col == 6) && ((row + col) % 2 == 0);
        final hashBit = ((seed ^ (row * 31 + col * 17)) & 3) == 0 ||
            ((row * 7 + col * 13 + seed) % 5 == 0);
        if (timing || hashBit) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell + 0.3, cell + 0.3),
            dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrMatrixPainter oldDelegate) =>
      oldDelegate.payload != payload;
}
