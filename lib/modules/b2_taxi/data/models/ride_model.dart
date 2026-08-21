// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/data/models/ride_model.dart
// Modèles du cycle de vie complet d'une course B2-Taxi
// ════════════════════════════════════════════════════════════════════

/// Statut d'une course (enum serveur)
enum RideStatus {
  requested,
  driver_assigned,
  driver_en_route,
  in_progress,
  completed,
  cancelled_passenger,
  cancelled_driver,
  cancelled_system,
  unknown,
}

/// Types de messages WebSocket entrants
enum WsMessageType {
  conn_ok,
  location_confirmed,
  new_ride_request,
  response_ok,
  ride_started_ok,
  ride_completed_ok,
  account_suspended,
  proposing_ride,
  no_drivers_available,
  ride_matched,
  driver_location,
  ride_started,
  ride_completed,
  ride_cancelled,
  ride_cancelled_by_passenger,
  message_sent,
  new_message,
  session_replaced,
  active_ride_state,
  ride_auto_assigned,
  ride_already_taken,
  ride_taken,
  driver_arrived,
  eta_update,
  surge_alert,
  error,
  unknown,
}

/// Chauffeur affiché côté passager après RIDE_MATCHED
/// ⚠️ 'model' a été renommé 'vehicleModel' (v2 backend)
class MatchedDriver {
  final String  firstName;
  final String  lastName;
  final String  phone;
  final String  plate;
  final String  vehicleModel;
  final double? rating;
  final String? photoUrl;
  final String? vehicleColor;
  final String? vehiclePhotoUrl;
  final String? serviceClass;

  const MatchedDriver({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.plate,
    required this.vehicleModel,
    this.rating,
    this.photoUrl,
    this.vehicleColor,
    this.vehiclePhotoUrl,
    this.serviceClass,
  });

