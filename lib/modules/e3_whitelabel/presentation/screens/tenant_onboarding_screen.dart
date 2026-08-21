import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_text_field.dart';
import '../../../../core/theme/app_colors.dart';

class TenantOnboardingScreen extends StatefulWidget {
  const TenantOnboardingScreen({Key? key}) : super(key: key);

  @override
  State<TenantOnboardingScreen> createState() => _TenantOnboardingScreenState();
}

class _TenantOnboardingScreenState extends State<TenantOnboardingScreen> {
  final TextEditingController _tenantNameController = TextEditingController();
  final TextEditingController _subdomainController = TextEditingController();
  String _selectedRegion = 'Cameroun';
  bool _isConfiguring = false;

  void _configureTenant() async {
    if (_tenantNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez saisir le nom du partenaire SaaS")),
      );
      return;
    }
    setState(() {
      _isConfiguring = true;
    });
    await Future.delayed(const Duration(seconds: 3));
    setState(() {
      _isConfiguring = false;
    });
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Configuration Whitelabel Prête !"),
        content: Text(
          "Le sous-domaine ${_subdomainController.text.toLowerCase()}.ocity.com a été provisionné "
          "et configuré pour la région $_selectedRegion. Vos couleurs et logos personnalisés sont désormais actifs.",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text("Terminer"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Partenaire Whitelabel SaaS"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Déployer Ocity en Marque Blanche",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Créez votre propre version de transport urbain en marque blanche sous 5 minutes pour votre agence, ville ou institution.",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              "Détails du Partenaire",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            
            SaamayaCard(
              child: Column(
                children: [
                  SaamayaTextField(
                    labelText: "Nom de l'Entreprise / Agence",
                    controller: _tenantNameController,
                  ),
                  const SizedBox(height: 12),
                  SaamayaTextField(
                    labelText: "Sous-domaine souhaité",
                    controller: _subdomainController,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedRegion,
                    decoration: const InputDecoration(
                      labelText: "Région Principale CEMAC",
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: "Cameroun", child: Text("Cameroun (XAF)")),
                      DropdownMenuItem(value: "Gabon", child: Text("Gabon (XAF)")),
                      DropdownMenuItem(value: "Congo", child: Text("Congo (XAF)")),
                      DropdownMenuItem(value: "Tchad", child: Text("Tchad (XAF)")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedRegion = val;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            if (_isConfiguring) ...[
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(AppColors.secondary)),
                    SizedBox(height: 12),
                    Text(
                      "Création des conteneurs isolés SaaS & Rapprochement BEAC...",
                      style: TextStyle(color: AppColors.textGrey, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SaamayaButton(
                text: "Déployer mon Application",
                onPressed: _configureTenant,
              ),
            ]
          ],
        ),
      ),
    );
  }
}
