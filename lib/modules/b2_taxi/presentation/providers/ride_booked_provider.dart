// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/providers/ride_booked_provider.dart
//
// Gère l'état complet d'une course en cours via WebSocket temps réel.
// Connecté à : wss://saamayaocity.com/ws/taxi?token=<JWT>
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../Core/constants/app_constants.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/utils.dart';
import '../../data/models/ride_model.dart';
import '../../data/repositories/map_repository.dart';
import '../../data/repositories/taxi_service.dart';

class RideBookedProvider extends ChangeNotifier {
  static const TAG = "RideBookedProvider";

  // ── Map ──────────────────────────────────────────────────────────
  GoogleMapController? _mapController;
  final MapRepository mapRepository = MapRepository();

  LatLng? originLatLng;
  LatLng? destinationLatLng;
  double currentZoom = 15.0;

  final Set<Marker> _markers = {};
  final Set<Polyline> _polyLines = {};

  Set<Marker> get markers => _markers;
  Set<Polyline> get polyLines => _polyLines;

  // ── Pulsing and Auto-recentering States ───────────────────────────
  final Set<Circle> _circles = {};
  Set<Circle> get circles => _circles;

  Timer? _pulseTimer;
  double _pulseRadius = 0.0;

  bool isMapInteractedByUser = false;
  Timer? _recenterTimer;

  // ── Sound Notification States ─────────────────────────────────────
  bool _hasPlayedArrivalSound = false;
  bool _hasPlayedDropoffSound = false;

  // ── Ride state ──────────────────────────────────────────────────
  String? rideId;
  MatchedDriver? matchedDriver;
  DriverStatus driverStatus = DriverStatus.OnWay;
  LatLng? driverLatLng;
  int driverEta = 0; // minutes
  double driverBearing = 0;

  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _destinationIcon;
  BitmapDescriptor? _carIcon;

  DriverMarkerController? _driverMarkerController;
  bool hasConnectionError = false;

  final List<ChatMessage> chatMessages = [];
  bool isChatHistoryLoading = false;

  String get rideStatusAsText {
    switch (driverStatus) {
      case DriverStatus.OnWay:
        return 'Chauffeur en route…';
      case DriverStatus.Reached:
        return 'Chauffeur arrivé !';
      case DriverStatus.InRide:
        return 'Course en cours';
      case DriverStatus.Completed:
        return 'Course terminée';
    }
  }

  // ── WebSocket ────────────────────────────────────────────────────
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  bool _wsListening = false;
  Timer? _driverLocationFallbackTimer;
  DateTime? _lastDriverLocationAt;

  // ════════════════════════════════════════════════════════════════
  //  PUBLIC API — appelé depuis le module parent
  // ════════════════════════════════════════════════════════════════

