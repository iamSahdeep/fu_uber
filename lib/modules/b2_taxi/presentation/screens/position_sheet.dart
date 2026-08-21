import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/taxi_service.dart';
import 'map_picker_screen.dart';

class PositionSheet extends StatelessWidget {
  final double lat;
  final double lng;
  final String address;
  final String? district;

  const PositionSheet({
    super.key,
    required this.lat,
    required this.lng,
    required this.address,
    this.district,
  });

  static Future<void> show(
    BuildContext context, {
    required double lat,
    required double lng,
    required String address,
    String? district,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PositionSheet(
        lat:      lat,
        lng:      lng,
        address:  address,
        district: district,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.of(context).size.height * 0.72,
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Handle ──────────────────────────────────────────
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 12, bottom: 16),
            width: 44, height: 5,
            decoration: BoxDecoration(
              color: AppColors.gray200,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        // ── Title ───────────────────────────────────────────
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text('VOTRE POSITION',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: AppColors.primary,
                letterSpacing: 0.5,
              )),
        ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.05),
        const SizedBox(height: 16),

        // ── Mini map ─────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: GestureDetector(
              onTap: () => _openMapPicker(context),
              child: SizedBox(
                height: 180,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(lat, lng),
                    initialZoom: 15,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.saamaya.fu_uber',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(lat, lng),
                          width: 44, height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              shape: BoxShape.rectangle,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.secondary
                                      .withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.person_pin_circle_rounded,
                                color: Colors.white, size: 26),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ).animate().fadeIn(delay: 100.ms),
        const SizedBox(height: 16),

        // ── Address ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(address,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    color: AppColors.gray900,
                  )),
              if (district != null) ...[
                const SizedBox(height: 2),
                Text(district!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.gray400,
                    )),
              ],
            ],
          ),
        ).animate().fadeIn(delay: 150.ms),
        const SizedBox(height: 4),
        Divider(color: AppColors.gray100, height: 24),

        // ── Actions ──────────────────────────────────────────
        ..._actions(context)
            .asMap()
            .entries
            .map((e) => e.value
                .animate(delay: (80 * e.key + 200).ms)
                .fadeIn(duration: 250.ms)
                .slideX(begin: 0.04, end: 0)),
        SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
      ],
    ),
  );

  List<Widget> _actions(BuildContext context) => [
    _ActionTile(
      icon:  Icons.bookmark_add_outlined,
      label: 'Enregistrer pour une utilisation future',
      onTap: () async {
        HapticFeedback.lightImpact();
        Navigator.pop(context);
        try {
          await TaxiService.instance.saveAddress(
            label: address.split(',').first,
            name:  address,
            lat:   lat,
            lng:   lng,
          );
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Position enregistrée')),
            );
          }
        } catch (_) {}
      },
    ),
    _ActionTile(
      icon:  Icons.share_outlined,
      label: 'Partager la position',
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.pop(context);
        Share.share(
          '$address\nhttps://maps.google.com/?q=$lat,$lng',
          subject: 'Ma position Ocity',
        );
      },
    ),
    _ActionTile(
      icon:  Icons.edit_outlined,
      label: 'Modifier votre position',
      onTap: () => _openMapPicker(context),
      showChevron: true,
    ),
  ];

  void _openMapPicker(BuildContext context) {
    Navigator.pop(context);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => MapPickerScreen(initialLat: lat, initialLng: lng),
    ));
  }
}

class _ActionTile extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final VoidCallback onTap;
  final bool         showChevron;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.gray600),
          const SizedBox(width: 16),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.gray900,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.gray400, size: 20),
        ],
      ),
    ),
  );
}
