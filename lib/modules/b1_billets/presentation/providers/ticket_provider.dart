// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/providers/ticket_provider.dart
// Provider d'état Flutter pour les billets interurbains (Contrat B1 v1.0)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/trip_model.dart';
import '../../data/models/passenger_model.dart';
import '../../data/models/ticket_model.dart';
import '../../data/models/qr_validation_model.dart';
import '../../data/repositories/ticket_repository.dart';

enum TicketState {
  idle,
  searching,
  searchResults,
  booking,
  bookedSuccess,
  validatingQr,
  qrValidated,
  error,
}

class TicketProvider extends ChangeNotifier {
  TicketState _state = TicketState.idle;
  TicketState get state => _state;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  String? _errorCode;
  String? get errorCode => _errorCode;

  // ── Recherche ──────────────────────────────────────────────────
  String originCode = 'DLA';
  String destCode = 'YAO';
  DateTime departureDate = DateTime.now();
  String selectedMode = 'TOUS'; // TOUS | BUS | TRAIN | EXPRESS | COUCHETTE

  List<TripModel> searchResults = [];
  bool hasSearched = false;

  // ── Réservation / Panier ───────────────────────────────────────
  TripModel? selectedTrip;
  List<PassengerModel> passengers = [];
  String? activeIdempotencyKey;
  TicketModel? activeTicket;
  List<TicketModel> myTickets = [];

  // ── Validation Scanner Agent ──────────────────────────────────
  QrValidationResult? lastQrValidation;

  static const _uuid = Uuid();

  TicketProvider() {
    _initDefaultPassenger();
  }

  void _initDefaultPassenger() {
    if (passengers.isEmpty) {
      passengers = [
        const PassengerModel(
          firstName: '',
          lastName: '',
          phone: '',
        ),
      ];
    }
  }

  void clearError() {
    _errorMessage = '';
    _errorCode = null;
    if (_state == TicketState.error) {
      _state = searchResults.isNotEmpty ? TicketState.searchResults : TicketState.idle;
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  SELECTION RECHERCHE
  // ─────────────────────────────────────────────────────────────────

  void setOrigin(String code) {
    originCode = code.toUpperCase();
    notifyListeners();
  }

  void setDestination(String code) {
    destCode = code.toUpperCase();
    notifyListeners();
  }

  void swapOriginDestination() {
    final tmp = originCode;
    originCode = destCode;
    destCode = tmp;
    notifyListeners();
  }

  void setDate(DateTime date) {
    departureDate = date;
    notifyListeners();
  }

  void setMode(String mode) {
    selectedMode = mode;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  1. RECHERCHE PUBLIQUE DE VOYAGES
  // ─────────────────────────────────────────────────────────────────

  Future<void> searchTrips() async {
    _state = TicketState.searching;
    _errorMessage = '';
    _errorCode = null;
    notifyListeners();

    try {
      final dateStr =
          '${departureDate.year}-${departureDate.month.toString().padLeft(2, '0')}-${departureDate.day.toString().padLeft(2, '0')}';

      searchResults = await TicketRepository.instance.searchTrips(
        origin: originCode,
        destination: destCode,
        departureDate: dateStr,
        mode: selectedMode,
      );

      hasSearched = true;
      _state = TicketState.searchResults;
    } on TicketApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      _state = TicketState.error;
    } catch (_) {
      _errorMessage = 'Erreur réseau lors de la recherche des voyages.';
      _state = TicketState.error;
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  2. ACHAT / GESTION DE PANIER ET IDEMPOTENCE
  // ─────────────────────────────────────────────────────────────────

  void selectTrip(TripModel trip) {
    selectedTrip = trip;
    // Générer une clé d'idempotence UUID v4 unique pour ce panier (Contrat B1 v1.0 §2)
    activeIdempotencyKey = _uuid.v4();
    notifyListeners();
  }

  void updatePassenger(int index, PassengerModel passenger) {
    if (index >= 0 && index < passengers.length) {
      passengers[index] = passenger;
      // Modifier le panier invalide l'idempotence précédente -> générer nouvelle clé UUID v4
      activeIdempotencyKey = _uuid.v4();
      notifyListeners();
    }
  }

  void addPassenger() {
    passengers.add(const PassengerModel(firstName: '', lastName: '', phone: ''));
    activeIdempotencyKey = _uuid.v4();
    notifyListeners();
  }

  void removePassenger(int index) {
    if (passengers.length > 1 && index >= 0 && index < passengers.length) {
      passengers.removeAt(index);
      activeIdempotencyKey = _uuid.v4();
      notifyListeners();
    }
  }

  int get calculatedTotalAmount {
    if (selectedTrip == null) return 0;
    return selectedTrip!.price * passengers.length;
  }

  Future<bool> bookTicket() async {
    final trip = selectedTrip;
    if (trip == null) {
      _errorMessage = 'Aucun voyage sélectionné.';
      _state = TicketState.error;
      notifyListeners();
      return false;
    }

    // Validation des voyageurs
    for (int i = 0; i < passengers.length; i++) {
      final p = passengers[i];
      if (p.firstName.trim().isEmpty || p.lastName.trim().isEmpty || p.phone.trim().isEmpty) {
        _errorMessage = 'Veuillez remplir les informations de tous les voyageurs (Passager ${i + 1}).';
        _state = TicketState.error;
        notifyListeners();
        return false;
      }
    }

    // S'assurer qu'une clé d'idempotence UUID v4 est prête
    final key = activeIdempotencyKey ?? _uuid.v4();
    activeIdempotencyKey = key;

    _state = TicketState.booking;
    _errorMessage = '';
    _errorCode = null;
    notifyListeners();

    try {
      final ticket = await TicketRepository.instance.bookTicket(
        tripId: trip.id,
        passengers: passengers,
        idempotencyKey: key,
      );

      activeTicket = ticket;
      if (!myTickets.any((t) => t.id == ticket.id)) {
        myTickets.insert(0, ticket);
      }
      _state = TicketState.bookedSuccess;
      notifyListeners();
      return true;

    } on TicketApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      _state = TicketState.error;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Erreur lors du règlement par Wallet. Vérifiez votre connexion.';
      _state = TicketState.error;
      notifyListeners();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  3. MES BILLETS
  // ─────────────────────────────────────────────────────────────────

  Future<void> fetchMyTickets() async {
    try {
      myTickets = await TicketRepository.instance.fetchMyTickets();
      notifyListeners();
    } catch (_) {}
  }

  // ─────────────────────────────────────────────────────────────────
  //  4. CONTRÔLE QR AGENT (POST /tickets/validate-qr)
  // ─────────────────────────────────────────────────────────────────

  Future<void> validateAgentQr(String qrCode) async {
    if (qrCode.trim().isEmpty) return;

    _state = TicketState.validatingQr;
    _errorMessage = '';
    _errorCode = null;
    lastQrValidation = null;
    notifyListeners();

    final result = await TicketRepository.instance.validateQrCode(qrCode: qrCode.trim());
    lastQrValidation = result;
    _state = TicketState.qrValidated;
    notifyListeners();
  }

  void resetQrValidation() {
    lastQrValidation = null;
    _state = TicketState.idle;
    notifyListeners();
  }
}
