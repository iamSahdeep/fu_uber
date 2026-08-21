import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/theme/app_colors.dart';

class B5AccountScreen extends StatefulWidget {
  const B5AccountScreen({Key? key}) : super(key: key);

  @override
  State<B5AccountScreen> createState() => _B5AccountScreenState();
}

class _B5AccountScreenState extends State<B5AccountScreen> {
  int _loyaltyPoints = 450;
  bool _accountDeleted = false;

  void _claimReward() {
    if (_loyaltyPoints >= 100) {
      setState(() {
        _loyaltyPoints -= 100;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Récompense réclamée avec succès ! -100 Points"),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _requestCnpdDeletion() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Suppression de compte (CNPD)"),
        content: const Text(
          "Conformément à la réglementation de protection des données personnelles (CNPD CEMAC), "
          "toutes vos données de géolocalisation, transactions et profils seront définitivement supprimées "
          "sous 48 heures. Cette action est irréversible.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _accountDeleted = true;
              });
            },
            child: const Text("Confirmer la suppression"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_accountDeleted) {
      return Scaffold(
        appBar: const SaamayaAppBar(title: "Mon Compte"),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.delete_forever, color: AppColors.error, size: 64),
              const SizedBox(height: 16),
              const Text(
                "Demande de Suppression Enregistrée",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              const Text(
                "Votre compte et l'ensemble de vos données associées sont en cours de purge conformément aux règles de la CNPD. L'application va se fermer.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGrey),
              ),
              const SizedBox(height: 40),
              SaamayaButton(
                text: "Quitter",
                onPressed: () {},
              )
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: const SaamayaAppBar(title: "Mon Fidélité & Confiance"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Loyalty Points Banner Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    "Vos Points Ocity Club",
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "$_loyaltyPoints PTS",
                    style: const TextStyle(
                      color: AppColors.secondary,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Statut: Membre Gold CEMAC",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              "Avantages Disponibles",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            
            SaamayaCard(
              child: Column(
                children: [
                  _buildBenefitRow("Course Taxi Gratuite (10km)", "100 Points"),
                  const Divider(),
                  _buildBenefitRow("Ticket de Bus Interurbain -15%", "150 Points"),
                  const Divider(),
                  _buildBenefitRow("Recharge Portefeuille +1000 XAF", "200 Points"),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            SaamayaButton(
              text: "Échanger 100 Points contre Course",
              onPressed: _loyaltyPoints >= 100 ? _claimReward : null,
            ),
            const SizedBox(height: 40),
            
            // Security/Privacy section
            const Text(
              "Protection des Données (CNPD CEMAC)",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            
            SaamayaCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Vos données sont protégées conformément à la législation sur la protection de la vie privée.",
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    ),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text("Supprimer Définitivement mon Compte"),
                    onPressed: _requestCnpdDeletion,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitRow(String title, String price) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              price,
              style: const TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          )
        ],
      ),
    );
  }
}
