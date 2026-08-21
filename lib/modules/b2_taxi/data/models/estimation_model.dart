// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/data/models/estimation_model.dart
// Modèles de réponse pour les endpoints d'estimation et de géo B2-Taxi
// ════════════════════════════════════════════════════════════════════

// ── Ancienne estimation mono-classe (POST /taxi/estimate) ──────────
class RideEstimation {
  final double distanceKm;
  final int    durationMin;
  final int    baseFare;
  final int    totalFare;
  final bool   nightRate;
  final Map<String, dynamic> breakdown;

  const RideEstimation({
    required this.distanceKm,
    required this.durationMin,
    required this.baseFare,
    required this.totalFare,
    required this.nightRate,
    required this.breakdown,
  });

  factory RideEstimation.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    return RideEstimation(
      distanceKm:  (d['distanceKm']  as num? ?? 0.0).toDouble(),
      durationMin: (d['durationMin'] as num? ?? 0).toInt(),
      baseFare:    (d['baseFare']    as num? ?? 0).toInt(),
      totalFare:   (d['totalFare']   as num? ?? 0).toInt(),
      nightRate:   d['nightRate'] == true,
      breakdown:   d['breakdown'] as Map<String, dynamic>? ?? {},
    );
  }

  String get fareFormatted     => '$totalFare XAF';
  String get distanceFormatted => '${distanceKm.toStringAsFixed(1)} km';
  String get durationFormatted => '$durationMin min';
}

// ── GET /taxi/estimate-classes ────────────────────────────────────

class ServiceClassEstimate {
  final String id;        // 'shared' | 'eco' | 'confort' | 'confort_plus'
  final String label;
  final int    priceXaf;
  final int    etaMin;
  final bool   available;

  const ServiceClassEstimate({
    required this.id,
    required this.label,
    required this.priceXaf,
    required this.etaMin,
    required this.available,
  });

  factory ServiceClassEstimate.fromJson(Map<String, dynamic> json) =>
      ServiceClassEstimate(
        id:        json['class']     as String? ?? 'eco',
        label:     json['label']     as String? ?? '',
        priceXaf:  (json['price_xaf'] as num? ?? 0).toInt(),
        etaMin:    (json['eta_min']   as num? ?? 0).toInt(),
        available: json['available'] as bool? ?? true,
      );
}

class RoutePolyline {
  final double          distanceKm;
  final int             durationMin;
  final List<List<double>> points; // [[lat, lng], ...]

  const RoutePolyline({
    required this.distanceKm,
    required this.durationMin,
    required this.points,
  });

  factory RoutePolyline.fromJson(Map<String, dynamic> json) {
    final rawPts = json['polyline'] as List? ?? [];
    final pts = rawPts.map<List<double>>((p) {
      if (p is List) {
        return [(p[0] as num).toDouble(), (p[1] as num).toDouble()];
      }
      return [0.0, 0.0];
    }).toList();
    return RoutePolyline(
      distanceKm:  (json['distance_km'] as num? ?? 0.0).toDouble(),
      durationMin: (json['duration_min'] as num? ?? 0).toInt(),
      points:      pts,
    );
  }
}

class EstimateClassesResponse {
  final List<ServiceClassEstimate> classes;
  final RoutePolyline              route;
  final double                     surgeFactor;
  final String?                    surgeZone;

  const EstimateClassesResponse({
    required this.classes,
    required this.route,
    required this.surgeFactor,
    this.surgeZone,
  });

  factory EstimateClassesResponse.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    final rawClasses = d['classes'] as List? ?? [];
    return EstimateClassesResponse(
      classes:     rawClasses.map((c) =>
          ServiceClassEstimate.fromJson(c as Map<String, dynamic>)).toList(),
      route:       RoutePolyline.fromJson(
          d['route'] as Map<String, dynamic>? ?? {}),
      surgeFactor: (d['surge_factor'] as num? ?? 1.0).toDouble(),
      surgeZone:   d['surge_zone'] as String?,
    );
  }

  ServiceClassEstimate? classById(String id) {
    try { return classes.firstWhere((c) => c.id == id); }
    catch (_) { return null; }
  }
}

// ── GET /geo/reverse ──────────────────────────────────────────────

class ReverseGeocodeResult {
  final String  address;
  final String? zoneName;
  final String? district;
  final String  city;
  final String  countryCode;
  final double  lat;
  final double  lng;
  final String  source; // 'db' | 'serpapi' | 'nominatim' | 'fallback'

  const ReverseGeocodeResult({
    required this.address,
    this.zoneName,
    this.district,
    required this.city,
    required this.countryCode,
    required this.lat,
    required this.lng,
    this.source = 'nominatim',
  });

  factory ReverseGeocodeResult.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    return ReverseGeocodeResult(
      address:     d['address']      as String? ?? '',
      zoneName:    d['zone_name']    as String?,
      district:    d['district']     as String?,
      city:        d['city']         as String? ?? '',
      countryCode: d['country_code'] as String? ?? 'CM',
      lat:         (d['lat']         as num? ?? 0.0).toDouble(),
      lng:         (d['lng']         as num? ?? 0.0).toDouble(),
      source:      d['source']       as String? ?? 'nominatim',
    );
  }

  String get displayAddress =>
      zoneName != null ? '$address, $zoneName' : address;
}

// ── GET /taxi/autocomplete ────────────────────────────────────────

class AutocompleteResult {
  final String  id;
  final String  type; // 'saved' | 'recent' | 'poi' | 'address'
  final String  name;
  final String  address;
  final double  lat;
  final double  lng;
  final int?    etaMin;

  const AutocompleteResult({
    required this.id,
    required this.type,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.etaMin,
  });

