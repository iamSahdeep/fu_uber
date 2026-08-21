import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends StatelessWidget {
  static const route = "/profile";

  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final profile = Provider.of<ProfileProvider>(context);

    return Scaffold(
      appBar: const SaamayaAppBar(title: "Mon Profil Saamaya"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: AppColors.secondary,
                    backgroundImage: profile.photoUrl.isNotEmpty
                        ? NetworkImage(profile.photoUrl)
                        : null,
                    child: profile.photoUrl.isEmpty
                        ? const Icon(Icons.person, size: 60, color: Colors.white)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              profile.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 6),
            Text(
              profile.phone,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.secondary, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 30),

            const Text(
              "Informations Personnelles",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            SaamayaCard(
              child: Column(
                children: [
                  _buildProfileField(Icons.email, "E-mail", profile.email),
                  const Divider(),
                  _buildProfileField(Icons.phone_iphone, "Téléphone", profile.phone),
                  const Divider(),
                  _buildProfileField(Icons.location_on, "Région", "CEMAC - Cameroun"),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              "Préférences",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            SaamayaCard(
              child: Column(
                children: [
                  _buildPreferenceRow(Icons.language, "Langue par défaut", "Français"),
                  const Divider(),
                  _buildPreferenceRow(Icons.currency_exchange, "Devise préférée", "FCFA (XAF)"),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileField(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.secondary, size: 22),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildPreferenceRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 14),
              Text(
                label,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(color: AppColors.textGrey, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