  /// Précharge et met en cache les icônes en mémoire pour éviter le jank (lags d'accès disque)
  Future<void> preloadIcons() async {
    try {
      _pickupIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/pickupIcon.png', 70),
      );
      _destinationIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/destinationIcon.png', 70),
      );
      _carIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/carIcon.png', 60),
      );
    } catch (e) {
      debugPrint("Error preloading icons in RideBookedProvider: $e");
    }
  }

  /// Initialise une course bookée (rideId + matched driver fournis par MapProvider)
  void initRide({
    required String rideId,
    required MatchedDriver driver,
    required LatLng origin,
    required LatLng destination,
    required LatLng driverPosition,
  }) {
    this.rideId = rideId;
    matchedDriver = driver;
    originLatLng = origin;
    destinationLatLng = destination;
    driverLatLng = driverPosition;
    driverStatus = DriverStatus.OnWay;
    hasConnectionError = false;
    isMapInteractedByUser = false;
    _hasPlayedArrivalSound = false;
    _hasPlayedDropoffSound = false;
    chatMessages.clear();
    isChatHistoryLoading = false;
    _polyLines.clear();
    _markers.clear();
    _circles.clear();

    _driverMarkerController?.dispose();
    _driverMarkerController = DriverMarkerController(
      initialPos: driverPosition,
      markerId: AppConstants.driverMarkerId,
      onMarkerUpdate: (marker) {
        _markers.removeWhere(
            (m) => m.markerId.value == AppConstants.driverMarkerId);
        _markers.add(marker);
        notifyListeners();
      },
    );

    _startPulseAnimation();
    _recenterTimer?.cancel();
    _startDriverLocationFallback();
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════
  //  MAP CALLBACKS
  // ════════════════════════════════════════════════════════════════

  void onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    rootBundle.loadString('assets/mapStyle.txt').then((style) {
      _mapController?.setMapStyle(style);
    });
    _buildRoutes();
    _addAllMarkers();
    _subscribeToWs();
    notifyListeners();
  }

  void onCameraMove(CameraPosition pos) {
    currentZoom = pos.zoom;
  }

  // ════════════════════════════════════════════════════════════════
  //  ROUTES & MARKERS
  // ════════════════════════════════════════════════════════════════

  void _buildRoutes() {
    _createOriginDestinationRoute();
    _createDriverToOriginRoute();
  }

  Future<void> _createOriginDestinationRoute() async {
    final o = originLatLng;
    final d = destinationLatLng;
    if (o == null || d == null) return;
    final encoded = await mapRepository.getRouteCoordinates(o, d);
    _addPolyline(
      encoded,
      AppConstants.currentRoutePolylineId,
      AppColors.primary,
      3,
    );
  }

  Future<void> _createDriverToOriginRoute() async {
    final o = originLatLng;
    final drv = driverLatLng;
    if (o == null || drv == null) return;
    final encoded = await mapRepository.getRouteCoordinates(drv, o);
    _addPolyline(
      encoded,
      AppConstants.driverOriginPolyId,
      const Color(0xFF4CAF50),
      5,
    );
  }

  void _addPolyline(String encoded, String id, Color color, int width) {
    _polyLines.removeWhere((p) => p.polylineId.value == id);
    _polyLines.add(Polyline(
      polylineId: PolylineId(id),
      width: width,
      geodesic: true,
      points: Utils.convertToLatLng(Utils.decodePoly(encoded)),
      color: color,
    ));
    notifyListeners();
  }

  Future<void> _addAllMarkers() async {
    final o = originLatLng;
    final d = destinationLatLng;
    final drv = driverLatLng;
    if (o == null || d == null) return;

    await preloadIcons();

    if (_pickupIcon != null) {
      _markers.add(Marker(
        markerId: MarkerId(AppConstants.pickupMarkerId),
        position: o,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: _pickupIcon!,
      ));
    }

    if (_destinationIcon != null) {
      _markers.add(Marker(
        markerId: MarkerId(AppConstants.destinationMarkerId),
        position: d,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: _destinationIcon!,
      ));
    }

    if (drv != null && _carIcon != null) {
      _markers.add(Marker(
        markerId: MarkerId(AppConstants.driverMarkerId),
        position: drv,
        flat: true,
        rotation: driverBearing,
        anchor: const Offset(0.5, 0.5),
        icon: _carIcon!,
      ));
    }
    notifyListeners();
  }

  Future<void> _updateDriverMarker(LatLng pos, double bearing) async {
    await preloadIcons();
    if (_carIcon == null) return;

    _markers.removeWhere(
      (m) => m.markerId.value == AppConstants.driverMarkerId,
    );
    _markers.add(Marker(
      markerId: MarkerId(AppConstants.driverMarkerId),
      position: pos,
      flat: true,
      rotation: bearing,
      anchor: const Offset(0.5, 0.5),
      icon: _carIcon!,
    ));
    notifyListeners();
  }

  // ════════════════════════════════════════════════════════════════
  //  WEBSOCKET — écoute passive (le WS est déjà connecté par MapProvider)
  // ════════════════════════════════════════════════════════════════

  void _subscribeToWs() {
    if (_wsListening) return;
    _wsListening = true;

    _wsSub = TaxiService.instance.wsStream.listen((msg) {
      if (hasConnectionError) {
        hasConnectionError = false;
        notifyListeners();
      }
      final type = TaxiService.parseWsType(msg['type']?.toString());
      _handleWsMessage(type, msg);
    }, onError: (err) {
      hasConnectionError = true;
      _wsListening = false;
      notifyListeners();
      Timer(const Duration(seconds: 3), () => _subscribeToWs());
    }, onDone: () {
      _wsListening = false;
    });
  }

  void _handleWsMessage(WsMessageType type, Map<String, dynamic> msg) {
    switch (type) {
      case WsMessageType.conn_ok:
        hasConnectionError = false;
        notifyListeners();
        break;
      case WsMessageType.driver_location:
        _onDriverLocation(DriverLocationUpdate.fromJson(msg));
        break;
      case WsMessageType.ride_started:
        driverStatus = DriverStatus.InRide;
        notifyListeners();
        break;
      case WsMessageType.ride_completed:
        driverStatus = DriverStatus.Completed;
        _playDropoffSound();
        notifyListeners();
        break;
      case WsMessageType.ride_cancelled:
      case WsMessageType.ride_cancelled_by_passenger:
        // Course annulée
        driverStatus = DriverStatus.Completed; // pour stopper le suivi
        _driverMarkerController?.dispose();
        _driverMarkerController = null;
        _markers.clear();
        _polyLines.clear();
        hasConnectionError = false;
        notifyListeners();
        break;
      case WsMessageType.message_sent:
      case WsMessageType.new_message:
        final msgData = msg['message'];
        if (msgData != null) {
          chatMessages
              .add(ChatMessage.fromJson(msgData as Map<String, dynamic>));
          notifyListeners();
        }
        break;
      default:
        break;
    }
  }

  /// Récupère l'historique du chat via REST et marque comme lus (C2)
  Future<void> loadChatHistory() async {
    final rid = rideId;
    if (rid == null) return;

    isChatHistoryLoading = true;
    notifyListeners();

    try {
      final history = await TaxiService.instance.fetchChatHistory(rid);
      chatMessages.clear();
      chatMessages.addAll(history);
      await TaxiService.instance.markChatAsRead(rid);
      isChatHistoryLoading = false;
      notifyListeners();
    } catch (e) {
      isChatHistoryLoading = false;
      notifyListeners();
    }
  }

  /// Envoie un message via WebSocket
  void sendMessage(String content) {
    final rid = rideId;
    if (rid == null || content.trim().isEmpty) return;

    // Envoi via WebSocket
    TaxiService.instance.wsSendMessage(rideId: rid, content: content);
  }

  Future<void> _loadCarIcon() async {
    await preloadIcons();
  }

  void _startPulseAnimation() {
    _pulseTimer?.cancel();
    _pulseRadius = 0.0;
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 60), (timer) {
      final o = originLatLng;
      final d = destinationLatLng;
      if (o == null) return;

      _pulseRadius += 3.5;
      if (_pulseRadius > 120.0) {
        _pulseRadius = 0.0;
      }

      _circles.clear();

      final isRiding = driverStatus == DriverStatus.InRide;
      final targetLatLng = isRiding ? d : o;
      final activeColor = isRiding ? AppColors.primary : AppColors.secondary;

      if (targetLatLng != null) {
        _circles.add(Circle(
          circleId: const CircleId("active_pulse_ripple"),
          center: targetLatLng,
          radius: _pulseRadius,
          fillColor:
              activeColor.withOpacity(0.12 * (1.0 - _pulseRadius / 120.0)),
          strokeColor:
              activeColor.withOpacity(0.45 * (1.0 - _pulseRadius / 120.0)),
          strokeWidth: 2,
        ));

        _circles.add(Circle(
          circleId: const CircleId("active_pulse_core"),
          center: targetLatLng,
          radius: 10.0,
          fillColor: activeColor.withOpacity(0.65),
          strokeColor: Colors.white,
          strokeWidth: 2,
        ));
      }
      notifyListeners();
    });
  }

  void onUserMapInteraction() {
    isMapInteractedByUser = true;
    _recenterTimer?.cancel();
    _recenterTimer = Timer(const Duration(seconds: 6), () {
      isMapInteractedByUser = false;
      _animateCameraToBounds();
      notifyListeners();
    });
    notifyListeners();
  }

  void forceRecenter() {
    isMapInteractedByUser = false;
    _recenterTimer?.cancel();
    _animateCameraToBounds();
    notifyListeners();
  }

  void _animateCameraToBounds() {
    final mapCtrl = _mapController;
    if (mapCtrl == null || isMapInteractedByUser) return;

    final o = originLatLng;
    final d = destinationLatLng;
    final drv = driverLatLng;
    if (o == null || drv == null) return;

    final target = (driverStatus == DriverStatus.InRide && d != null) ? d : o;

    final lats = [target.latitude, drv.latitude];
    final lngs = [target.longitude, drv.longitude];

    final southwest = LatLng(lats.reduce(min), lngs.reduce(min));
    final northeast = LatLng(lats.reduce(max), lngs.reduce(max));

    mapCtrl.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: southwest, northeast: northeast),
        110,
      ),
    );
  }

  void _playArrivalSound() async {
    if (_hasPlayedArrivalSound) return;
    _hasPlayedArrivalSound = true;
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.vibrate();
      Timer(const Duration(milliseconds: 300), () {
        SystemSound.play(SystemSoundType.alert);
      });
    } catch (_) {}
  }

  void _playDropoffSound() async {
    if (_hasPlayedDropoffSound) return;
    _hasPlayedDropoffSound = true;
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.heavyImpact();
      Timer(const Duration(milliseconds: 200), () {
        SystemSound.play(SystemSoundType.alert);
      });
      Timer(const Duration(milliseconds: 400), () {
        SystemSound.play(SystemSoundType.alert);
      });
    } catch (_) {}
  }

  void _onDriverLocation(DriverLocationUpdate update) async {
    _lastDriverLocationAt = DateTime.now();
    hasConnectionError = false;
    driverLatLng = LatLng(update.lat, update.lng);
    driverEta = update.eta;
    driverBearing = update.bearing;

    if (driverStatus == DriverStatus.OnWay && update.eta <= 1) {
      driverStatus = DriverStatus.Reached;
      _playArrivalSound();
    }

    _animateCameraToBounds();

    await preloadIcons();

    if (_carIcon != null) {
      if (_driverMarkerController == null) {
        _driverMarkerController = DriverMarkerController(
          initialPos: driverLatLng!,
          markerId: AppConstants.driverMarkerId,
          onMarkerUpdate: (marker) {
            _markers.removeWhere(
                (m) => m.markerId.value == AppConstants.driverMarkerId);
            _markers.add(marker);
            notifyListeners();
          },
        );
      }
      _driverMarkerController!.moveTo(driverLatLng!, driverBearing, _carIcon!);
    } else {
      _updateDriverMarker(driverLatLng!, driverBearing);
    }
    notifyListeners();
  }

  void _startDriverLocationFallback() {
    _driverLocationFallbackTimer?.cancel();
    _lastDriverLocationAt = DateTime.now();
    _driverLocationFallbackTimer =
        Timer.periodic(const Duration(seconds: 10), (_) async {
      final currentRideId = rideId;
      final lastUpdate = _lastDriverLocationAt;
      if (currentRideId == null ||
          driverStatus == DriverStatus.Completed ||
          (lastUpdate != null &&
              DateTime.now().difference(lastUpdate) <
                  const Duration(seconds: 10))) {
        return;
      }
      try {
        final data =
            await TaxiService.instance.getDriverLocation(currentRideId);
        _onDriverLocation(DriverLocationUpdate.fromJson({
          'rideId': data['rideId'] ?? currentRideId,
          'lat': data['lat'],
          'lng': data['lng'],
          'eta': data['etaMin'] ?? data['eta'] ?? 0,
          'speed': data['speed'] ?? 0,
          'bearing': data['bearing'] ?? 0,
        }));
      } catch (_) {
        hasConnectionError = true;
        notifyListeners();
      }
    });
  }

  // ════════════════════════════════════════════════════════════════
  //  CAMERA
  // ════════════════════════════════════════════════════════════════

  void focusOnRoute() {
    final o = originLatLng;
    final d = destinationLatLng;
    final drv = driverLatLng;
    if (o == null || d == null) return;

    final lats = [o.latitude, d.latitude, if (drv != null) drv.latitude];
    final lngs = [o.longitude, d.longitude, if (drv != null) drv.longitude];

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(lats.reduce(min), lngs.reduce(min)),
          northeast: LatLng(lats.reduce(max), lngs.reduce(max)),
        ),
        80,
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════
  //  DISPOSE
  // ════════════════════════════════════════════════════════════════

  @override
  void dispose() {
    _wsSub?.cancel();
    _pulseTimer?.cancel();
    _recenterTimer?.cancel();
    _driverLocationFallbackTimer?.cancel();
    _driverMarkerController?.dispose();
    super.dispose();
  }
}

