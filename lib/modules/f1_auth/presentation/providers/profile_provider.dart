// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/presentation/providers/profile_provider.dart
//
// Gère et expose le profil utilisateur complet issu de GET /account/me
// Assure la rétrocompatibilité complète avec l'ancienne structure.
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../core/constants/demo_data.dart';
import '../../../b2_taxi/data/repositories/taxi_service.dart';
import '../../data/models/user_profile_model.dart';

class ProfileProvider extends ChangeNotifier {
  // Propriétés du profil complet réel
  UserProfile? _currentProfile;
  UserProfile? get currentProfile => _currentProfile;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _error = '';
  String get error => _error;

  // Variables legacy préservées pour la rétrocompatibilité totale
  late String uuid;
  late String photoUrl;
  late String name;
  late String email;
  late String phone;
  late String? ongoingRide;
  late List<String> previousRides;
  late List<UserPlaces> favouritePlaces;

  ProfileProvider() {
    // Initialisation fallback avec les données de démo legacy
    final userDetails = DemoData.currentUserDetails;
    uuid = userDetails.uuid;
    photoUrl = userDetails.photoUrl;
    name = userDetails.name;
    email = userDetails.email;
    phone = userDetails.phone;
    ongoingRide = userDetails.ongoingRide;
    previousRides = userDetails.previousRides;
    favouritePlaces = userDetails.favouritePlaces;
  }

  /// Charge le profil utilisateur complet depuis le serveur live
  Future<void> loadProfile() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final profile = await TaxiService.instance.fetchCompleteProfile();
      _currentProfile = profile;

      // Hydrate les variables legacy pour la rétrocompatibilité
      uuid = profile.id;
      name = profile.fullName;
      phone = profile.phone;
      email = profile.email ?? '';
      photoUrl = profile.photoUrl ?? '';

      _isLoading = false;
      notifyListeners();
    } on TaxiApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (_) {
      _error = "Erreur de connexion. Impossible de charger le profil.";
      _isLoading = false;
      notifyListeners();
    }
  }

  void setStaticData(UserDetails userDetails) {
    uuid = userDetails.uuid;
    photoUrl = userDetails.photoUrl;
    name = userDetails.name;
    email = userDetails.email;
    phone = userDetails.phone;
    ongoingRide = userDetails.ongoingRide;
    previousRides = userDetails.previousRides;
    favouritePlaces = userDetails.favouritePlaces;
    notifyListeners();
  }

  void changeName(String newName) {
    name = newName;
    notifyListeners();
  }

  void addToFavouritePlace(UserPlaces userPlaces) {
    if (favouritePlaces.length >= 5) {
      favouritePlaces.insert(0, userPlaces);
      favouritePlaces.removeLast();
    } else {
      favouritePlaces.add(userPlaces);
    }
    notifyListeners();
  }
}
