import '../../../modules/b2_taxi/data/repositories/taxi_service.dart';

class RoleGuard {
  static bool checkRole(String role) =>
      TaxiService.instance.session?.role == role;

  static bool canOpenDriverArea() => checkRole('DRIVER');

  static bool canOpenBackoffice() {
    final role = TaxiService.instance.session?.role;
    return const {'ADMIN', 'SUPER_ADMIN', 'OPERATOR'}.contains(role);
  }
}
