import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'Core/theme/app_theme.dart';
import 'Core/router/app_router.dart';

// ── Legacy Core providers (préservés pour l'UI/ legacy) ──────────
import 'Core/auth/session_store.dart';
import 'Core/ProviderModels/PermissionHandlerModel.dart';
import 'Core/ProviderModels/NearbyDriversModel.dart';
import 'Core/ProviderModels/UserDetailsModel.dart';
import 'Core/ProviderModels/UINotifiersModel.dart';

// ── Modules B2-Taxi ───────────────────────────────────────────────
import 'modules/b2_taxi/presentation/providers/map_provider.dart';
import 'modules/b2_taxi/presentation/providers/ride_booked_provider.dart';
import 'modules/b2_taxi/presentation/providers/current_ride_creation_provider.dart';
import 'modules/b2_taxi/presentation/providers/ui_notifiers_provider.dart';

// ── Modules globaux ───────────────────────────────────────────────
import 'modules/f1_auth/presentation/providers/profile_provider.dart';
import 'modules/f1_auth/presentation/providers/auth_provider.dart';
import 'modules/f2_wallet_core/presentation/providers/compliance_provider.dart';
import 'modules/b1_billets/presentation/providers/ticket_provider.dart';

class SaamayaApp extends StatelessWidget {
  const SaamayaApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Session (singleton, réactif via ChangeNotifier) ───────
        ChangeNotifierProvider<SessionStore>.value(
          value: SessionStore.instance,
        ),

        // ── Legacy (conservés) ────────────────────────────────────
        ChangeNotifierProvider<PermissionHandlerModel>(
          create: (_) => PermissionHandlerModel(),
        ),
        ChangeNotifierProvider<NearbyDriversModel>(
          create: (_) => NearbyDriversModel(),
        ),
        ChangeNotifierProvider<UserDetailsModel>(
          create: (_) => UserDetailsModel(),
        ),
        ChangeNotifierProvider<UINotifiersModel>(
          create: (_) => UINotifiersModel(),
        ),

        // ── B2-Taxi (nouveaux providers connectés API réelle) ─────
        ChangeNotifierProvider<MapProvider>(
          create: (_) => MapProvider(),
        ),
        ChangeNotifierProxyProvider<MapProvider, RideBookedProvider>(
          create: (_) => RideBookedProvider(),
          update: (_, mapModel, rideBooked) {
            final rb = rideBooked ?? RideBookedProvider();
            rb.originLatLng      = mapModel.pickupPosition;
            rb.destinationLatLng = mapModel.destinationPosition;
            if (mapModel.bookingState == BookingState.matched &&
                mapModel.currentRideId != null &&
                mapModel.matchedDriver != null &&
                rb.rideId != mapModel.currentRideId) {
              rb.initRide(
                rideId: mapModel.currentRideId!,
                driver: mapModel.matchedDriver!,
                origin: mapModel.pickupPosition!,
                destination: mapModel.destinationPosition!,
                driverPosition: mapModel.matchedDriverLatLng ?? mapModel.pickupPosition!,
              );
            }
            return rb;
          },
        ),
        ChangeNotifierProvider<CurrentRideCreationProvider>(
          create: (_) => CurrentRideCreationProvider(),
        ),
        ChangeNotifierProvider<UINotifiersProvider>(
          create: (_) => UINotifiersProvider(),
        ),

        // ── Globaux ───────────────────────────────────────────────
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(),
        ),
        ChangeNotifierProvider<ComplianceProvider>(
          create: (_) => ComplianceProvider(),
        ),
        ChangeNotifierProvider<TicketProvider>(
          create: (_) => TicketProvider(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Ocity',
        theme:      AppTheme.lightTheme,
        darkTheme:  AppTheme.darkTheme,
        themeMode:  ThemeMode.light,
        routerConfig: AppRouter.router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
