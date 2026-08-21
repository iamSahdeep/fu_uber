// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/data/models/trip_model.dart
// Modèles pour les voyages interurbains (Contrat B1 v1.0)
// ════════════════════════════════════════════════════════════════════

class TripOperator {
  final String name;
  final String shortName;
  final String? logoUrl;
  final double rating;

  const TripOperator({
    required this.name,
    required this.shortName,
    this.logoUrl,
    required this.rating,
  });

  factory TripOperator.fromJson(Map<String, dynamic> json) {
    return TripOperator(
      name: json['name']?.toString() ?? 'Opérateur Interurbain',
      shortName: json['shortName']?.toString() ?? 'EXPRESS',
      logoUrl: json['logoUrl']?.toString(),
      rating: double.tryParse(json['rating']?.toString() ?? '4.5') ?? 4.5,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'shortName': shortName,
        'logoUrl': logoUrl,
        'rating': rating,
      };
}

class TripModel {
  final String id;
  final String mode; // BUS | TRAIN | EXPRESS | COUCHETTE
  final String originCode; // Code gare 3 lettres (ex: DLA)
  final String destCode; // Code gare 3 lettres (ex: YAO)
  final DateTime departure;
  final DateTime arrival;
  final int price; // Montant en XAF (sans décimales)
  final int totalSeats;
  final int availableSeats;
  final bool hasAC;
  final bool hasWifi;
  final bool hasUsb;
  final TripOperator operator;

  const TripModel({
    required this.id,
    required this.mode,
    required this.originCode,
    required this.destCode,
    required this.departure,
    required this.arrival,
    required this.price,
    required this.totalSeats,
    required this.availableSeats,
    required this.hasAC,
    required this.hasWifi,
    required this.hasUsb,
    required this.operator,
  });

  bool get isAvailable => availableSeats > 0;

  Duration get duration => arrival.difference(departure);

  String get formattedDuration {
    final hours = duration.inHours;
    final mins = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h${mins > 0 ? '${mins}m' : ''}';
    }
    return '${mins}min';
  }

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id']?.toString() ?? '',
      mode: json['mode']?.toString() ?? 'BUS',
      originCode: json['originCode']?.toString() ?? 'DLA',
      destCode: json['destCode']?.toString() ?? 'YAO',
      departure: DateTime.tryParse(json['departure']?.toString() ?? '') ??
          DateTime.now(),
      arrival: DateTime.tryParse(json['arrival']?.toString() ?? '') ??
          DateTime.now().add(const Duration(hours: 4)),
      price: int.tryParse(json['price']?.toString() ?? '6000') ?? 6000,
      totalSeats: int.tryParse(json['totalSeats']?.toString() ?? '70') ?? 70,
      availableSeats:
          int.tryParse(json['availableSeats']?.toString() ?? '64') ?? 64,
      hasAC: json['hasAC'] == true,
      hasWifi: json['hasWifi'] == true,
      hasUsb: json['hasUsb'] == true,
      operator: TripOperator.fromJson(
        json['operator'] is Map<String, dynamic>
            ? json['operator'] as Map<String, dynamic>
            : {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode,
        'originCode': originCode,
        'destCode': destCode,
        'departure': departure.toIso8601String(),
        'arrival': arrival.toIso8601String(),
        'price': price,
        'totalSeats': totalSeats,
        'availableSeats': availableSeats,
        'hasAC': hasAC,
        'hasWifi': hasWifi,
        'hasUsb': hasUsb,
        'operator': operator.toJson(),
      };
}
