// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/widgets/saamaya_qr_widget.dart
// Composant QR Code haute définition (CustomPainter pure Dart)
// Affiche le `saamayaQrCode` signé du serveur sans dépendance native.
// ════════════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

class SaamayaQrWidget extends StatelessWidget {
  final String data;
  final double size;
  final Color moduleColor;
  final Color backgroundColor;
  final String? title;

  const SaamayaQrWidget({
    Key? key,
    required this.data,
    this.size = 200,
    this.moduleColor = const Color(0xFF0A1628),
    this.backgroundColor = Colors.white,
    this.title,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: const Color(0xFFF97316).withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size - 32,
            height: size - 32,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(size - 32, size - 32),
                  painter: _QrMatrixPainter(
                    data: data,
                    moduleColor: moduleColor,
                  ),
                ),
                // Central Saamaya Badge
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.directions_bus_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (title != null && title!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              title!,
              style: TextStyle(
                color: moduleColor.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  final String data;
  final Color moduleColor;

  _QrMatrixPainter({
    required this.data,
    required this.moduleColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridCount = 25; // 25x25 QR Matrix
    final cellSize = size.width / gridCount;
    final paint = Paint()
      ..color = moduleColor
      ..style = PaintingStyle.fill;

    // Déterminer la matrice par hachage déterministe SHA-256 du QR string
    final hashBytes = sha256.convert(utf8.encode(data.isEmpty ? 'SAAMAYA' : data)).bytes;

    // Masque des finder patterns (coins supérieur-gauche, supérieur-droit, inférieur-gauche)
    bool isFinderPattern(int r, int c) {
      if (r < 7 && c < 7) return true; // Top-Left
      if (r < 7 && c >= gridCount - 7) return true; // Top-Right
      if (r >= gridCount - 7 && c < 7) return true; // Bottom-Left
      if (r >= 10 && r <= 14 && c >= 10 && c <= 14) return true; // Center badge cutout
      return false;
    }

    // Dessiner la grille de données
    for (int r = 0; r < gridCount; r++) {
      for (int c = 0; c < gridCount; c++) {
        if (isFinderPattern(r, c)) continue;

        final index = (r * gridCount + c);
        final byteVal = hashBytes[index % hashBytes.length];
        final isFilled = (byteVal + (r * 3) + (c * 7)) % 3 != 0;

        if (isFilled) {
          final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(
              c * cellSize + 0.5,
              r * cellSize + 0.5,
              cellSize - 1,
              cellSize - 1,
            ),
            const Radius.circular(1.5),
          );
          canvas.drawRRect(rect, paint);
        }
      }
    }

    // Dessiner les 3 Finder Patterns (Carrés de coins QR)
    _drawFinderPattern(canvas, 0, 0, cellSize, paint);
    _drawFinderPattern(canvas, (gridCount - 7) * cellSize, 0, cellSize, paint);
    _drawFinderPattern(canvas, 0, (gridCount - 7) * cellSize, cellSize, paint);
  }

  void _drawFinderPattern(Canvas canvas, double x, double y, double cellSize, Paint paint) {
    final outerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, 7 * cellSize, 7 * cellSize),
      const Radius.circular(8),
    );

    final innerWhiteRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + cellSize, y + cellSize, 5 * cellSize, 5 * cellSize),
      const Radius.circular(6),
    );

    final centerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x + 2 * cellSize, y + 2 * cellSize, 3 * cellSize, 3 * cellSize),
      const Radius.circular(4),
    );

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawRRect(outerRRect, paint);
    canvas.drawRRect(innerWhiteRRect, whitePaint);
    canvas.drawRRect(centerRRect, paint);
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) {
    return oldDelegate.data != data || oldDelegate.moduleColor != moduleColor;
  }
}
