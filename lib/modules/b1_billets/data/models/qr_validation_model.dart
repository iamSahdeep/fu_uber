// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/data/models/qr_validation_model.dart
// Modèle pour le résultat du contrôle QR par un Agent/Opérateur
// (Contrat B1 v1.0 §3)
// ════════════════════════════════════════════════════════════════════

import 'passenger_model.dart';

class ValidatedTripInfo {
  final String mode;
  final String operator;
  final String origin;
  final String destination;
  final DateTime departure;

  const ValidatedTripInfo({
    required this.mode,
    required this.operator,
    required this.origin,
    required this.destination,
    required this.departure,
  });

  factory ValidatedTripInfo.fromJson(Map<String, dynamic> json) {
    return ValidatedTripInfo(
      mode: json['mode']?.toString() ?? 'BUS',
      operator: json['operator']?.toString() ?? '',
      origin: json['origin']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      departure: DateTime.tryParse(json['departure']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class QrValidationResult {
  final bool isSuccess; // true si 200 OK + validé
  final String message;
  final PassengerModel? passenger;
  final List<PassengerModel> passengersList;
  final ValidatedTripInfo? trip;
  final String? errorCode; // INVALID_TOKEN, TICKET_NOT_FOUND, TICKET_USED, TICKET_CANCELLED, FORBIDDEN

  const QrValidationResult({
    required this.isSuccess,
    required this.message,
    this.passenger,
    this.passengersList = const [],
    this.trip,
    this.errorCode,
  });

  factory QrValidationResult.fromSuccessJson(Map<String, dynamic> data) {
    final rawList = data['passengersList'] as List<dynamic>? ?? [];
    final mainPassengerJson = data['passenger'] as Map<String, dynamic>?;

    return QrValidationResult(
      isSuccess: true,
      message: data['message']?.toString() ?? 'Billet validé ! Embarquement autorisé.',
      passenger: mainPassengerJson != null
          ? PassengerModel.fromJson(mainPassengerJson)
          : null,
      passengersList: rawList
          .map((p) => PassengerModel.fromJson(p as Map<String, dynamic>))
          .toList(),
      trip: data['trip'] is Map<String, dynamic>
          ? ValidatedTripInfo.fromJson(data['trip'] as Map<String, dynamic>)
          : null,
    );
  }

  factory QrValidationResult.fromError(String code, String message) {
    return QrValidationResult(
      isSuccess: false,
      message: message,
      errorCode: code,
    );
  }
}
