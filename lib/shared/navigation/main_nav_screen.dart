import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../home/home_screen.dart';
import '../../modules/b2_taxi/presentation/screens/b2_home_screen.dart';
import '../../modules/b3_wallet_ui/presentation/screens/b3_wallet_screen.dart';
import '../../modules/f1_auth/presentation/screens/profile_screen.dart';
import '../../modules/f1_auth/presentation/providers/profile_provider.dart';

class MainNavScreen extends StatefulWidget {
  static const route = "/mainNav";

  const MainNavScreen({Key? key}) : super(key: key);

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;
  late final List<Widget?> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const HomeScreen(),
      null,
      null,
      null,
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProfileProvider>(context, listen: false).loadProfile();
    });
  }

  Widget _screenForIndex(int index) {
    return _screens[index] ??= switch (index) {
      1 => const B2HomeScreen(),
      2 => const B3WalletScreen(),
      3 => const ProfileScreen(),
      _ => const HomeScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    _screenForIndex(_currentIndex);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens
            .map((screen) => screen ?? const SizedBox.shrink())
            .toList(growable: false),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.secondary,
          unselectedItemColor: AppColors.textGrey,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          unselectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          backgroundColor: Colors.white,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              activeIcon: Icon(Icons.home_rounded, color: AppColors.secondary),
              label: "Accueil",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.local_taxi_rounded),
              activeIcon:
                  Icon(Icons.local_taxi_rounded, color: AppColors.secondary),
              label: "Nagho Taxi",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_rounded),
              activeIcon: Icon(Icons.account_balance_wallet_rounded,
                  color: AppColors.secondary),
              label: "Portefeuille",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              activeIcon:
                  Icon(Icons.person_rounded, color: AppColors.secondary),
              label: "Profil",
            ),
          ],
        ),
      ),
    );
  }
}
