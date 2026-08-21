import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/theme/app_colors.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({Key? key}) : super(key: key);

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final Map<String, String> _statuses = {
    "Portail USSD (#237*247#)": "Opérationnel",
    "API Gateway Central": "Opérationnel",
    "Base de Données CEMAC": "Opérationnel",
    "Service de Cartographie": "Opérationnel",
    "Passerelle SMS & OTP": "Opérationnel",
  };

  bool _isChecking = false;

  void _runDiagnostics() async {
    setState(() {
      _isChecking = true;
    });
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _isChecking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "DevOps & Diagnostics"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.speed_rounded, color: AppColors.secondary, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    "État Global des Services",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Ocity - Zone CEMAC",
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, color: AppColors.success, size: 16),
                        SizedBox(width: 8),
                        Text(
                          "Tous les systèmes fonctionnent",
                          style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              "Statut des Services Individuels",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),
            ..._statuses.entries.map((e) => _buildServiceRow(e.key, e.value)).toList(),
            const SizedBox(height: 40),
            if (_isChecking) ...[
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(AppColors.secondary)),
                    SizedBox(height: 12),
                    Text(
                      "Analyse de la latence réseau en cours...",
                      style: TextStyle(color: AppColors.textGrey, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SaamayaButton(
                text: "Lancer un Diagnostic Réseau",
                onPressed: _runDiagnostics,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildServiceRow(String name, String status) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.primary),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  status,
                  style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