  factory AutocompleteResult.fromJson(Map<String, dynamic> json) =>
      AutocompleteResult(
        id:      json['id']      as String? ?? '',
        type:    json['type']    as String? ?? 'address',
        name:    json['name']    as String? ?? '',
        address: json['address'] as String? ?? '',
        lat:     (json['lat']    as num? ?? 0.0).toDouble(),
        lng:     (json['lng']    as num? ?? 0.0).toDouble(),
        etaMin:  (json['eta_min'] as num?)?.toInt(),
      );
}

// ── GET /taxi/saved-addresses ─────────────────────────────────────

class SavedAddress {
  final String id;
  final String label;
  final String name;
  final double lat;
  final double lng;

  const SavedAddress({
    required this.id,
    required this.label,
    required this.name,
    required this.lat,
    required this.lng,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) => SavedAddress(
    id:    json['id']    as String? ?? '',
    label: json['label'] as String? ?? '',
    name:  json['name']  as String? ?? '',
    lat:   (json['lat']  as num? ?? 0.0).toDouble(),
    lng:   (json['lng']  as num? ?? 0.0).toDouble(),
  );
}

// ── GET /taxi/nearby-drivers ──────────────────────────────────────

class NearbyDriver {
  final double lat;
  final double lng;
  final int    etaMin;
  final String serviceClass;

  const NearbyDriver({
    required this.lat,
    required this.lng,
    required this.etaMin,
    required this.serviceClass,
  });

  factory NearbyDriver.fromJson(Map<String, dynamic> json) => NearbyDriver(
    lat:          (json['lat']           as num? ?? 0.0).toDouble(),
    lng:          (json['lng']           as num? ?? 0.0).toDouble(),
    etaMin:       (json['eta_min']       as num? ?? 0).toInt(),
    serviceClass: json['service_class'] as String? ?? 'eco',
  );
}

class NearbyDriversResponse {
  final int              count;
  final int              minEtaMin;
  final List<NearbyDriver> drivers;

  const NearbyDriversResponse({
    required this.count,
    required this.minEtaMin,
    required this.drivers,
  });

  factory NearbyDriversResponse.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    final rawDrivers = d['drivers'] as List? ?? [];
    return NearbyDriversResponse(
      count:      (d['count']       as num? ?? 0).toInt(),
      minEtaMin:  (d['min_eta_min'] as num? ?? 0).toInt(),
      drivers:    rawDrivers.map((x) =>
          NearbyDriver.fromJson(x as Map<String, dynamic>)).toList(),
    );
  }
}

// ── GET /taxi/driver/stats-today ──────────────────────────────────

class DriverStatsToday {
  final int    ridesCount;
  final int    earningsXaf;
  final double averageRating;
  final int    onlineDurationMin;

  const DriverStatsToday({
    required this.ridesCount,
    required this.earningsXaf,
    required this.averageRating,
    required this.onlineDurationMin,
  });

  factory DriverStatsToday.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    return DriverStatsToday(
      ridesCount:       (d['rides_count']        as num? ?? 0).toInt(),
      earningsXaf:      (d['earnings_xaf']       as num? ?? 0).toInt(),
      averageRating:    (d['average_rating']      as num? ?? 0.0).toDouble(),
      onlineDurationMin:(d['online_duration_min'] as num? ?? 0).toInt(),
    );
  }
}

// ── GET /taxi/ride/:id/route ──────────────────────────────────────

class RouteSegment {
  final List<List<double>> points;
  final String             trafficLevel; // 'low' | 'medium' | 'high'

  const RouteSegment({required this.points, required this.trafficLevel});

  factory RouteSegment.fromJson(Map<String, dynamic> json) {
    final rawPts = json['points'] as List? ?? [];
    final pts = rawPts.map<List<double>>((p) {
      if (p is List) {
        return [(p[0] as num).toDouble(), (p[1] as num).toDouble()];
      }
      return [0.0, 0.0];
    }).toList();
    return RouteSegment(
      points:       pts,
      trafficLevel: json['traffic_level'] as String? ?? 'low',
    );
  }
}

class RideRouteResponse {
  final List<RouteSegment> segments;
  final double             totalDistanceKm;
  final int                etaMin;
  final String             arrivalTimeIso;

  const RideRouteResponse({
    required this.segments,
    required this.totalDistanceKm,
    required this.etaMin,
    required this.arrivalTimeIso,
  });

  factory RideRouteResponse.fromJson(Map<String, dynamic> json) {
    final d = json['data'] as Map<String, dynamic>? ?? json;
    final rawSegs = d['segments'] as List? ?? [];
    return RideRouteResponse(
      segments:       rawSegs.map((s) =>
          RouteSegment.fromJson(s as Map<String, dynamic>)).toList(),
      totalDistanceKm:(d['total_distance_km'] as num? ?? 0.0).toDouble(),
      etaMin:         (d['eta_min']           as num? ?? 0).toInt(),
      arrivalTimeIso: d['arrival_time_iso']   as String? ?? '',
    );
  }
}

// ── GET /taxi/driver/heatmap ──────────────────────────────────────

class HeatmapHexagon {
  final String hexId;
  final double demandScore;
  final double centerLat;
  final double centerLng;

  const HeatmapHexagon({
    required this.hexId,
    required this.demandScore,
    required this.centerLat,
    required this.centerLng,
  });

  factory HeatmapHexagon.fromJson(Map<String, dynamic> json) => HeatmapHexagon(
    hexId:       json['hex_id']      as String? ?? '',
    demandScore: (json['demand_score'] as num? ?? 0.0).toDouble(),
    centerLat:   (json['center_lat']   as num? ?? 0.0).toDouble(),
    centerLng:   (json['center_lng']   as num? ?? 0.0).toDouble(),
  );
}
