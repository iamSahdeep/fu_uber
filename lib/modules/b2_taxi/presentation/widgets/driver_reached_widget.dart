// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/widgets/driver_reached_widget.dart
// Affiché quand le chauffeur est arrivé (DriverStatus.Reached)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../providers/ride_booked_provider.dart';
import 'package:provider/provider.dart';

class DriverReachedWidget extends StatelessWidget {
  const DriverReachedWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rp     = Provider.of<RideBookedProvider>(context);
    final driver = rp.matchedDriver;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF22C55E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.all(Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            blurRadius: 20,
            color: Colors.green.withOpacity(0.25),
            offset: const Offset(0, -4),
          ),
        ],
      ),
      margin: const EdgeInsets.all(8),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // ── Icône arrivée ──────────────────────────────────────
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),

          const SizedBox(width: 16),

          // ── Texte ──────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Votre chauffeur est arrivé !',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  driver != null ? driver.fullName : '—',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // ── Plaque ─────────────────────────────────────────────
          if (driver != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                driver.plate,
                style: const TextStyle(
                  color: Color(0xFF16A34A),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 1.2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