  factory MatchedDriver.fromJson(Map<String, dynamic> json) {
    return MatchedDriver(
      firstName:      json['firstName']      ?? '',
      lastName:       json['lastName']       ?? '',
      phone:          json['phone']          ?? '',
      plate:          json['plate']          ?? '',
      // 'vehicleModel' (v2) with fallback to old 'model' field
      vehicleModel:   json['vehicleModel']   ?? json['model'] ?? '',
      rating:         (json['rating']        as num?)?.toDouble(),
      photoUrl:       json['photoUrl']       as String?,
      vehicleColor:   json['vehicleColor']   as String?,
      vehiclePhotoUrl:json['vehiclePhotoUrl'] as String?,
      serviceClass:   json['serviceClass']   as String?,
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}

/// Demande de course reçue côté chauffeur (NEW_RIDE_REQUEST)
class IncomingRideRequest {
  final String id;
  final double originLat;
  final double originLng;
  final String originAddress;
  final double destLat;
  final double destLng;
  final String destAddress;
  final int    fare;
  final String distanceKm;
  final String serviceClass;
  final String? passengerNote;
  final String? expiresAt;

  const IncomingRideRequest({
    required this.id,
    required this.originLat,
    required this.originLng,
    this.originAddress = '',
    required this.destLat,
    required this.destLng,
    this.destAddress = '',
    required this.fare,
    required this.distanceKm,
    this.serviceClass = 'eco',
    this.passengerNote,
    this.expiresAt,
  });

  factory IncomingRideRequest.fromJson(Map<String, dynamic> json) {
    final ride = json['ride'] as Map<String, dynamic>? ?? json;
    return IncomingRideRequest(
      id:             ride['id']             ?? '',
      originLat:      (ride['originLat']     as num).toDouble(),
      originLng:      (ride['originLng']     as num).toDouble(),
      originAddress:  ride['originAddress']  ?? '',
      destLat:        (ride['destLat']       as num).toDouble(),
      destLng:        (ride['destLng']       as num).toDouble(),
      destAddress:    ride['destAddress']    ?? '',
      fare:           (ride['fare']          as num).toInt(),
      distanceKm:     ride['distanceKm'].toString(),
      serviceClass:   ride['serviceClass']   ?? 'eco',
      passengerNote:  ride['passengerNote']  as String?,
      expiresAt:      ride['expiresAt']      as String?,
    );
  }
}

/// Mise à jour position chauffeur en temps réel (DRIVER_LOCATION)
class DriverLocationUpdate {
  final String rideId;
  final double lat;
  final double lng;
  final int    eta;
  final double speed;
  final double bearing;

  const DriverLocationUpdate({
    required this.rideId,
    required this.lat,
    required this.lng,
    required this.eta,
    required this.speed,
    required this.bearing,
  });

  factory DriverLocationUpdate.fromJson(Map<String, dynamic> json) {
    return DriverLocationUpdate(
      rideId:  json['rideId']   ?? '',
      lat:     (json['lat']     as num).toDouble(),
      lng:     (json['lng']     as num).toDouble(),
      eta:     (json['eta']     as num? ?? 0).toInt(),
      speed:   (json['speed']   as num? ?? 0).toDouble(),
      bearing: (json['bearing'] as num? ?? 0).toDouble(),
    );
  }
}

/// Historique de course
class RideHistory {
  final String    id;
  final RideStatus status;
  final double    originLat;
  final double    originLng;
  final String    originAddress;
  final double    destLat;
  final double    destLng;
  final String    destAddress;
  final int       estimatedFare;
  final int       finalFare;
  final String    requestedAt;
  final String?   completedAt;
  final String?   driverFirstName;
  final String?   driverLastName;
  final bool      rated;

  const RideHistory({
    required this.id,
    required this.status,
    required this.originLat,
    required this.originLng,
    required this.originAddress,
    required this.destLat,
    required this.destLng,
    required this.destAddress,
    required this.estimatedFare,
    required this.finalFare,
    required this.requestedAt,
    this.completedAt,
    this.driverFirstName,
    this.driverLastName,
    this.rated = false,
  });

  String get driverFullName =>
      '${driverFirstName ?? ''} ${driverLastName ?? ''}'.trim();

  factory RideHistory.fromJson(Map<String, dynamic> json) {
    final driverUser = json['driver']?['user'] as Map<String, dynamic>?;
    return RideHistory(
      id:             json['id']             ?? '',
      status:         _parseStatus(json['status'] as String?),
      originLat:      (json['originLat']     as num? ?? 0).toDouble(),
      originLng:      (json['originLng']     as num? ?? 0).toDouble(),
      originAddress:  json['originAddress']  ?? '',
      destLat:        (json['destLat']       as num? ?? 0).toDouble(),
      destLng:        (json['destLng']       as num? ?? 0).toDouble(),
      destAddress:    json['destAddress']    ?? '',
      estimatedFare:  (json['estimatedFare'] as num? ?? 0).toInt(),
      finalFare:      (json['finalFare']     as num? ?? 0).toInt(),
      requestedAt:    json['requestedAt']    ?? '',
      completedAt:    json['completedAt']    as String?,
      driverFirstName: driverUser?['firstName'] as String?,
      driverLastName:  driverUser?['lastName']  as String?,
      rated:          json['rated'] == true,
    );
  }

  static RideStatus _parseStatus(String? s) => switch (s) {
    'REQUESTED'           => RideStatus.requested,
    'DRIVER_ASSIGNED'     => RideStatus.driver_assigned,
    'DRIVER_EN_ROUTE'     => RideStatus.driver_en_route,
    'IN_PROGRESS'         => RideStatus.in_progress,
    'COMPLETED'           => RideStatus.completed,
    'CANCELLED_PASSENGER' => RideStatus.cancelled_passenger,
    'CANCELLED_DRIVER'    => RideStatus.cancelled_driver,
    'CANCELLED_SYSTEM'    => RideStatus.cancelled_system,
    _                     => RideStatus.unknown,
  };
}
