// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/data/models/user_profile_model.dart
//
// Modèles pour le profil utilisateur complet (identité, wallet, driver)
// Conforme à la réponse de GET /api/v1/account/me
// ════════════════════════════════════════════════════════════════════

class UserPlaces {
  final String title;
  final String name;
  final dynamic location;

  UserPlaces(this.title, this.name, this.location);
}

class WalletInfo {
  final String id;
  final double balance;
  final double dailyLimit;
  final double usedToday;
  final String operatorName;
  final bool isActive;

  WalletInfo({
    required this.id,
    required this.balance,
    required this.dailyLimit,
    required this.usedToday,
    required this.operatorName,
    required this.isActive,
  });

  factory WalletInfo.fromJson(Map<String, dynamic> json) {
    return WalletInfo(
      id:           json['id']?.toString() ?? '',
      balance:      double.tryParse(json['balance']?.toString() ?? '0') ?? 0.0,
      dailyLimit:   double.tryParse(json['dailyLimit']?.toString() ?? '500000') ?? 500000.0,
      usedToday:    double.tryParse(json['usedToday']?.toString() ?? '0') ?? 0.0,
      operatorName: json['operator']?.toString() ?? 'MTN',
      isActive:     json['isActive'] == true,
    );
  }
}

class DriverProfile {
  final String id;
  final String vehicleType;
  final String vehiclePlate;
  final String? vehicleModel;
  final int? vehicleYear;
  final bool isOnline;
  final bool isVerified;
  final double rating;
  final int totalRides;
  final String? suspendedUntil; // ISO String ou null

  DriverProfile({
    required this.id,
    required this.vehicleType,
    required this.vehiclePlate,
    this.vehicleModel,
    this.vehicleYear,
    required this.isOnline,
    required this.isVerified,
    required this.rating,
    required this.totalRides,
    this.suspendedUntil,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> json) {
    return DriverProfile(
      id:             json['id']?.toString() ?? '',
      vehicleType:    json['vehicleType']?.toString() ?? 'TAXI',
      vehiclePlate:   json['vehiclePlate']?.toString() ?? '',
      vehicleModel:   json['vehicleModel']?.toString(),
      vehicleYear:    int.tryParse(json['vehicleYear']?.toString() ?? ''),
      isOnline:       json['isOnline'] == true,
      isVerified:     json['isVerified'] == true,
      rating:         double.tryParse(json['rating']?.toString() ?? '5.0') ?? 5.0,
      totalRides:     int.tryParse(json['totalRides']?.toString() ?? '0') ?? 0,
      suspendedUntil: json['suspendedUntil']?.toString(),
    );
  }
}

class UserProfile {
  final String id;
  final String phone;
  final String? email;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final String role;
  final String status;
  final String language;
  final String defaultOperator;
  final String createdAt;
  final WalletInfo wallet;
  final DriverProfile? driverProfile; // null si PASSENGER

  UserProfile({
    required this.id,
    required this.phone,
    this.email,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    required this.role,
    required this.status,
    required this.language,
    required this.defaultOperator,
    required this.createdAt,
    required this.wallet,
    this.driverProfile,
  });

  bool get isDriver    => role == 'DRIVER';
  bool get isPassenger => role == 'PASSENGER';
  bool get isSuspended => driverProfile?.suspendedUntil != null;
  String get fullName  => '$firstName $lastName'.trim();

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final walletJson = json['wallet'] as Map<String, dynamic>? ?? {};
    final driverJson = json['driverProfile'] as Map<String, dynamic>?;

    return UserProfile(
      id:              json['id']?.toString() ?? '',
      phone:           json['phone']?.toString() ?? '',
      email:           json['email']?.toString(),
      firstName:       json['firstName']?.toString() ?? '',
      lastName:        json['lastName']?.toString() ?? '',
      photoUrl:        json['photoUrl']?.toString(),
      role:            json['role']?.toString() ?? 'PASSENGER',
      status:          json['status']?.toString() ?? 'ACTIVE',
      language:        json['language']?.toString() ?? 'fr',
      defaultOperator: json['defaultOperator']?.toString() ?? 'MTN',
      createdAt:       json['createdAt']?.toString() ?? '',
      wallet:          WalletInfo.fromJson(walletJson),
      driverProfile:   driverJson != null ? DriverProfile.fromJson(driverJson) : null,
    );
  }
}

class UserDetails {
  final String uuid;
  final String photoUrl;
  final String name;
  final String email;
  final String phone;
  final String? ongoingRide;
  final List<String> previousRides;
  final List<UserPlaces> favouritePlaces;

  UserDetails(
    this.uuid,
    this.photoUrl,
    this.name,
    this.email,
    this.phone,
    this.ongoingRide,
    this.previousRides,
    this.favouritePlaces,
  );
}
