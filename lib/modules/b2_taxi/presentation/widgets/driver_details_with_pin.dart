// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/widgets/driver_details_with_pin.dart
// Remplacé par le nouveau RideTrackingScreen._TrackingPanel
// Conservé pour compatibilité — redirige vers le panneau principal.
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/ride_booked_provider.dart';
import 'package:provider/provider.dart';

class DriverDetailsWithPin extends StatelessWidget {
  const DriverDetailsWithPin({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rp     = Provider.of<RideBookedProvider>(context);
    final driver = rp.matchedDriver;

    if (driver == null) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            blurRadius: 20,
            color: Colors.black.withOpacity(0.12),
            offset: const Offset(0, -4),
          ),
        ],
      ),
      margin: const EdgeInsets.all(8),
      width: double.infinity,
      child: Stack(
        children: [
          // ── Close ────────────────────────────────────────────
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: InkResponse(
                onTap: () => Navigator.of(context).pop(),
                child: const Icon(Icons.close, color: Colors.black54),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              children: [
                // ── Avatar initiale ───────────────────────────
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF1E3A5F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Center(
                    child: Text(
                      driver.firstName.isNotEmpty
                          ? driver.firstName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // ── Infos chauffeur ───────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driver.fullName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        driver.vehicleModel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Plaque
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          driver.plate,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Bouton appel ─────────────────────────────
                GestureDetector(
                  onTap: () {}, // TODO: url_launcher tel:
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary.withOpacity(0.12),
                    ),
                    child: const Icon(
                      Icons.call_rounded,
                      color: AppColors.secondary,
                      size: 22,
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
