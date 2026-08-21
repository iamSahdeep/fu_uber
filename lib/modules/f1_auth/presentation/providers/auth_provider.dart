// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/presentation/providers/auth_provider.dart
//
// Gère l'authentification complète via le serveur Saamaya Live
// Base URL : https://api.saamayaocity.com/api/v1
// POST /auth/register  → verify-otp → login
// POST /auth/login, forgot-password, reset-password, refresh
// GET  /auth/profile   → restauration de session + état driverProfile
//
// Contrat v1 — tous les codes d'erreur gérés :
//   403 NOT_VERIFIED     → otpPending (rouvrir OTP register)
//   403 ACCOUNT_SUSPENDED → accountSuspended
//   409 PHONE_EXISTS / EMAIL_EXISTS → phoneExists / emailExists
//   422 VALIDATION_ERROR → error
//   423 ACCOUNT_LOCKED   → accountLocked (expose lockUntil)
//   429 FORBIDDEN        → rateLimited (expose retryAfterSeconds)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../b2_taxi/data/repositories/taxi_service.dart';
import '../../../../services/fcm_service.dart';
import '../../data/models/user_profile_model.dart';

enum AuthState {
  idle,
  loading,
  otpPending,       // après register OU 403 NOT_VERIFIED au login
  authenticated,
  error,            // erreur générique (message dans [error])
  accountLocked,    // 423 — bouton bloqué, délai dans [lockUntil]
  accountSuspended, // 403 ACCOUNT_SUSPENDED — afficher support
  rateLimited,      // 429 — délai dans [retryAfterSeconds]
  phoneExists,      // 409 PHONE_EXISTS — proposer connexion
  emailExists,      // 409 EMAIL_EXISTS — proposer connexion
}

class AuthProvider extends ChangeNotifier {
  AuthState _state = AuthState.idle;
  AuthState get state => _state;

  String _error = '';
  String get error => _error;

  String? pendingPhone;      // numéro en attente de validation OTP
  String? pendingRole;       // rôle choisi à l'inscription (temporaire)
  String? verifiedResetCode;
  bool obscurePassword = true;

  /// Délai de déblocage après ACCOUNT_LOCKED (texte du serveur ou ISO)
  String? lockUntil;

  /// Secondes à attendre après 429 RATE_LIMIT
  int retryAfterSeconds = 0;

  /// Profil complet après connexion + GET /auth/profile
  UserProfile? currentUser;

  void togglePasswordVisibility() {
    obscurePassword = !obscurePassword;
    notifyListeners();
  }

