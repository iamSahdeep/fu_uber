// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/providers/map_provider.dart
//
// Carte principale B2-Taxi + booking via WebSocket REQUEST_RIDE
// Serveur live : https://saamayaocity.com
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_webservice/places.dart';
import 'package:location/location.dart' as location;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/utils.dart';
import '../../data/models/ride_model.dart';
import '../../data/models/estimation_model.dart';
import '../../data/repositories/map_repository.dart';
import '../../data/repositories/taxi_service.dart';
import '../../../../main.dart';
import '../screens/ride_tracking_screen.dart';

// ─── États UI booking ─────────────────────────────────────────────
enum BookingState {
  idle, // Écran initial
  pickupSet, // Pickup renseigné
  routeReady, // Route affichée
  requesting, // WS connexion en cours
  searching, // PROPOSING_RIDE reçu
  matched, // RIDE_MATCHED reçu
  noDrivers, // NO_DRIVERS_AVAILABLE
  cancelled, // Course annulée
}

class MapProvider extends ChangeNotifier {
  final mapScreenScaffoldKey = GlobalKey<ScaffoldState>();
  static const TAG = "MapProvider";

  // ── Map ──────────────────────────────────────────────────────────
  LatLng? _currentPosition, _destinationPosition, _pickupPosition;
  double currentZoom = 15.0;

  final Set<Marker> _markers = {};
  final Set<Polyline> _polyLines = {};
  List<Prediction>? pickupPredictions = [];
  List<Prediction>? destinationPredictions = [];

  GoogleMapController? _mapController;
  final MapRepository _mapRepository = MapRepository();
  final TextEditingController pickupFormFieldController =
      TextEditingController();
  final TextEditingController destinationFormFieldController =
      TextEditingController();
  final location.Location _location = location.Location();

  // ── Getters ───────────────────────────────────────────────────────
  LatLng? get currentPosition => _currentPosition;
  LatLng? get destinationPosition => _destinationPosition;
  LatLng? get pickupPosition => _pickupPosition;
  MapRepository get mapRepo => _mapRepository;
  GoogleMapController? get mapController => _mapController;
  Set<Marker> get markers => _markers;
  Set<Polyline> get polyLines => _polyLines;
  double get randomZoom => 13.0 + Random().nextInt(4);

  // ── Booking state ─────────────────────────────────────────────────
  BookingState bookingState = BookingState.idle;
  int matchedFare = 0;
  String matchedDistKm = '';
  String? currentRideId;
  MatchedDriver? matchedDriver;
  LatLng? matchedDriverLatLng;
  String? assignedAt;
  String? freeCancellationUntil;
  String? proposingExpiresAt;
  String bookingError = '';
  RideEstimation? currentEstimation;
  bool get isLoading =>
      bookingState == BookingState.requesting ||
      bookingState == BookingState.searching;

  // ── Searching state tracking ─────────────────────────────────────
  int driversNotified = 0;
  int searchSecondsElapsed = 0;
  int nearbyDriversCount = 0;
  Timer? _searchTimer;

  // ── WebSocket & Polling ──────────────────────────────────────────
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  bool _wsStarted = false;
  Timer? _nearbyTimer;

  // ── Icons & Animation cache ──────────────────────────────────────
  BitmapDescriptor? _currentUserIcon;
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _destinationIcon;
  BitmapDescriptor? _carIcon;
  BitmapDescriptor? _motoIcon;
  BitmapDescriptor? _vanIcon;

  SmoothMarkerAnimator? _currentUserMarkerAnimator;

  // ── Driver viewpoint state ───────────────────────────────────────
  bool get isUserDriver => TaxiService.instance.isDriver;
  bool isDriverOnline = false;
  bool isDriverToggleLoading = false;

  // ── Error / Permission States ────────────────────────────────────
  bool isGpsEnabled = true;
  bool hasGpsPermission = true;

