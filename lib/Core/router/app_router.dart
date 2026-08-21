import 'package:go_router/go_router.dart';
import 'route_names.dart';
import '../../main.dart';
import '../../modules/f1_auth/presentation/screens/splash_screen.dart';
import '../../modules/f1_auth/presentation/screens/login_screen.dart';
import '../../shared/navigation/main_nav_screen.dart';
import '../../modules/b3_wallet_ui/presentation/screens/b3_wallet_screen.dart';
import '../../modules/b3_wallet_ui/presentation/screens/mtn_recharge_screen.dart';
import '../../modules/f1_auth/presentation/screens/profile_screen.dart';
import '../../modules/b2_taxi/presentation/screens/b2_home_screen.dart';
import '../../modules/b2_taxi/presentation/screens/search_destination_screen.dart';
import '../../modules/b2_taxi/presentation/screens/ride_request_screen.dart';
import '../../modules/b2_taxi/presentation/screens/driver_matching_screen.dart';
import '../../modules/b2_taxi/presentation/screens/ride_tracking_screen.dart';
import '../../modules/b2_taxi/presentation/screens/ride_summary_screen.dart';
import '../../modules/b2_taxi/presentation/screens/ride_rating_screen.dart';
import '../../modules/b2_taxi/presentation/screens/driver_home_screen.dart';
import '../../modules/b2_taxi/presentation/screens/driver_rating_screen.dart';
import '../../modules/b2_taxi/presentation/screens/map_picker_screen.dart';
import '../../modules/b1_billets/presentation/screens/b1_home_screen.dart';
import '../../modules/b1_billets/presentation/screens/passenger_form_screen.dart';
import '../../modules/b1_billets/presentation/screens/active_ticket_screen.dart';
import '../../modules/b1_billets/presentation/screens/agent_scanner_screen.dart';
import '../../modules/b1_billets/data/models/ticket_model.dart';
import '../../modules/f3_ussd/presentation/screens/ussd_menu_screen.dart';
import '../../modules/b7_support/presentation/screens/b7_support_screen.dart';
import '../../modules/e1_backoffice/presentation/screens/admin_dashboard_screen.dart';
import '../../modules/f1_auth/presentation/screens/driver_onboarding_screen.dart';
import 'guards/role_guard.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: RouteNames.splash,
    routes: [
      GoRoute(
        path: RouteNames.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.home,
        builder: (_, __) => const MainNavScreen(),
      ),
      GoRoute(
        path: RouteNames.wallet,
        builder: (_, __) => const B3WalletScreen(),
      ),
      GoRoute(
        path: RouteNames.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.taxi,
        builder: (_, __) => const B2HomeScreen(),
      ),
      GoRoute(
        path: RouteNames.taxiSearch,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return SearchDestinationScreen(
            originLat: (extra['originLat'] as num?)?.toDouble() ?? 3.848,
            originLng: (extra['originLng'] as num?)?.toDouble() ?? 11.502,
            originAddress:
                (extra['originAddress'] as String?) ?? 'Position actuelle',
          );
        },
      ),
      GoRoute(
        path: RouteNames.taxiRequest,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return RideRequestScreen(
            originLat: (extra['originLat'] as num?)?.toDouble() ?? 3.848,
            originLng: (extra['originLng'] as num?)?.toDouble() ?? 11.502,
            originAddress: (extra['originAddress'] as String?) ?? '',
            destLat: (extra['destLat'] as num?)?.toDouble() ?? 3.861,
            destLng: (extra['destLng'] as num?)?.toDouble() ?? 11.516,
            destAddress: (extra['destAddress'] as String?) ?? '',
          );
        },
      ),
      GoRoute(
        path: RouteNames.taxiMatching,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return DriverMatchingScreen(
            originLat: (extra['originLat'] as num?)?.toDouble() ?? 3.848,
            originLng: (extra['originLng'] as num?)?.toDouble() ?? 11.502,
            originAddress: (extra['originAddress'] as String?) ?? '',
            destLat: (extra['destLat'] as num?)?.toDouble() ?? 3.861,
            destLng: (extra['destLng'] as num?)?.toDouble() ?? 11.516,
            destAddress: (extra['destAddress'] as String?) ?? '',
            serviceClass: (extra['serviceClass'] as String?) ?? 'eco',
            fareXaf: (extra['fareXaf'] as num?)?.toInt() ?? 950,
          );
        },
      ),
      GoRoute(
        path: RouteNames.taxiTracking,
        builder: (_, __) => const RideTrackingScreen(),
      ),
      GoRoute(
        path: RouteNames.taxiSummary,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return RideSummaryScreen(
            rideId: (extra['rideId'] as String?) ?? '',
            originAddress: (extra['originAddress'] as String?) ?? '',
            destAddress: (extra['destAddress'] as String?) ?? '',
            distanceKm: (extra['distanceKm'] as num?)?.toDouble() ?? 0,
            durationMin: (extra['durationMin'] as num?)?.toInt() ?? 0,
            baseFare: (extra['baseFare'] as num?)?.toInt() ?? 0,
            surgeFare: (extra['surgeFare'] as num?)?.toInt() ?? 0,
            surgeFactor: (extra['surgeFactor'] as num?)?.toDouble() ?? 1.0,
            totalFare: (extra['totalFare'] as num?)?.toInt() ?? 0,
            driverFirstName: (extra['driverFirstName'] as String?) ?? '',
            driverLastName: (extra['driverLastName'] as String?) ?? '',
            loyaltyPoints: (extra['loyaltyPoints'] as num?)?.toInt() ?? 0,
          );
        },
      ),
      GoRoute(
        path: RouteNames.taxiRating,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return RideRatingScreen(
            rideId: (extra['rideId'] as String?) ?? '',
            driverFirstName: (extra['driverFirstName'] as String?) ?? '',
            driverLastName: (extra['driverLastName'] as String?) ?? '',
            driverPhotoUrl: extra['driverPhotoUrl'] as String?,
          );
        },
      ),
      GoRoute(
        path: RouteNames.driverHome,
        redirect: (_, __) =>
            RoleGuard.canOpenDriverArea() ? null : RouteNames.home,
        builder: (_, __) => const DriverHomeScreen(),
      ),
      GoRoute(
        path: RouteNames.driverOnboarding,
        builder: (_, __) => const DriverOnboardingScreen(),
      ),
      GoRoute(
        path: RouteNames.driverRating,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return DriverRatingScreen(
            rideId: (extra['rideId'] as String?) ?? '',
            passengerFirstName: (extra['passengerFirstName'] as String?) ?? '',
            passengerLastName: (extra['passengerLastName'] as String?) ?? '',
          );
        },
      ),
      GoRoute(
        path: RouteNames.mapPicker,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return MapPickerScreen(
            initialLat: (extra['lat'] as num?)?.toDouble() ?? 3.848,
            initialLng: (extra['lng'] as num?)?.toDouble() ?? 11.502,
          );
        },
      ),
      GoRoute(
        path: RouteNames.tickets,
        builder: (_, __) => const B1HomeScreen(),
      ),
      GoRoute(
        path: RouteNames.ticketsBook,
        builder: (_, __) => const PassengerFormScreen(),
      ),
      GoRoute(
        path: RouteNames.ticketsActive,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is TicketModel) {
            return ActiveTicketScreen(ticket: extra);
          }
          return const B1HomeScreen();
        },
      ),
      GoRoute(
        path: RouteNames.agentScanner,
        builder: (_, __) => const AgentScannerScreen(),
      ),
      GoRoute(
        path: RouteNames.ussd,
        builder: (_, __) => const UssdMenuScreen(),
      ),
      GoRoute(
        path: RouteNames.support,
        builder: (_, __) => const B7SupportScreen(),
      ),
      GoRoute(
        path: RouteNames.backoffice,
        redirect: (_, __) =>
            RoleGuard.canOpenBackoffice() ? null : RouteNames.home,
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: RouteNames.mtnRecharge,
        builder: (_, __) => const MtnRechargeScreen(),
      ),
    ],
  );
}
