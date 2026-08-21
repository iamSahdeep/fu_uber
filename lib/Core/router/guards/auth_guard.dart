import '../../../modules/b2_taxi/data/repositories/taxi_service.dart';

class AuthGuard {
  static bool checkAuth() => TaxiService.instance.isAuthenticated;
}
