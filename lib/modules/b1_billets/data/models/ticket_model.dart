// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/data/models/ticket_model.dart
// Modèle de billet interurbain acheté (Contrat B1 v1.0)
// ════════════════════════════════════════════════════════════════════

import 'passenger_model.dart';
import 'trip_model.dart';

class TicketModel {
  final String id;
  final String tripId;
  final String userId;
  final String saamayaQrCode; // QR signé à encoder tel quel par le frontend
  final String status; // ACTIVE | USED | CANCELLED
  final int totalAmount; // Montant XAF sans décimales
  final List<PassengerModel> passengers;
  final String paymentRef; // ex: TCK_<idempotency-key>
  final DateTime bookedAt;
  final DateTime expiresAt;
  final TripModel? trip; // Détails du voyage optionnels

  const TicketModel({
    required this.id,
    required this.tripId,
    required this.userId,
    required this.saamayaQrCode,
    required this.status,
    required this.totalAmount,
    required this.passengers,
    required this.paymentRef,
    required this.bookedAt,
    required this.expiresAt,
    this.trip,
  });

  bool get isActive => status == 'ACTIVE';
  bool get isUsed => status == 'USED';
  bool get isCancelled => status == 'CANCELLED';

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    final rawPassengers = json['passengers'] as List<dynamic>? ?? [];
    return TicketModel(
      id: json['id']?.toString() ?? '',
      tripId: json['tripId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      saamayaQrCode: json['saamayaQrCode']?.toString() ?? '',
      status: json['status']?.toString() ?? 'ACTIVE',
      totalAmount: int.tryParse(json['totalAmount']?.toString() ?? '0') ?? 0,
      passengers: rawPassengers
          .map((p) => PassengerModel.fromJson(p as Map<String, dynamic>))
          .toList(),
      paymentRef: json['paymentRef']?.toString() ?? '',
      bookedAt: DateTime.tryParse(json['bookedAt']?.toString() ?? '') ??
          DateTime.now(),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ??
          DateTime.now().add(const Duration(hours: 24)),
      trip: json['trip'] is Map<String, dynamic>
          ? TripModel.fromJson(json['trip'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tripId': tripId,
        'userId': userId,
        'saamayaQrCode': saamayaQrCode,
        'status': status,
        'totalAmount': totalAmount,
        'passengers': passengers.map((p) => p.toJson()).toList(),
        'paymentRef': paymentRef,
        'bookedAt': bookedAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        if (trip != null) 'trip': trip!.toJson(),
      };
}
