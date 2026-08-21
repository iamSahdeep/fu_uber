import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class B4HomeScreen extends StatefulWidget {
  const B4HomeScreen({Key? key}) : super(key: key);

  @override
  State<B4HomeScreen> createState() => _B4HomeScreenState();
}

class _B4HomeScreenState extends State<B4HomeScreen> {
  String _selectedCategory = 'Bendskin (Moto)';
  double _packageWeight = 1.0;
  String _statusMessage = '';

  final List<String> _categories = [
    'Bendskin (Moto)',
    'Cargo Léger',
    'Fret Routier',
  ];

  double get estimatedPrice {
    double base = 500.0;
    if (_selectedCategory == 'Cargo Léger') base = 2500.0;
    if (_selectedCategory == 'Fret Routier') base = 15000.0;
    return base + (_packageWeight * 150.0);
  }

  void _bookCargo() {
    setState(() {
      _statusMessage = "Demande cargo transmise à l'agence la plus proche !";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Saamaya Cargo & Bendskin"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.secondary, Color(0xFFEA580C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Expédition Express CEMAC",
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Envoyez vos colis en toute sécurité en moto-taxi (bendskin) ou camions de fret.",
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              "Type d'Expédition",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            
            Row(
              children: _categories.map((cat) {
                final isSelected = _selectedCategory == cat;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            
            SaamayaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Poids du Colis (kg)",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: _packageWeight,
                          min: 0.5,
                          max: 50.0,
                          divisions: 99,
                          activeColor: AppColors.secondary,
                          inactiveColor: Colors.grey.shade300,
                          onChanged: (val) => setState(() => _packageWeight = val),
                        ),
                      ),
                      Text(
                        "${_packageWeight.toStringAsFixed(1)} kg",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Estimated price card
            SaamayaCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Prix Estimé",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
                  ),
                  Text(
                    CurrencyFormatter.formatXAF(estimatedPrice),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            if (_statusMessage.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.success),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            
            SaamayaButton(
              text: "Réserver l'Expédition",
              onPressed: _bookCargo,
            ),
          ],
        ),
      ),
    );
  }
}
