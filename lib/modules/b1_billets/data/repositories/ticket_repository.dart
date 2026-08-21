// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/data/repositories/ticket_repository.dart
// Dépôt réseau pour les billets interurbains (Contrat B1 v1.0)
// Base URL : https://api.saamayaocity.com/api/v1/tickets
// ════════════════════════════════════════════════════════════════════

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_exception.dart';
import '../models/trip_model.dart';
import '../models/passenger_model.dart';
import '../models/ticket_model.dart';
import '../models/qr_validation_model.dart';

class TicketApiException implements Exception {
  final String code;
  final String message;
  final int? statusCode;

  const TicketApiException(this.code, this.message, [this.statusCode]);

  @override
  String toString() => 'TicketApiException($code): $message';
}

class TicketRepository {
  TicketRepository._();
  static final TicketRepository instance = TicketRepository._();

  Map<String, dynamic> _unwrap(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return body;
  }

  List<dynamic> _unwrapList(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is List) return data;
    return [];
  }

  // ─────────────────────────────────────────────────────────────────
  //  1. RECHERCHE PUBLIQUE DE VOYAGES  (GET /tickets/search)
  // ─────────────────────────────────────────────────────────────────

  Future<List<TripModel>> searchTrips({
    required String origin,
    required String destination,
    String? departureDate,
    String? mode,
  }) async {
    try {
      final query = <String, dynamic>{
        'origin': origin.toUpperCase(),
        'destination': destination.toUpperCase(),
      };
      if (departureDate != null && departureDate.isNotEmpty) {
        query['departureDate'] = departureDate;
      }
      if (mode != null && mode.isNotEmpty && mode != 'TOUS') {
        query['mode'] = mode.toUpperCase();
      }

      final body = await ApiClient.instance.get(
        ApiEndpoints.searchTrips,
        query: query,
        public: true, // Recherche publique sans token
      );

      final list = _unwrapList(body);
      final trips = list
          .map((item) => TripModel.fromJson(item as Map<String, dynamic>))
          .toList();

      // Tri par heure de départ croissante (exigé par le contrat v1 §1)
      trips.sort((a, b) => a.departure.compareTo(b.departure));
      return trips;
    } on ApiException catch (e) {
      if (e.code == 'VALIDATION_ERROR' || e.statusCode == 422 || e.statusCode == 400) {
        throw TicketApiException(
          'VALIDATION_ERROR',
          e.message.isNotEmpty ? e.message : 'Paramètres de recherche invalides (code gare de 3 lettres requis).',
          e.statusCode,
        );
      }
      throw TicketApiException(e.code, e.message, e.statusCode);
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  2. ACHAT CLIENT  (POST /tickets/book)
  //  Headers : Authorization: Bearer <token>, Idempotency-Key: <uuid-v4>
  // ─────────────────────────────────────────────────────────────────

  Future<TicketModel> bookTicket({
    required String tripId,
    required List<PassengerModel> passengers,
    required String idempotencyKey,
  }) async {
    if (passengers.isEmpty) {
      throw const TicketApiException(
        'EMPTY_PASSENGERS',
        'Au moins un voyageur est requis pour effectuer la réservation.',
      );
    }

    try {
      final body = await ApiClient.instance.post(
        ApiEndpoints.bookTicket,
        data: {
          'tripId': tripId,
          'passengers': passengers.map((p) => p.toJson()).toList(),
        },
        idempotencyKey: idempotencyKey,
      );

      final data = _unwrap(body);
      return TicketModel.fromJson(data);

    } on ApiException catch (e) {
      final code = e.code;
      final status = e.statusCode;

      if (code == 'IDEMPOTENCY_REPLAY' || status == 409) {
        throw TicketApiException(
          'IDEMPOTENCY_REPLAY',
          'Une demande identique est déjà en cours avec un panier différent. Veuillez recommencer.',
          status,
        );
      }
      if (code == 'TRIP_FULL' || (status == 400 && e.message.contains('plein')) || status == 409) {
        throw TicketApiException(
          'TRIP_FULL',
          'Ce voyage est complet ou n\'a plus assez de places disponibles. Veuillez relancer la recherche.',
          status,
        );
      }
      if (code == 'WALLET_INSUFFICIENT_FUNDS') {
        throw TicketApiException(
          'WALLET_INSUFFICIENT_FUNDS',
          'Solde wallet ou plafond quotidien insuffisant pour régler cet achat.',
          status,
        );
      }
      if (code == 'WALLET_NOT_FOUND' || status == 404 && e.message.contains('wallet')) {
        throw TicketApiException(
          'WALLET_NOT_FOUND',
          'Portefeuille introuvable. Veuillez vérifier votre compte.',
          status,
        );
      }
      if (code == 'TRIP_NOT_FOUND' || status == 404) {
        throw TicketApiException(
          'TRIP_NOT_FOUND',
          'Le voyage sélectionné n\'existe plus ou n\'est plus disponible.',
          status,
        );
      }
      if (status == 503 || code == 'SERVICE_UNAVAILABLE') {
        throw TicketApiException(
          'INTERNAL_SERVER_ERROR',
          'Le service d\'idempotence est temporairement indisponible. Ne réessayez pas immédiatement.',
          503,
        );
      }

      throw TicketApiException(code, e.message, status);
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  3. MES BILLETS  (GET /tickets/mine)
  // ─────────────────────────────────────────────────────────────────

  Future<List<TicketModel>> fetchMyTickets() async {
    try {
      final body = await ApiClient.instance.get(ApiEndpoints.myTickets);
      final list = _unwrapList(body);
      return list
          .map((item) => TicketModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      throw TicketApiException(e.code, e.message, e.statusCode);
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  4. CONTRÔLE QR AGENT / OPÉRATEUR  (POST /tickets/validate-qr)
  //  Exige un rôle AGENT, OPERATOR, ADMIN ou SUPER_ADMIN
  // ─────────────────────────────────────────────────────────────────

  Future<QrValidationResult> validateQrCode({
    required String qrCode,
  }) async {
    try {
      final body = await ApiClient.instance.post(
        ApiEndpoints.validateQr,
        data: {'qrCode': qrCode},
      );

      final data = _unwrap(body);
      return QrValidationResult.fromSuccessJson(data);

    } on ApiException catch (e) {
      final code = e.code;
      final status = e.statusCode;

      if (code == 'INVALID_TOKEN' || (status == 400 && e.message.contains('invalide'))) {
        return QrValidationResult.fromError(
          'INVALID_TOKEN',
          'REFUSÉ — QR Code falsifié ou corrompu !',
        );
      }
      if (code == 'TICKET_NOT_FOUND' || status == 404) {
        return QrValidationResult.fromError(
          'TICKET_NOT_FOUND',
          'REFUSÉ — Billet introuvable dans le registre officiel.',
        );
      }
      if (code == 'TICKET_USED') {
        return QrValidationResult.fromError(
          'TICKET_USED',
          'REFUSÉ — Billet DÉJÀ EMBARQUÉ ! Second passage interdit.',
        );
      }
      if (code == 'TICKET_CANCELLED') {
        return QrValidationResult.fromError(
          'TICKET_CANCELLED',
          'REFUSÉ — Billet annulé ou expiré.',
        );
      }
      if (status == 403 || status == 401 || code == 'FORBIDDEN') {
        return QrValidationResult.fromError(
          'FORBIDDEN',
          'Accès refusé — Vous devez être connecté avec un compte Agent/Opérateur.',
        );
      }

      return QrValidationResult.fromError(
        code,
        'REFUSÉ — ${e.message}',
      );
    }
  }
}
