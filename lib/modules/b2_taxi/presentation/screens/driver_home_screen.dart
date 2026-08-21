import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/taxi_service.dart';
import '../../data/models/ride_model.dart';
import 'package:uuid/uuid.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen>
    with TickerProviderStateMixin {
  bool _isOnline = false;
  bool _toggling = false;
  int _ridesCount = 0;
  int _earningsXaf = 0;
  double _avgRating = 0.0;

  // Incoming ride state
  IncomingRideRequest? _incomingRide;
  int _rideCountdown = 30;
  Timer? _rideTimer;
  late final AnimationController _rideSheetCtrl;
  late final AnimationController _pulseCtrl;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  String? _activeRideId;
  String _activeRideStatus = '';
  bool _rideActionLoading = false;

  @override
  void initState() {
    super.initState();

    _rideSheetCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _listenWs();
    _loadStats();
  }

  @override
  void dispose() {
    _rideTimer?.cancel();
    _wsSub?.cancel();
    _rideSheetCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _listenWs() {
    _wsSub = TaxiService.instance.wsStream.listen((msg) {
      if (!mounted) return;
      final type = TaxiService.parseWsType(msg['type'] as String?);
      if (type == WsMessageType.new_ride_request) {
        _showIncomingRide(IncomingRideRequest.fromJson(msg));
      } else if (type == WsMessageType.ride_already_taken ||
          type == WsMessageType.ride_taken) {
        _dismissIncomingRide();
      } else if (type == WsMessageType.ride_started_ok ||
          type == WsMessageType.ride_started) {
        setState(() {
          _activeRideStatus = 'in_progress';
          _rideActionLoading = false;
        });
      } else if (type == WsMessageType.ride_completed_ok ||
          type == WsMessageType.ride_completed) {
        setState(() {
          _activeRideId = null;
          _activeRideStatus = '';
          _rideActionLoading = false;
        });
        _loadStats();
      } else if (type == WsMessageType.ride_cancelled_by_passenger ||
          type == WsMessageType.ride_cancelled) {
        setState(() {
          _activeRideId = null;
          _activeRideStatus = '';
          _rideActionLoading = false;
        });
      } else if (type == WsMessageType.active_ride_state) {
        final ride = msg['ride'];
        if (ride is Map) {
          setState(() {
            _activeRideId = ride['id']?.toString();
            _activeRideStatus =
                ride['status']?.toString().toLowerCase() ?? 'accepted';
          });
        }
      }
    });
  }

  Future<void> _loadStats() async {
    try {
      final stats = await TaxiService.instance.getDriverStatsToday();
      if (!mounted) return;
      setState(() {
        _ridesCount = stats.ridesCount;
        _earningsXaf = stats.earningsXaf;
        _avgRating = stats.averageRating;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Impossible de charger les statistiques chauffeur.'),
        ));
      }
    }
  }

  Future<void> _toggleOnline() async {
    HapticFeedback.mediumImpact();
    setState(() => _toggling = true);
    try {
      await TaxiService.instance.setOnlineStatus(!_isOnline);
      setState(() => _isOnline = !_isOnline);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Impossible de modifier votre disponibilité.'),
        ));
      }
    }
    setState(() => _toggling = false);
  }

  void _showIncomingRide(IncomingRideRequest ride) {
    HapticFeedback.vibrate();
    int initialCountdown = 30;
    if (ride.expiresAt != null) {
      try {
        final exp = DateTime.parse(ride.expiresAt!);
        final diff = exp.difference(DateTime.now()).inSeconds;
        if (diff > 0) initialCountdown = diff;
      } catch (_) {}
    }
    setState(() {
      _incomingRide = ride;
      _rideCountdown = initialCountdown;
    });
    _rideSheetCtrl.forward(from: 0);
    _rideTimer?.cancel();
    _rideTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _rideCountdown--;
        if (_rideCountdown <= 0) {
          t.cancel();
          _rejectRide();
        }
      });
    });
  }

  void _dismissIncomingRide() {
    _rideTimer?.cancel();
    _rideSheetCtrl.reverse();
    Future.delayed(const Duration(milliseconds: 500),
        () => setState(() => _incomingRide = null));
  }

  void _acceptRide() {
    final ride = _incomingRide;
    if (ride == null) return;
    HapticFeedback.heavyImpact();
    TaxiService.instance.wsDriverResponse(rideId: ride.id, accepted: true);
    setState(() {
      _activeRideId = ride.id;
      _activeRideStatus = 'accepted';
    });
    _dismissIncomingRide();
  }

  void _rejectRide() {
    final ride = _incomingRide;
    if (ride == null) return;
    TaxiService.instance.wsDriverResponse(rideId: ride.id, accepted: false);
    _dismissIncomingRide();
  }

  Future<void> _startRide() async {
    final rideId = _activeRideId;
    if (rideId == null) return;
    setState(() => _rideActionLoading = true);
    TaxiService.instance.wsStartRide(rideId);
    try {
      await Future<void>.delayed(const Duration(seconds: 5));
      if (!mounted || _activeRideStatus == 'in_progress') return;
      await TaxiService.instance.startRide(
        rideId: rideId,
        idempotencyKey: const Uuid().v4(),
      );
      if (mounted) {
        setState(() {
          _activeRideStatus = 'in_progress';
          _rideActionLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _rideActionLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Impossible de démarrer la course. Réessayez.'),
        ));
      }
    }
  }

  Future<void> _completeRide() async {
    final rideId = _activeRideId;
    if (rideId == null) return;

    // Validation précision GPS < 20m (Checklist Chauffeur §10)
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (pos.accuracy > 20) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            'Précision GPS insuffisante (${pos.accuracy.toStringAsFixed(1)}m). '
            'Requis : < 20m. Veuillez vous déplacer ou patienter.',
          ),
          backgroundColor: AppColors.error,
        ));
        return;
      }
    } catch (_) {
      // Poursuivre si la position géolocator globale est temporairement inaccessible
    }

    setState(() => _rideActionLoading = true);
    TaxiService.instance.wsCompleteRide(rideId);
    try {
      await Future<void>.delayed(const Duration(seconds: 5));
      if (!mounted || _activeRideId == null) return;
      await TaxiService.instance.completeRide(
        rideId: rideId,
        idempotencyKey: const Uuid().v4(),
      );
      if (mounted) {
        setState(() {
          _activeRideId = null;
          _activeRideStatus = '';
          _rideActionLoading = false;
        });
        await _loadStats();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _rideActionLoading = false);
        final errMsg = e is TaxiApiException ? e.message : 'Impossible de terminer la course. Réessayez.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(errMsg),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(
          children: [
            // ── Map background ──────────────────────────────
            FlutterMap(
              options: const MapOptions(
                initialCenter: LatLng(3.848, 11.502),
                initialZoom: 13,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.saamaya.fu_uber',
                ),
              ],
            ),

            // ── Online overlay tint ─────────────────────────
            if (_isOnline)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: 0.08,
                    duration: const Duration(milliseconds: 400),
                    child: Container(color: AppColors.success),
                  ),
                ),
              ),

            // ── Back + title ────────────────────────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    _GlassButton(
                      icon: Icons.arrow_back_ios_new,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            AnimatedBuilder(
                              animation: _pulseCtrl,
                              builder: (_, __) => Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isOnline
                                      ? Color.lerp(
                                          AppColors.success,
                                          const Color(0xFF86EFA3),
                                          _pulseCtrl.value)!
                                      : AppColors.gray400,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isOnline ? 'En service' : 'Hors service',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: _isOnline
                                    ? AppColors.success
                                    : AppColors.gray600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_activeRideId != null)
              Positioned(
                top: 88,
                left: 16,
                right: 16,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.local_taxi_rounded,
                            color: AppColors.secondary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _activeRideStatus == 'in_progress'
                                ? 'Course en cours'
                                : 'Passager pris en charge ?',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _rideActionLoading
                              ? null
                              : (_activeRideStatus == 'in_progress'
                                  ? _completeRide
                                  : _startRide),
                          child: _rideActionLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_activeRideStatus == 'in_progress'
                                  ? 'Terminer'
                                  : 'Démarrer'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // ── Stats + Toggle ───────────────────────────────
            Positioned(
              bottom: _incomingRide != null ? 280 : 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    16, 20, 16, MediaQuery.of(context).padding.bottom + 20),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Stats row
                    Row(
                      children: [
                        _StatCard(
                          label: 'Courses',
                          value: '$_ridesCount',
                          icon: Icons.directions_car_rounded,
                        ),
                        const SizedBox(width: 10),
                        _StatCard(
                          label: 'Gains XAF',
                          value: _earningsXaf > 0
                              ? '${(_earningsXaf / 1000).toStringAsFixed(1)}k'
                              : '0',
                          icon: Icons.account_balance_wallet_rounded,
                          accent: true,
                        ),
                        const SizedBox(width: 10),
                        _StatCard(
                          label: 'Note',
                          value: _avgRating > 0
                              ? _avgRating.toStringAsFixed(1)
                              : '—',
                          icon: Icons.star_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Toggle button
                    GestureDetector(
                      onTap: _toggling ? null : _toggleOnline,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 350),
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: _isOnline
                              ? AppColors.successGradient
                              : AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: (_isOnline
                                      ? AppColors.success
                                      : AppColors.secondary)
                                  .withValues(alpha: 0.4),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _toggling
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2.5))
                              : Text(
                                  _isOnline
                                      ? 'SE METTRE HORS LIGNE'
                                      : 'PASSER EN LIGNE',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Incoming ride sheet ──────────────────────────
            if (_incomingRide != null)
              _IncomingRideSheet(
                ride: _incomingRide!,
                countdown: _rideCountdown,
                controller: _rideSheetCtrl,
                onAccept: _acceptRide,
                onReject: _rejectRide,
              ),
          ],
        ),
      );
}

