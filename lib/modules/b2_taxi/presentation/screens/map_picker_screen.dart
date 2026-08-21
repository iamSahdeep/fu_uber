import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/taxi_service.dart';

class MapPickerResult {
  final double lat;
  final double lng;
  final String address;

  const MapPickerResult({
    required this.lat,
    required this.lng,
    required this.address,
  });
}

class MapPickerScreen extends StatefulWidget {
  final double initialLat;
  final double initialLng;

  const MapPickerScreen({
    super.key,
    this.initialLat = 3.848,
    this.initialLng = 11.502,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen>
    with SingleTickerProviderStateMixin {
  late final MapController _mapCtrl;
  late final AnimationController _pinBounce;

  LatLng _center = const LatLng(3.848, 11.502);
  String _address = 'Chargement...';
  bool   _loading = false;
  bool   _isDragging = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _mapCtrl   = MapController();
    _center    = LatLng(widget.initialLat, widget.initialLng);
    _pinBounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      lowerBound: 0.0,
      upperBound: 1.0,
      value: 1.0,
    );
    _reverseGeocode(_center);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pinBounce.dispose();
    super.dispose();
  }

  Future<void> _reverseGeocode(LatLng point) async {
    setState(() { _loading = true; _address = 'Chargement...'; });
    try {
      final result = await TaxiService.instance.reverseGeocode(
        lat: point.latitude, lng: point.longitude);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _address = result.displayAddress;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _address = '${point.latitude.toStringAsFixed(4)}, '
            '${point.longitude.toStringAsFixed(4)}';
      });
    }
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveStart) {
      setState(() => _isDragging = true);
      _pinBounce.animateTo(0.4, curve: Curves.easeOut);
      _debounce?.cancel();
    } else if (event is MapEventMoveEnd || event is MapEventFlingAnimationEnd) {
      final newCenter = _mapCtrl.camera.center;
      setState(() {
        _isDragging = false;
        _center     = newCenter;
      });
      _pinBounce.animateTo(1.0, curve: Curves.elasticOut);
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 600),
        () => _reverseGeocode(newCenter),
      );
    }
  }

  Future<void> _goToMyLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return;
    }
    final pos = await Geolocator.getCurrentPosition();
    if (!mounted) return;
    _mapCtrl.move(LatLng(pos.latitude, pos.longitude), 16);
  }

  void _confirm() {
    if (_loading) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(
      MapPickerResult(lat: _center.latitude, lng: _center.longitude,
          address: _address),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        // ── Map ───────────────────────────────────────────
        FlutterMap(
          mapController: _mapCtrl,
          options: MapOptions(
            initialCenter: _center,
            initialZoom:   16,
            onMapEvent:    _onMapEvent,
          ),
          children: [
            TileLayer(
              urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.saamaya.fu_uber',
            ),
          ],
        ),

        // ── Fixed centre pin ──────────────────────────────
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pinBounce,
                builder: (_, child) => Transform.translate(
                  offset: Offset(0, -(_pinBounce.value * 8 + 4)),
                  child: child,
                ),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.location_on,
                      color: Colors.white, size: 26),
                ),
              ),
              // Pin shadow
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: _isDragging ? 10 : 6,
                height: _isDragging ? 4 : 3,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        ),

        // ── Back button ───────────────────────────────────
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _MapButton(
                  icon: Icons.arrow_back_ios_new,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),

        // ── GPS recenter ──────────────────────────────────
        Positioned(
          right: 16,
          bottom: 180,
          child: _MapButton(
            icon: Icons.my_location_rounded,
            onTap: _goToMyLocation,
          ),
        ),

        // ── Bottom confirm bar ────────────────────────────
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(
                20, 16, 20, MediaQuery.of(context).padding.bottom + 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x18000000),
                  blurRadius: 20,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        color: AppColors.secondary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _loading
                          ? const _ShimmerText()
                          : Text(
                              _address,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppColors.gray900,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: AnimatedOpacity(
                    opacity: _loading ? 0.5 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: ElevatedButton(
                      onPressed: _loading ? null : _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text('Confirmer ce point',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          )),
                    ),
                  ),
                ),
              ],
            ),
          ).animate().slideY(begin: 0.3, end: 0, duration: 350.ms,
              curve: Curves.easeOutCubic),
        ),
      ],
    ),
  );
}

class _MapButton extends StatelessWidget {
  final IconData     icon;
  final VoidCallback onTap;
  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44, height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Icon(icon, color: AppColors.primary, size: 20),
    ),
  );
}

class _ShimmerText extends StatefulWidget {
  const _ShimmerText();
  @override
  State<_ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<_ShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Opacity(
      opacity: 0.4 + 0.4 * _ctrl.value,
      child: Container(
        height: 16, width: 200,
        decoration: BoxDecoration(
          color: AppColors.gray200,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
  );
}
