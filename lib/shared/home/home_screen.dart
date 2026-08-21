import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../modules/f1_auth/presentation/providers/profile_provider.dart';
import '../../modules/f1_auth/presentation/screens/profile_screen.dart';
import '../../modules/b2_taxi/presentation/screens/b2_home_screen.dart';
import '../../modules/b1_billets/presentation/screens/b1_home_screen.dart';
import '../../modules/b3_wallet_ui/presentation/screens/b3_wallet_screen.dart';
import '../../modules/b4_cargo/presentation/screens/b4_home_screen.dart';
import '../../modules/f3_ussd/presentation/screens/ussd_menu_screen.dart';
import '../../modules/b6_gares/presentation/screens/b6_gares_screen.dart';
import '../../modules/e2_cars/presentation/screens/e2_cars_screen.dart';
import '../../modules/e3_whitelabel/presentation/screens/tenant_onboarding_screen.dart';
import '../../modules/f4_devops/presentation/screens/maintenance_screen.dart';
import '../../modules/b7_support/presentation/screens/b7_support_screen.dart';

class HomeScreen extends StatelessWidget {
  static const route = "/home";

  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final profile = Provider.of<ProfileProvider>(context);

    final List<Map<String, dynamic>> menuItems = [
      {
        "title": "Nagho Taxi",
        "desc": "Réserver une course",
        "icon": Icons.local_taxi_rounded,
        "color": AppColors.secondary,
        "screen": const B2HomeScreen(),
      },
      {
        "title": "Billetterie",
        "desc": "Train & Bus interurbain",
        "icon": Icons.directions_bus_rounded,
        "color": AppColors.primary,
        "screen": const B1HomeScreen(),
      },
      {
        "title": "Portefeuille",
        "desc": "Momo, Orange & BEAC",
        "icon": Icons.account_balance_wallet_rounded,
        "color": AppColors.success,
        "screen": const B3WalletScreen(),
      },
      {
        "title": "Cargo & Bendskin",
        "desc": "Expédition de colis",
        "icon": Icons.local_shipping_rounded,
        "color": Colors.purple,
        "screen": const B4HomeScreen(),
      },
      {
        "title": "Simulateur USSD",
        "desc": "GSM Hors-ligne #237*",
        "icon": Icons.dialpad_rounded,
        "color": Colors.teal,
        "screen": const UssdMenuScreen(),
      },
      {
        "title": "Gares CEMAC",
        "desc": "14 Stations de transit",
        "icon": Icons.store_mall_directory_rounded,
        "color": Colors.blueGrey,
        "screen": const B6GaresScreen(),
      },
      {
        "title": "Location Voitures",
        "desc": "Véhicules de prestige",
        "icon": Icons.car_rental_rounded,
        "color": Colors.brown,
        "screen": const E2CarsScreen(),
      },
      {
        "title": "Whitelabel SaaS",
        "desc": "Déploiement marque blanche",
        "icon": Icons.business_rounded,
        "color": Colors.indigo,
        "screen": const TenantOnboardingScreen(),
      },
      {
        "title": "DevOps Status",
        "desc": "Diagnostics & Latence",
        "icon": Icons.developer_mode_rounded,
        "color": AppColors.warning,
        "screen": const MaintenanceScreen(),
      },
      {
        "title": "FAQ & Support",
        "desc": "Assistance CEMAC 24/7",
        "icon": Icons.support_agent_rounded,
        "color": AppColors.error,
        "screen": const B7SupportScreen(),
      },
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Welcome Header Section
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "OCITY • 2026",
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Salut, ${profile.name.split(' ')[0]} 👋",
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: AppColors.textGrey),
                          SizedBox(width: 4),
                          Text(
                            "Douala, Cameroun (Zone CEMAC)",
                            style: TextStyle(fontSize: 12, color: AppColors.textGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfileScreen()),
                      );
                    },
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.secondary,
                      backgroundImage: profile.photoUrl.isNotEmpty
                          ? NetworkImage(profile.photoUrl)
                          : null,
                      child: profile.photoUrl.isEmpty
                          ? const Icon(Icons.person, color: Colors.white)
                          : null,
                    ),
                  ),
                ],
              ),
            ),

            // Suspended banner for drivers if applicable
            if (profile.currentProfile?.isSuspended == true)
              Padding(
                padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 16.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.error, Color(0xFF991B1B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Compte Chauffeur Suspendu",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Jusqu'au : ${profile.currentProfile?.driverProfile?.suspendedUntil ?? ''}",
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Quick Stats Banner Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, Color(0xFF1E293B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Portefeuille BEAC", style: TextStyle(color: Colors.white70, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            CurrencyFormatter.formatXAF(profile.currentProfile?.wallet.balance ?? 0.0),
                            style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.currentProfile?.isDriver == true ? "Véhicule Chauffeur" : "Fidélité Club",
                            style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.currentProfile?.isDriver == true
                                ? (profile.currentProfile?.driverProfile?.vehiclePlate ?? '')
                                : "450 Points Gold",
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Services Grid Heading
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                "Nos Services Modulaires",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),

            // Services Grid
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final item = menuItems[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => item["screen"] as Widget),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade100, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: (item["color"] as Color).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(item["icon"] as IconData, color: item["color"] as Color, size: 20),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            item["title"] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item["desc"] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