// ── Incoming ride bottom sheet ────────────────────────────────────
class _IncomingRideSheet extends StatelessWidget {
  final IncomingRideRequest ride;
  final int countdown;
  final AnimationController controller;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _IncomingRideSheet({
    required this.ride,
    required this.countdown,
    required this.controller,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) => Positioned(
        bottom: 0,
        left: 0,
        right: 0,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
              CurvedAnimation(parent: controller, curve: Curves.easeOutCubic)),
          child: Container(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 20,
                    offset: Offset(0, -4)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.directions_car_rounded,
                          color: AppColors.secondary, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nouvelle course !',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppColors.gray900,
                              )),
                          Text(
                            '${ride.distanceKm} km · ${ride.fare} F',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.gray400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Circular countdown
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: countdown / 30,
                            backgroundColor: AppColors.gray100,
                            valueColor: AlwaysStoppedAnimation(
                              countdown > 10
                                  ? AppColors.secondary
                                  : AppColors.error,
                            ),
                            strokeWidth: 3,
                          ),
                          Text('$countdown',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: countdown > 10
                                    ? AppColors.gray900
                                    : AppColors.error,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onReject,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppColors.gray200),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text('Refuser',
                            style: TextStyle(
                              color: AppColors.gray600,
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: onAccept,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text('Accepter',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            )),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

// ── Small widgets ─────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool accent;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: accent ? AppColors.secondary : Colors.white54,
                  size: 18),
              const SizedBox(height: 6),
              Text(value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: accent ? AppColors.secondary : Colors.white,
                  )),
              const SizedBox(height: 2),
              Text(label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white54,
                    fontWeight: FontWeight.w500,
                  )),
            ],
          ),
        ),
      );
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _GlassButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
      );
}
