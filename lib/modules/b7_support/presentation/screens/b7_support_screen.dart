import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_text_field.dart';
import '../../../../core/theme/app_colors.dart';

class B7SupportScreen extends StatefulWidget {
  const B7SupportScreen({Key? key}) : super(key: key);

  @override
  State<B7SupportScreen> createState() => _B7SupportScreenState();
}

class _B7SupportScreenState extends State<B7SupportScreen> {
  final TextEditingController _ticketMessageController = TextEditingController();
  bool _ticketSubmitted = false;

  final List<Map<String, String>> _faqs = [
    {
      "question": "Comment recharger mon portefeuille Ocity ?",
      "answer": "Vous pouvez recharger votre portefeuille instantanément via Mobile Money (MTN MoMo ou Orange Money) directement depuis l'onglet 'Mon Portefeuille' ou en composant le code USSD hors-ligne."
    },
    {
      "question": "Comment valider mon ticket de train/bus ?",
      "answer": "Présentez simplement le QR Code de votre billet numérique généré dans l'application au contrôleur de la gare lors de l'embarquement."
    },
    {
      "question": "Quelles villes de la zone CEMAC sont couvertes ?",
      "answer": "Ocity couvre actuellement 14 villes majeures à travers le Cameroun, le Gabon, le Congo, la RCA, le Tchad et la Guinée Équatoriale."
    }
  ];

  void _submitTicket() {
    if (_ticketMessageController.text.isEmpty) return;
    setState(() {
      _ticketSubmitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Assistance & FAQ"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banner Card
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
                    "Une question ? Nous sommes là !",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Notre équipe support client est disponible 24h/7j pour vous assister partout dans la zone CEMAC.",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              "Foire Aux Questions (FAQ)",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            ..._faqs.map((faq) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              child: SaamayaCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ExpansionTile(
                  title: Text(
                    faq["question"]!,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 14),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text(
                        faq["answer"]!,
                        style: const TextStyle(color: AppColors.textGrey, fontSize: 13, height: 1.4),
                      ),
                    )
                  ],
                ),
              ),
            )).toList(),
            const SizedBox(height: 24),

            const Text(
              "Ouvrir un Ticket d'Assistance",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            if (_ticketSubmitted) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.success),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.success),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Votre ticket a été créé ! Un conseiller vous contactera sous peu par e-mail ou SMS.",
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SaamayaCard(
                child: Column(
                  children: [
                    SaamayaTextField(
                      labelText: "Décrivez votre problème...",
                      controller: _ticketMessageController,
                    ),
                    const SizedBox(height: 16),
                    SaamayaButton(
                      text: "Envoyer le ticket",
                      onPressed: _submitTicket,
                    ),
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
