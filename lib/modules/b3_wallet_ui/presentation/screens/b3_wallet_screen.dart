import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/router/route_names.dart';
import '../../../b2_taxi/data/repositories/taxi_service.dart';

class B3WalletScreen extends StatefulWidget {
  const B3WalletScreen({Key? key}) : super(key: key);

  @override
  State<B3WalletScreen> createState() => _B3WalletScreenState();
}

class _B3WalletScreenState extends State<B3WalletScreen> {
  double _balance = 0.0;
  bool _isLoading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadWalletBalance();
  }

  Future<void> _loadWalletBalance() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final res = await TaxiService.instance.getWalletBalance();
      final data = res['data'] ?? res;
      final bal = double.tryParse(data['balance']?.toString() ?? '') ?? 0.0;
      if (mounted) {
        setState(() {
          _balance = bal;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Impossible de charger le solde';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _depositMomo() async {
    final success = await context.push<bool>(RouteNames.mtnRecharge);
    if (success == true) {
      await _loadWalletBalance();
    }
  }

  void _withdrawOrange() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Retrait Orange Money disponible prochainement."),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Mon Portefeuille Saamaya"),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Balance Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Solde Disponible (XAF)",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      if (!_isLoading)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.refresh, color: Colors.white60, size: 18),
                          onPressed: _loadWalletBalance,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_isLoading)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: AppColors.secondary,
                        strokeWidth: 2.5,
                      ),
                    )
                  else if (_error.isNotEmpty)
                    Row(
                      children: [
                        Text(
                          _error,
                          style: const TextStyle(color: AppColors.error, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _loadWalletBalance,
                          child: const Text(
                            "Réessayer",
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        )
                      ],
                    )
                  else
                    Text(
                      CurrencyFormatter.formatXAF(_balance),
                      style: const TextStyle(
                        color: AppColors.secondary,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.security, color: AppColors.success, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        "Compte Régulé par la BEAC",
                        style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              "Recharger & Retirer",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text("Déposer MoMo", style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: _depositMomo,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    icon: const Icon(Icons.remove, color: Colors.white),
                    label: const Text("Retirer Orange", style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: _withdrawOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text(
              "Historique des Transactions",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
            const SizedBox(height: 12),

            SaamayaCard(
              child: Column(
                children: [
                  _buildTransactionRow("Recharge Mobile Money", "+ 5 000 XAF", "Aujourd'hui", AppColors.success),
                  const Divider(),
                  _buildTransactionRow("Retrait Orange Money", "- 5 000 XAF", "Hier", AppColors.error),
                  const Divider(),
                  _buildTransactionRow("Paiement Course Taxi", "- 1 500 XAF", "29 Mai 2026", AppColors.error),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionRow(String title, String amount, String date, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
              ),
            ],
          ),
          Text(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
