import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/widgets/saamaya_text_field.dart';
import '../../../../core/theme/app_colors.dart';

class UssdMenuScreen extends StatefulWidget {
  const UssdMenuScreen({Key? key}) : super(key: key);

  @override
  State<UssdMenuScreen> createState() => _UssdMenuScreenState();
}

class _UssdMenuScreenState extends State<UssdMenuScreen> {
  final TextEditingController _ussdCodeController = TextEditingController(text: "#237*247#");
  bool _isMenuOpen = false;
  String _currentMenuText = "";
  final TextEditingController _choiceController = TextEditingController();

  final List<String> _menuHistory = [];

  void _dialUssd() {
    if (_ussdCodeController.text == "#237*247#") {
      setState(() {
        _isMenuOpen = true;
        _currentMenuText = 
          "--- Ocity USSD ---\n"
          "1. Mon Solde Wallet BEAC\n"
          "2. Réserver un Bendskin\n"
          "3. Acheter Billet de Bus\n"
          "4. Statut Services DevOps\n"
          "5. Aide / Support client";
        _menuHistory.clear();
        _menuHistory.add(_currentMenuText);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Code USSD invalide. Composez #237*247#")),
      );
    }
  }

  void _submitChoice() {
    final choice = _choiceController.text.trim();
    _choiceController.clear();

    if (choice.isEmpty) return;

    setState(() {
      if (choice == "1") {
        _currentMenuText = "Votre solde Ocity BEAC est de: 45 000 XAF.\nNuméro de référence: BEAC-SAAMAYA-98274-2026.\n\n0. Retour";
      } else if (choice == "2") {
        _currentMenuText = "Sélectionnez votre type cargo:\n1. Bendskin (Moto)\n2. Fret Routier\n\n0. Retour";
      } else if (choice == "3") {
        _currentMenuText = "Destinations:\n1. Douala - Yaoundé (8 000 XAF)\n2. Libreville - Oyem (12 000 XAF)\n\n0. Retour";
      } else if (choice == "4") {
        _currentMenuText = "Tous les systèmes Ocity CEMAC sont en ligne (Opérationnel).\n\n0. Retour";
      } else if (choice == "5") {
        _currentMenuText = "Contactez le support central au +237 670 11 22 33 ou rejoignez-nous sur WhatsApp.\n\n0. Retour";
      } else if (choice == "0") {
        _dialUssd();
        return;
      } else {
        _currentMenuText = "Option invalide. Veuillez réessayer.\n\n0. Retour";
      }
      _menuHistory.add(_currentMenuText);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Simulateur USSD #237*247#"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Portail Hors-Ligne USSD",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Simulez l'accès sans connexion internet à vos billets de transport, transactions de portefeuille BEAC, et réservations via le réseau GSM local.",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (!_isMenuOpen) ...[
              SaamayaCard(
                child: Column(
                  children: [
                    SaamayaTextField(
                      labelText: "Composer le code USSD",
                      controller: _ussdCodeController,
                    ),
                    const SizedBox(height: 16),
                    SaamayaButton(
                      text: "Composer le code",
                      onPressed: _dialUssd,
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Simulated USSD Dialog Terminal Layout
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.secondary, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "TERMINAL GSM",
                      style: TextStyle(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _currentMenuText,
                      style: const TextStyle(color: Colors.greenAccent, fontSize: 14, fontFamily: 'monospace', height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Colors.white24),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _choiceController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: "Saisir votre choix...",
                              hintStyle: TextStyle(color: Colors.white30),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _submitChoice(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send, color: AppColors.secondary),
                          onPressed: _submitChoice,
                        )
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isMenuOpen = false;
                  });
                },
                child: const Text("Fermer le menu USSD", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
