// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/data/models/passenger_model.dart
// Modèle de voyageur (Contrat B1 v1.0)
// ════════════════════════════════════════════════════════════════════

class PassengerModel {
  final String firstName;
  final String lastName;
  final String phone;
  final String? idCardNumber;

  const PassengerModel({
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.idCardNumber,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory PassengerModel.fromJson(Map<String, dynamic> json) {
    return PassengerModel(
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      idCardNumber: json['idCardNumber']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
    };
    if (idCardNumber != null && idCardNumber!.trim().isNotEmpty) {
      map['idCardNumber'] = idCardNumber!.trim();
    }
    return map;
  }
}