// ════════════════════════════════════════════════════════════════════
//  DriverMarkerController — Interpolateur d'animation 2 secondes
// ════════════════════════════════════════════════════════════════════

class DriverMarkerController {
  LatLng _currentPos;
  double _currentBearing;
  Timer? _animTimer;

  final void Function(Marker) onMarkerUpdate;
  final String markerId;

  DriverMarkerController({
    required LatLng initialPos,
    required this.markerId,
    required this.onMarkerUpdate,
  })  : _currentPos = initialPos,
        _currentBearing = 0;

  // Appelé à chaque DRIVER_LOCATION reçu du WebSocket (toutes les 2 secondes)
  void moveTo(LatLng newPos, double newBearing, BitmapDescriptor icon) {
    _animTimer?.cancel();

    final startPos = _currentPos;
    final startBear = _currentBearing;
    const steps =
        66; // 66 pas de 30ms = ~2000ms (2 secondes) pour une fluidité maximale (33 fps)
    int step = 0;

    _animTimer = Timer.periodic(const Duration(milliseconds: 30), (t) {
      step++;
      final progress = step / steps;

      // Interpolation linéaire de la position
      final lat =
          startPos.latitude + (newPos.latitude - startPos.latitude) * progress;
      final lng = startPos.longitude +
          (newPos.longitude - startPos.longitude) * progress;

      // Interpolation du bearing (angle le plus court)
      final bear = _lerpAngle(startBear, newBearing, progress);

      _currentPos = LatLng(lat, lng);
      _currentBearing = bear;

      onMarkerUpdate(Marker(
        markerId: MarkerId(markerId),
        position: _currentPos,
        rotation: _currentBearing,
        icon: icon,
        flat: true,
        anchor: const Offset(0.5, 0.5),
      ));

      if (step >= steps) t.cancel();
    });
  }

  // Interpolation d'angle — prend le chemin le plus court
  double _lerpAngle(double from, double to, double t) {
    double diff = (to - from + 540) % 360 - 180;
    return (from + diff * t) % 360;
  }

  void dispose() => _animTimer?.cancel();
}