  // ─────────────────────────────────────────────────────────────────
  //  CONSTRUCTEUR
  // ─────────────────────────────────────────────────────────────────
  MapProvider() {
    preloadAllIcons().then((_) {
      _getUserLocation();
      _startNearbyRefresh();
    });

    _location.onLocationChanged.listen((event) async {
      final lat = event.latitude;
      final lng = event.longitude;
      if (lat == null || lng == null) return;
      final newPos = LatLng(lat, lng);
      _currentPosition = newPos;

      isGpsEnabled = true;
      hasGpsPermission = true;

      await preloadAllIcons();

      if (isUserDriver) {
        // Point de vue Chauffeur : on utilise l'icône de sa voiture
        final carIcon = _carIcon ?? BitmapDescriptor.defaultMarker;
        if (_currentUserMarkerAnimator == null) {
          _currentUserMarkerAnimator = SmoothMarkerAnimator(
            initialPos: newPos,
            markerId: AppConstants.currentLocationMarkerId,
            onMarkerUpdate: (marker) {
              _markers.removeWhere((m) =>
                  m.markerId.value == AppConstants.currentLocationMarkerId);
              _markers.add(marker);
              notifyListeners();
            },
          );
        }
        _currentUserMarkerAnimator!.moveTo(
          newPos,
          event.heading ?? 0.0,
          carIcon,
        );

        // Si le chauffeur est en ligne, recentrer la caméra avec fluidité
        if (isDriverOnline) {
          _mapController?.animateCamera(
            CameraUpdate.newLatLng(newPos),
          );
        }
      } else {
        // Point de vue Passager : on utilise l'icône passager standard
        if (_currentUserIcon != null) {
          if (_currentUserMarkerAnimator == null) {
            _currentUserMarkerAnimator = SmoothMarkerAnimator(
              initialPos: newPos,
              markerId: AppConstants.currentLocationMarkerId,
              onMarkerUpdate: (marker) {
                _markers.removeWhere((m) =>
                    m.markerId.value == AppConstants.currentLocationMarkerId);
                _markers.add(marker);
                notifyListeners();
              },
            );
          }
          _currentUserMarkerAnimator!.moveTo(
            newPos,
            (event.heading ?? 0) - 78,
            _currentUserIcon!,
          );
        } else {
          _markers.removeWhere(
              (m) => m.markerId.value == AppConstants.currentLocationMarkerId);
          _markers.add(Marker(
            markerId: MarkerId(AppConstants.currentLocationMarkerId),
            position: newPos,
            rotation: (event.heading ?? 0) - 78,
            flat: true,
            anchor: const Offset(0.5, 0.5),
          ));
          notifyListeners();
        }
      }
    }, onError: (e) {
      isGpsEnabled = false;
      notifyListeners();
    });
  }

  // ─────────────────────────────────────────────────────────────────
  //  ICONS PRELOADING & CACHING
  // ─────────────────────────────────────────────────────────────────

