import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../providers/compliance_provider.dart';

class WalletInitScreen extends StatelessWidget {
  const WalletInitScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ComplianceProvider>(context);
    final limit = provider.compliance;

    return Scaffold(
      appBar: const SaamayaAppBar(title: "Régulation & Conformité"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Regulatory Card with smooth dark gradient
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Icon(Icons.gavel_rounded, color: AppColors.secondary, size: 28),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          limit.isKycVerified ? "KYC Vérifié" : "KYC Incomplet",
                          style: const TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Conformité Réglementaire BEAC",
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Réf: ${limit.beacReference}",
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Plafond Quotidien Utilisé",
                        style: TextStyle(color: Colors.white.withOpacity(0.8)),
                      ),
                      Text(
                        "${CurrencyFormatter.formatXAF(limit.currentDailyUsage)} / ${CurrencyFormatter.formatXAF(limit.maxDailyLimit)}",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: limit.usagePercentage,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      "${(limit.usagePercentage * 100).toStringAsFixed(1)}% Utilisé",
                      style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // BEAC Rules Card
            SaamayaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Règles CEMAC en vigueur (2026)",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  const SizedBox(height: 12),
                  _buildRuleRow(Icons.check_circle_outline, "Plafond de solde max de ${CurrencyFormatter.formatXAF(limit.maxBalance)}"),
                  _buildRuleRow(Icons.check_circle_outline, "Vérification d'identité obligatoire pour transactions > 50 000 XAF"),
                  _buildRuleRow(Icons.check_circle_outline, "Rapprochement quotidien automatique avec la Banque Centrale"),
                ],
              ),
            ),
            const SizedBox(height: 30),
            
            if (provider.isPerformingAudit) ...[
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(valueColor: AlwaysStoppedAnimation(AppColors.secondary)),
                    SizedBox(height: 12),
                    Text(
                      "Audit et Rapprochement BEAC en cours...",
                      style: TextStyle(color: AppColors.textGrey, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SaamayaButton(
                text: "Lancer le Rapprochement Quotidien",
                onPressed: () => provider.runDailyAudit(),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildRuleRow(IconData icon, String rule) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              rule,
              style: const TextStyle(fontSize: 14, color: AppColors.textGrey),
            ),
          ),
        ],
      ),
    );
  }
}