  void clearError() {
    _error = '';
    _state = AuthState.idle;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  REGISTER  (POST /auth/register)
  // ─────────────────────────────────────────────────────────────────

  Future<void> register({
    required String phone,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String role = 'PASSENGER',
    String language = 'fr',
  }) async {
    _state = AuthState.loading;
    _error = '';
    notifyListeners();

    try {
      await TaxiService.instance.register(
        phone: phone,
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        role: role,
        language: language,
      );
      pendingPhone = phone;
      pendingRole = role;
      _state = AuthState.otpPending;
    } on TaxiApiException catch (e) {
      _handleTaxiError(e);
    } catch (_) {
      _error = 'Erreur réseau. Vérifiez votre connexion.';
      _state = AuthState.error;
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────
  //  VERIFY OTP  (POST /auth/verify-otp)
  // ─────────────────────────────────────────────────────────────────

  Future<bool> verifyOtp(String code, {String purpose = 'register'}) async {
    final phone = pendingPhone;
    if (phone == null) return false;

    _state = AuthState.loading;
    _error = '';
    notifyListeners();

    try {
      await TaxiService.instance.verifyOtp(
        phone: phone,
        code: code,
        purpose: purpose,
      );
      if (purpose == 'reset_pwd') verifiedResetCode = code;
      // Effacer l'état d'inscription temporaire (contrat v1 §verify-otp)
      if (purpose == 'register') {
        pendingPhone = null;
        pendingRole = null;
      }
      _state = AuthState.idle; // prêt pour le login
      notifyListeners();
      return true;
    } on TaxiApiException catch (e) {
      _handleTaxiError(e);
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Erreur réseau.';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> resendOtp({required String purpose}) async {
    final phone = pendingPhone;
    if (phone == null) return false;
    try {
      await TaxiService.instance.resendOtp(phone: phone, purpose: purpose);
      return true;
    } on TaxiApiException catch (e) {
      _handleTaxiError(e);
      notifyListeners();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  LOGIN  (POST /auth/login)
  // ─────────────────────────────────────────────────────────────────

  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    _state = AuthState.loading;
    _error = '';
    lockUntil = null;
    retryAfterSeconds = 0;
    notifyListeners();

    try {
      final session = await TaxiService.instance.login(
        phone: phone,
        password: password,
      );

      // Enregistrer le token FCM après login réussi
      await FcmService.registerToken(session.accessToken);

      // Charger le profil complet (inclut driverProfile.isVerified)
      await _loadProfile();

      _state = AuthState.authenticated;
      notifyListeners();
      return true;

    } on TaxiApiException catch (e) {
      // 403 NOT_VERIFIED → passer en otpPending avec le numéro saisi
      if (e.statusCode == 403 && e.code == 'NOT_VERIFIED') {
        pendingPhone = phone;
        pendingRole = null; // rôle inconnu à ce stade, sera mis à jour via profile
        _state = AuthState.otpPending;
        notifyListeners();
        return false;
      }
      _handleTaxiError(e);
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Erreur réseau. Vérifiez votre connexion.';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  FORGOT / RESET PASSWORD
  // ─────────────────────────────────────────────────────────────────

  Future<void> forgotPassword(String phone) async {
    _state = AuthState.loading;
    _error = '';
    notifyListeners();
    try {
      await TaxiService.instance.forgotPassword(phone);
      pendingPhone = phone;
      _state = AuthState.otpPending;
    } on TaxiApiException catch (e) {
      _handleTaxiError(e);
    } catch (_) {
      _error = 'Erreur réseau.';
      _state = AuthState.error;
    }
    notifyListeners();
  }

  Future<bool> resetPassword({required String newPassword}) async {
    final phone = pendingPhone;
    final code = verifiedResetCode;
    if (phone == null || code == null) return false;

    _state = AuthState.loading;
    _error = '';
    notifyListeners();
    try {
      await TaxiService.instance.resetPassword(
        phone: phone,
        code: code,
        newPassword: newPassword,
      );
      _state = AuthState.idle;
      verifiedResetCode = null;
      notifyListeners();
      return true;
    } on TaxiApiException catch (e) {
      _handleTaxiError(e);
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Erreur réseau.';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  SESSION RESTORE  (splash → GET /auth/profile)
  // ─────────────────────────────────────────────────────────────────

  Future<bool> restoreSession() async {
    final hasTokens = await TaxiService.instance.restoreSession();
    if (!hasTokens) return false;

    // Appeler GET /auth/profile pour valider les tokens ET récupérer
    // l'état complet (driverProfile.isVerified, role, etc.)
    try {
      await _loadProfile();
      _state = AuthState.authenticated;
      notifyListeners();
      return true;
    } catch (_) {
      // Tokens invalides ou expirés et refresh échoué → déconnecter
      await _clearSession();
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────
  //  LOGOUT  (POST /auth/logout)
  // ─────────────────────────────────────────────────────────────────

  Future<void> logout() async {
    final token = TaxiService.instance.session?.accessToken;
    if (token != null) {
      await FcmService.unregisterToken(token);
    }
    await TaxiService.instance.logout();
    await _clearSession();
  }

  // ─────────────────────────────────────────────────────────────────
  //  HELPERS PRIVÉS
  // ─────────────────────────────────────────────────────────────────

  Future<void> _loadProfile() async {
    final profile = await TaxiService.instance.fetchProfile();
    currentUser = profile;
  }

  Future<void> _clearSession() async {
    currentUser = null;
    lockUntil = null;
    retryAfterSeconds = 0;
    _state = AuthState.idle;
    notifyListeners();
  }

  /// Traduit une [TaxiApiException] en état AuthProvider.
  /// Gère : 401 INVALID_CREDENTIALS, 403 NOT_VERIFIED, 403 SUSPENDED,
  ///         409 PHONE/EMAIL_EXISTS, 422 VALIDATION_ERROR,
  ///         423 ACCOUNT_LOCKED, 429 FORBIDDEN
  void _handleTaxiError(TaxiApiException e) {
    final code = e.code ?? '';
    switch (code) {
      case 'ACCOUNT_LOCKED':
        lockUntil = e.lockUntil;
        _state = AuthState.accountLocked;
        _error = lockUntil != null
            ? 'Compte bloqué jusqu\'à $lockUntil. Réessayez plus tard.'
            : 'Compte temporairement bloqué. Réessayez dans 20 minutes.';
        break;
      case 'ACCOUNT_SUSPENDED':
        _state = AuthState.accountSuspended;
        _error = 'Votre compte est suspendu. Contactez le support.';
        break;
      case 'PHONE_EXISTS':
        _state = AuthState.phoneExists;
        _error = 'Ce numéro est déjà utilisé.';
        break;
      case 'EMAIL_EXISTS':
        _state = AuthState.emailExists;
        _error = 'Cet email est déjà utilisé.';
        break;
      case 'FORBIDDEN':
        retryAfterSeconds = e.retryAfterSeconds ?? 60;
        _state = AuthState.rateLimited;
        _error =
            'Trop de tentatives. Réessayez dans $retryAfterSeconds secondes.';
        break;
      default:
        _error = e.message;
        _state = AuthState.error;
    }
  }
}