  Future<void> preloadAllIcons() async {
    try {
      _currentUserIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/currentUserIcon.png', 280),
      );
      _pickupIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/pickupIcon.png', 80),
      );
      _destinationIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/destinationIcon.png', 80),
      );
      _carIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/carIcon.png', 60),
      );
      _motoIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/currentUserIcon.png', 50),
      );
      _vanIcon ??= BitmapDescriptor.bytes(
        await Utils.getBytesFromAsset('images/suvCarIcon.png', 60),
      );
    } catch (e) {
      debugPrint("Error preloading icons in MapProvider: $e");
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  MAP CALLBACKS
  // ─────────────────────────────────────────────────────────────────

  void onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    rootBundle.loadString('assets/mapStyle.txt').then((style) {
      _mapController?.setMapStyle(style);
    });
    notifyListeners();
  }

  void onCameraMove(CameraPosition pos) {
    currentZoom = pos.zoom;
  }

  // ─────────────────────────────────────────────────────────────────
  //  LOCATION
  // ─────────────────────────────────────────────────────────────────

  void _getUserLocation() async {
    try {
      final permission = await _location.hasPermission();
      hasGpsPermission = (permission == location.PermissionStatus.granted ||
          permission == location.PermissionStatus.grantedLimited);

      final serviceEnabled = await _location.serviceEnabled();
      isGpsEnabled = serviceEnabled;
      notifyListeners();

      if (!hasGpsPermission) {
        final request = await _location.requestPermission();
        hasGpsPermission = (request == location.PermissionStatus.granted ||
            request == location.PermissionStatus.grantedLimited);
        notifyListeners();
      }

      if (hasGpsPermission && !isGpsEnabled) {
        final request = await _location.requestService();
        isGpsEnabled = request;
        notifyListeners();
      }

      if (!hasGpsPermission || !isGpsEnabled) return;

      final data = await _location.getLocation();
      final lat = data.latitude;
      final lng = data.longitude;
      if (lat == null || lng == null) return;
      _currentPosition = LatLng(lat, lng);
      _pickupPosition = _currentPosition;
      pickupFormFieldController.text =
          await _mapRepository.getPlaceNameFromLatLng(LatLng(lat, lng));
      updatePickupMarker();
      notifyListeners();
    } catch (e) {
      bookingError =
          "Impossible de récupérer votre position GPS. Veuillez vérifier vos réglages.";
      notifyListeners();
    }
  }

  void onMyLocationFabClicked() {
    final pos = _currentPosition;
    if (pos != null) {
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(pos, 15));
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  DRIVER ONLINE TOGGLE
  // ─────────────────────────────────────────────────────────────────

  Future<void> toggleDriverOnline(bool online) async {
    isDriverToggleLoading = true;
    bookingError = '';
    notifyListeners();

    try {
      await TaxiService.instance.setOnlineStatus(online);
      isDriverOnline = online;
      isDriverToggleLoading = false;
      notifyListeners();
    } catch (e) {
      isDriverToggleLoading = false;
      bookingError = "Erreur réseau. Impossible de modifier votre statut.";
      notifyListeners();
      rethrow;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  AUTOCOMPLETE
  // ─────────────────────────────────────────────────────────────────

  Future<void> onPickupTextFieldChanged(String s) async {
    if (s.isEmpty) {
      pickupPredictions = null;
      notifyListeners();
      return;
    }
    try {
      final r = await _mapRepository.getAutoCompleteResponse(s);
      pickupPredictions = r.predictions;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> onDestinationTextFieldChanged(String s) async {
    if (s.isEmpty) {
      destinationPredictions = null;
      notifyListeners();
      return;
    }
    try {
      final r = await _mapRepository.getAutoCompleteResponse(s);
      destinationPredictions = r.predictions;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> onPickupPredictionItemClick(Prediction p) async {
    pickupPredictions = null;
    final desc = p.description ?? '';
    pickupFormFieldController.text = desc;
    _pickupPosition = await _mapRepository.getLatLngFromAddress(desc);
    onPickupPositionChanged();
  }

  Future<void> onDestinationPredictionItemClick(Prediction p) async {
    destinationPredictions = null;
    final desc = p.description ?? '';
    destinationFormFieldController.text = desc;
    _destinationPosition = await _mapRepository.getLatLngFromAddress(desc);
    onDestinationPositionChanged();
  }

  // ─────────────────────────────────────────────────────────────────
  //  MARKERS & POLYLINES
  // ─────────────────────────────────────────────────────────────────

  Future<void> updatePickupMarker() async {
    final pick = _pickupPosition;
    if (pick == null) return;
    await preloadAllIcons();
    _markers
        .removeWhere((m) => m.markerId.value == AppConstants.pickupMarkerId);
    _markers.add(Marker(
      markerId: MarkerId(AppConstants.pickupMarkerId),
      position: pick,
      draggable: true,
      onDragEnd: onPickupMarkerDragged,
      anchor: const Offset(0.5, 0.5),
      icon: _pickupIcon ?? BitmapDescriptor.defaultMarker,
    ));
    notifyListeners();
  }

  Future<void> updateDestinationMarker() async {
    final dest = _destinationPosition;
    if (dest == null) return;
    await preloadAllIcons();
    _markers.removeWhere(
        (m) => m.markerId.value == AppConstants.destinationMarkerId);
    _markers.add(Marker(
      markerId: MarkerId(AppConstants.destinationMarkerId),
      position: dest,
      draggable: true,
      onDragEnd: onDestinationMarkerDragged,
      anchor: const Offset(0.5, 0.5),
      icon: _destinationIcon ?? BitmapDescriptor.defaultMarker,
    ));
    notifyListeners();
  }

  void createCurrentRoute(String encodedPoly) {
    _polyLines.removeWhere(
        (p) => p.polylineId.value == AppConstants.currentRoutePolylineId);
    _polyLines.add(Polyline(
      polylineId: PolylineId(AppConstants.currentRoutePolylineId),
      width: 4,
      geodesic: true,
      points: Utils.convertToLatLng(Utils.decodePoly(encodedPoly)),
      color: AppColors.secondary,
    ));
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  ROUTE
  // ─────────────────────────────────────────────────────────────────

  Future<void> sendRouteRequest() async {
    final pick = _pickupPosition;
    final dest = _destinationPosition;
    if (pick == null || dest == null) return;

    bookingError = '';
    notifyListeners();

    try {
      final encoded = await _mapRepository.getRouteCoordinates(pick, dest);
      createCurrentRoute(encoded);

      // POST estimation tarifaire live
      currentEstimation = await TaxiService.instance.estimateFare(
        originLat: pick.latitude,
        originLng: pick.longitude,
        destLat: dest.latitude,
        destLng: dest.longitude,
      );

      bookingState = BookingState.routeReady;
      notifyListeners();
    } catch (e) {
      bookingError = "Impossible d'obtenir l'estimation tarifaire.";
      notifyListeners();
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  SEARCH TIMER
  // ─────────────────────────────────────────────────────────────────

  void _startSearchTimer() {
    _searchTimer?.cancel();
    searchSecondsElapsed = 0;
    _searchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (searchSecondsElapsed < 60) {
        searchSecondsElapsed++;
        notifyListeners();
      } else {
        _stopSearchTimer();
      }
    });
  }

  void _stopSearchTimer() {
    _searchTimer?.cancel();
    _searchTimer = null;
  }

  // ─────────────────────────────────────────────────────────────────
  //  BOOKING FLOW — WebSocket REQUEST_RIDE (serveur live)
  // ─────────────────────────────────────────────────────────────────

  /// Connecte le WS passager et envoie REQUEST_RIDE.
  /// Flux : connecting → requesting → searching (PROPOSING_RIDE)
  ///                              → matched (RIDE_MATCHED)
  ///                              → noDrivers (NO_DRIVERS_AVAILABLE)
  Future<void> requestRide() async {
    final pick = _pickupPosition;
    final dest = _destinationPosition;
    if (pick == null || dest == null) return;

    bookingState = BookingState.requesting;
    bookingError = '';
    notifyListeners();

    // 1. Connecter le WebSocket passager
    _connectAndListenWs();

    // Attendre la confirmation CONN_OK avant d'envoyer la demande.
    try {
      await TaxiService.instance.connectWebSocket();
    } catch (_) {
      bookingState = BookingState.routeReady;
      bookingError = 'Connexion temps réel indisponible. Réessayez.';
      notifyListeners();
      return;
    }

    TaxiService.instance.wsRequestRide(
      originLat: pick.latitude,
      originLng: pick.longitude,
      originAddress: pickupFormFieldController.text,
      destLat: dest.latitude,
      destLng: dest.longitude,
      destAddress: destinationFormFieldController.text,
    );

    // 4. L'état passe à 'searching' via _handleWsMessage(PROPOSING_RIDE)
  }

  /// Annuler la course en cours (REST)
  Future<void> cancelRide() async {
    _stopSearchTimer();
    final rid = currentRideId;
    if (rid != null) {
      try {
        await TaxiService.instance.cancelRideRest(
          rideId: rid,
          reason: "Annulation par le passager.",
        );
      } catch (_) {
        // Fallback WS si échec REST
        try {
          TaxiService.instance
              .wsCancelRide(rid, reason: "Annulation par le passager.");
        } catch (_) {}
      }
    }
    _wsSub?.cancel();
    TaxiService.instance.dispose();
    bookingState = BookingState.cancelled;
    currentEstimation = null;
    notifyListeners();
  }

  /// Remettre à zéro
  void resetBooking() {
    _stopSearchTimer();
    bookingState = BookingState.idle;
    matchedFare = 0;
    matchedDistKm = '';
    currentRideId = null;
    matchedDriver = null;
    matchedDriverLatLng = null;
    bookingError = '';
    currentEstimation = null;
    driversNotified = 0;
    searchSecondsElapsed = 0;
    _polyLines.clear();
    _wsStarted = false;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  WEBSOCKET
  // ─────────────────────────────────────────────────────────────────

  void _connectAndListenWs() {
    if (_wsStarted) return;
    _wsStarted = true;
    bookingError = '';

    TaxiService.instance.connectWebSocket();

    _wsSub = TaxiService.instance.wsStream.listen((msg) {
      if (bookingError.contains('reconnexion') ||
          bookingError.contains('temps réel')) {
        bookingError = '';
        notifyListeners();
      }
      final type = TaxiService.parseWsType(msg['type']?.toString());
      _handleWsMessage(type, msg);
    }, onError: (err) {
      bookingError = 'Erreur temps réel: reconnexion en cours...';
      _wsStarted = false;
      notifyListeners();
      Timer(const Duration(seconds: 3), () => _connectAndListenWs());
    }, onDone: () {
      _wsStarted = false;
    });
  }

  void _handleWsMessage(WsMessageType type, Map<String, dynamic> msg) {
    if (bookingError.contains('reconnexion') ||
        bookingError.contains('temps réel')) {
      bookingError = '';
      notifyListeners();
    }

    switch (type) {
      case WsMessageType.conn_ok:
        bookingError = '';
        notifyListeners();
        break;

      case WsMessageType.proposing_ride:
        currentRideId = msg['rideId']?.toString() ?? currentRideId;
        driversNotified = (msg['driversNotified'] as num? ?? 0).toInt();
        proposingExpiresAt = msg['expiresAt']?.toString();
        bookingState = BookingState.searching;
        _startSearchTimer();
        notifyListeners();
        break;

      case WsMessageType.ride_matched:
        currentRideId = msg['rideId']?.toString() ?? currentRideId;
        assignedAt = msg['assignedAt']?.toString();
        freeCancellationUntil = msg['freeCancellationUntil']?.toString();
        final d = msg['driver'];
        if (d != null) {
          matchedDriver = MatchedDriver.fromJson(d as Map<String, dynamic>);
        }
        matchedFare = (msg['fare'] as num? ?? 0).toInt();
        matchedDistKm = msg['distanceKm']?.toString() ?? '';
        final lat = (msg['driverLat'] as num?)?.toDouble();
        final lng = (msg['driverLng'] as num?)?.toDouble();
        matchedDriverLatLng =
            (lat != null && lng != null) ? LatLng(lat, lng) : _currentPosition;
        bookingState = BookingState.matched;
        notifyListeners();
        break;

      case WsMessageType.active_ride_state:
        final ride = msg['ride'];
        if (ride != null && ride is Map) {
          currentRideId = ride['id']?.toString() ?? currentRideId;
          assignedAt = ride['assignedAt']?.toString();
          freeCancellationUntil = ride['freeCancellationUntil']?.toString();
          final d = ride['driver'];
          if (d != null) {
            matchedDriver = MatchedDriver.fromJson(d as Map<String, dynamic>);
          }
          matchedFare = (ride['estimatedFare'] as num? ?? ride['fare'] as num? ?? 0).toInt();
          matchedDistKm = ride['distanceKm']?.toString() ?? '';
          final lat = (ride['driverLat'] as num?)?.toDouble();
          final lng = (ride['driverLng'] as num?)?.toDouble();
          matchedDriverLatLng = (lat != null && lng != null)
              ? LatLng(lat, lng)
              : _currentPosition;

          bookingState = BookingState.matched;
          notifyListeners();

          final context = navigatorKey.currentState?.overlay?.context;
          if (context != null) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RideTrackingScreen()),
            );
          }
        } else {
          // ride: null -> aucune course active (B3)
          if (bookingState == BookingState.matched || bookingState == BookingState.searching) {
            bookingState = BookingState.idle;
            currentRideId = null;
            matchedDriver = null;
            notifyListeners();
          }
        }
        break;

      case WsMessageType.no_drivers_available:
        bookingState = BookingState.noDrivers;
        notifyListeners();
        break;

      case WsMessageType.error:
        bookingError = msg['message']?.toString() ??
            msg['error']?.toString() ??
            'Erreur serveur';
        bookingState = BookingState.routeReady;
        notifyListeners();
        break;

      default:
        break;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  POSITION CHANGES
  // ─────────────────────────────────────────────────────────────────

  void onPickupPositionChanged() {
    updatePickupMarker();
    final pick = _pickupPosition;
    if (pick != null) {
      _mapController
          ?.animateCamera(CameraUpdate.newLatLngZoom(pick, randomZoom));
    }
    if (_destinationPosition != null) sendRouteRequest();
    notifyListeners();
  }

  void onDestinationPositionChanged() {
    updateDestinationMarker();
    final dest = _destinationPosition;
    if (dest != null) {
      _mapController
          ?.animateCamera(CameraUpdate.newLatLngZoom(dest, randomZoom));
    }
    if (_pickupPosition != null) sendRouteRequest();
    notifyListeners();
  }

  void onPickupMarkerDragged(LatLng value) async {
    _pickupPosition = value;
    pickupFormFieldController.text =
        await _mapRepository.getPlaceNameFromLatLng(value);
    onPickupPositionChanged();
  }

  void onDestinationMarkerDragged(LatLng latLng) async {
    _destinationPosition = latLng;
    destinationFormFieldController.text =
        await _mapRepository.getPlaceNameFromLatLng(latLng);
    onDestinationPositionChanged();
  }

  // ─────────────────────────────────────────────────────────────────
  //  PANEL & CAMERA
  // ─────────────────────────────────────────────────────────────────

  bool checkDestinationOriginForNull() =>
      _pickupPosition != null && _destinationPosition != null;

  void panelIsOpened() {
    if (checkDestinationOriginForNull()) animateCameraForOD();
  }

  void panelIsClosed() {
    onMyLocationFabClicked();
  }

  void animateCameraForOD() {
    final pick = _pickupPosition;
    final dest = _destinationPosition;
    if (pick == null || dest == null) return;
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            min(pick.latitude, dest.latitude),
            min(pick.longitude, dest.longitude),
          ),
          northeast: LatLng(
            max(pick.latitude, dest.latitude),
            max(pick.longitude, dest.longitude),
          ),
        ),
        100,
      ),
    );
  }

  void randomMapZoom() {
    _mapController?.animateCamera(
        CameraUpdate.zoomTo(15 + Random().nextInt(5).toDouble()));
  }

  // ── Nearby Drivers Polling ────────────────────────────────────────
  void _startNearbyRefresh() {
    _nearbyTimer?.cancel();
    _fetchNearby();
    _nearbyTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchNearby(),
    );
  }

  Future<void> _fetchNearby() async {
    // Si c'est un chauffeur, on n'affiche pas d'autres taxis à proximité
    if (isUserDriver) return;

    final pos = _currentPosition ?? _pickupPosition;
    if (pos == null) return;

    try {
      final response = await TaxiService.instance.getNearbyDrivers(
        lat: pos.latitude,
        lng: pos.longitude,
      );

      final newMarkers = <Marker>{};

      for (var index = 0; index < response.drivers.length; index++) {
        final driver = response.drivers[index];
        newMarkers.add(Marker(
          markerId: MarkerId('driver_$index'),
          position: LatLng(driver.lat, driver.lng),
          icon: _getTaxiIcon(driver.serviceClass),
          flat: true,
          anchor: const Offset(0.5, 0.5),
          infoWindow: InfoWindow(
            title: driver.serviceClass,
            snippet: '${driver.etaMin} min',
          ),
        ));
      }

      _markers.removeWhere((m) => m.markerId.value.startsWith('driver_'));
      _markers.addAll(newMarkers);
      nearbyDriversCount = newMarkers.length;
      notifyListeners();
    } catch (_) {
      nearbyDriversCount = 0;
      notifyListeners();
    }
  }

  BitmapDescriptor _getTaxiIcon(String vehicleType) {
    if (vehicleType == 'MOTO') {
      return _motoIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    } else if (vehicleType == 'VAN') {
      return _vanIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    } else {
      return _carIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    }
  }

  Future<void> _loadUserIcon() async {
    await preloadAllIcons();
  }

  // ─────────────────────────────────────────────────────────────────
  //  DISPOSE
  // ─────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _wsSub?.cancel();
    _nearbyTimer?.cancel();
    _searchTimer?.cancel();
    _currentUserMarkerAnimator?.dispose();
    pickupFormFieldController.dispose();
    destinationFormFieldController.dispose();
    super.dispose();
  }
}

// ════════════════════════════════════════════════════════════════════
//  SmoothMarkerAnimator — Interpolation fluide pour position actuelle
// ════════════════════════════════════════════════════════════════════

class SmoothMarkerAnimator {
  LatLng _currentPos;
  double _currentBearing;
  Timer? _animTimer;

  final void Function(Marker) onMarkerUpdate;
  final String markerId;

  SmoothMarkerAnimator({
    required LatLng initialPos,
    required this.markerId,
    required this.onMarkerUpdate,
  })  : _currentPos = initialPos,
        _currentBearing = 0;

  void moveTo(LatLng newPos, double newBearing, BitmapDescriptor icon) {
    _animTimer?.cancel();

    final startPos = _currentPos;
    final startBear = _currentBearing;
    const steps =
        33; // 33 pas de 30ms = ~1000ms (1 seconde) pour une transition ultra-fluide (33 fps)
    int step = 0;

    _animTimer = Timer.periodic(const Duration(milliseconds: 30), (t) {
      step++;
      final progress = step / steps;

      final lat =
          startPos.latitude + (newPos.latitude - startPos.latitude) * progress;
      final lng = startPos.longitude +
          (newPos.longitude - startPos.longitude) * progress;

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

  double _lerpAngle(double from, double to, double t) {
    double diff = (to - from + 540) % 360 - 180;
    return (from + diff * t) % 360;
  }

  void dispose() => _animTimer?.cancel();
}
