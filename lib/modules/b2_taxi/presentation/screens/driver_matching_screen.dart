import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/animations/app_animations.dart';
import '../../data/repositories/taxi_service.dart';
import '../../data/models/ride_model.dart';
import '../providers/ride_booked_provider.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'ride_tracking_screen.dart';

class DriverMatchingScreen extends StatefulWidget {
  final double originLat;
  final double originLng;
  final String originAddress;
  final double destLat;
  final double destLng;
  final String destAddress;
  final String serviceClass;
  final int fareXaf;
  final String driverNote;
  final String? forSomeonePhone;

  const DriverMatchingScreen({
    super.key,
    required this.originLat,
    required this.originLng,
    required this.originAddress,
    required this.destLat,
    required this.destLng,
    required this.destAddress,
    required this.serviceClass,
    required this.fareXaf,
    this.driverNote = '',
    this.forSomeonePhone,
  });

  @override
  State<DriverMatchingScreen> createState() => _DriverMatchingScreenState();
}

class _DriverMatchingScreenState extends State<DriverMatchingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  late final AnimationController _carCtrl;
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  int _countdown = 30;
  bool _cancelled = false;
  bool _found = false;
  String _status = 'Recherche du meilleur chauffeur...';
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _carCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _startSearch();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _carCtrl.dispose();
    _wsSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _startSearch() async {
    final svc = TaxiService.instance;
    try {
      await svc.connectWebSocket();
    } catch (_) {
      if (mounted) _onNoDrivers();
      return;
    }

    // Send ride request over WebSocket
    svc.wsRequestRide(
      originLat: widget.originLat,
      originLng: widget.originLng,
      originAddress: widget.originAddress,
      destLat: widget.destLat,
      destLng: widget.destLng,
      destAddress: widget.destAddress,
    );

    // Listen for WS events
    _wsSub = svc.wsStream.listen((msg) {
      if (!mounted) return;
      final type = TaxiService.parseWsType(msg['type'] as String?);
      switch (type) {
        case WsMessageType.proposing_ride:
          final expiresStr = msg['expiresAt']?.toString();
          if (expiresStr != null) {
            try {
              final exp = DateTime.parse(expiresStr);
              final diff = exp.difference(DateTime.now()).inSeconds;
              if (diff > 0) {
                setState(() {
                  _countdown = diff;
                  _status = 'Mise en relation en cours...';
                });
              }
            } catch (_) {}
          } else {
            setState(() => _status = 'Mise en relation en cours...');
          }
        case WsMessageType.ride_matched:
          _onDriverFound(msg);
        case WsMessageType.no_drivers_available:
          _onNoDrivers();
        default:
          break;
      }
    });

    // Countdown timer
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _countdown--;
        if (_countdown <= 0) {
          t.cancel();
          _onTimeout();
        }
      });
    });
  }

  void _onDriverFound(Map<String, dynamic> msg) {
    if (_found || _cancelled) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _found = true;
      _status = 'Chauffeur trouvé !';
    });
    _timer?.cancel();
    _wsSub?.cancel();

    final driverData = msg['driver'];
    if (driverData is! Map) {
      setState(() => _status = 'Données chauffeur incomplètes.');
      return;
    }
    final driver =
        MatchedDriver.fromJson(Map<String, dynamic>.from(driverData));
    final lat = (msg['driverLat'] as num?)?.toDouble() ?? widget.originLat;
    final lng = (msg['driverLng'] as num?)?.toDouble() ?? widget.originLng;
    Provider.of<RideBookedProvider>(context, listen: false).initRide(
      rideId: msg['rideId']?.toString() ?? '',
      driver: driver,
      origin: LatLng(widget.originLat, widget.originLng),
      destination: LatLng(widget.destLat, widget.destLng),
      driverPosition: LatLng(lat, lng),
    );

    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        AppAnimations.fade(const RideTrackingScreen()),
      );
    });
  }

  void _onNoDrivers() {
    if (_cancelled) return;
    _timer?.cancel();
    setState(() {
      _status = 'Aucun chauffeur disponible.';
    });
    _showRetryDialog();
  }

  void _onTimeout() {
    if (_cancelled || _found) return;
    TaxiService.instance.wsCancelRide('', reason: 'Timeout');
    setState(() {
      _status = 'Délai dépassé — aucun chauffeur trouvé.';
    });
    _showRetryDialog();
  }

  void _showRetryDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded,
                size: 48, color: AppColors.gray400),
            const SizedBox(height: 12),
            const Text('Aucun chauffeur disponible',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.gray900,
                )),
            const SizedBox(height: 6),
            const Text(
              'Réessayez dans quelques instants ou modifiez votre recherche.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.gray400, fontSize: 14),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.gray200),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Annuler',
                        style: TextStyle(color: AppColors.gray600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      setState(() {
                        _countdown = 30;
                        _status = 'Recherche du meilleur chauffeur...';
                      });
                      _startSearch();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('Réessayer',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _cancel() {
    setState(() => _cancelled = true);
    _timer?.cancel();
    _wsSub?.cancel();
    TaxiService.instance.wsCancelRide('', reason: "Je n'ai plus besoin");
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Background gradient ──────────────────────────────
          Container(
            decoration:
                const BoxDecoration(gradient: AppColors.primaryGradient),
          ),

          // ── Searching waves ──────────────────────────────────
          Center(
            child: _SearchingWaves(controller: _waveCtrl, found: _found),
          ),

          // ── Floating car ─────────────────────────────────────
          Center(
            child: AnimatedBuilder(
              animation: _carCtrl,
              builder: (_, __) => Transform.translate(
                offset: Offset(0, math.sin(_carCtrl.value * math.pi) * 6 - 3),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _found ? AppColors.success : AppColors.secondary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:
                            (_found ? AppColors.success : AppColors.secondary)
                                .withValues(alpha: 0.5),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    _found ? Icons.check_rounded : Icons.directions_car_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom sheet ─────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  24, 24, 24, MediaQuery.of(context).padding.bottom + 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.gray200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Status text
                  Text(
                    _status,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.gray900,
                    ),
                    textAlign: TextAlign.center,
                  ).animate(key: ValueKey(_status)).fadeIn(duration: 300.ms),
                  const SizedBox(height: 16),

                  // Progress bar
                  if (!_found)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        backgroundColor: AppColors.gray100,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.secondary),
                        minHeight: 4,
                      ),
                    ),
                  if (!_found) const SizedBox(height: 16),

                  // Countdown
                  if (!_found)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 16, color: AppColors.gray400),
                        const SizedBox(width: 6),
                        Text(
                          'Timeout dans ${_countdown}s',
                          style: TextStyle(
                            color: _countdown <= 10
                                ? AppColors.error
                                : AppColors.gray400,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),

                  // Trip summary chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.gray50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.radio_button_checked,
                            color: AppColors.success, size: 14),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.originAddress.split(',').first,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.gray600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.arrow_forward_rounded,
                              size: 12, color: AppColors.gray400),
                        ),
                        const Icon(Icons.location_on,
                            color: AppColors.secondary, size: 14),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.destAddress.split(',').first,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.gray600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Cancel button
                  TextButton(
                    onPressed: _cancel,
                    child: const Text(
                      'Annuler la recherche',
                      style: TextStyle(
                        color: AppColors.gray400,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Concentric searching waves ────────────────────────────────────
class _SearchingWaves extends StatelessWidget {
  final AnimationController controller;
  final bool found;

  const _SearchingWaves({required this.controller, required this.found});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, __) => SizedBox(
          width: 280,
          height: 280,
          child: Stack(
            alignment: Alignment.center,
            children: List.generate(3, (i) {
              final delay = i / 3;
              final t = ((controller.value + delay) % 1.0);
              final scale = 0.3 + t * 0.7;
              final opacity = (1.0 - t) * 0.4;
              return Opacity(
                opacity: opacity.clamp(0, 1),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: found ? AppColors.success : AppColors.secondary,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      );
}
