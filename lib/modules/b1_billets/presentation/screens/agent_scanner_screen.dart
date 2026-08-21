// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/screens/agent_scanner_screen.dart
// Scanner de contrôle QR pour Agents / Opérateurs (Contrat B1 v1.0 §3)
// POST /tickets/validate-qr
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/ticket_provider.dart';

class AgentScannerScreen extends StatefulWidget {
  static const route = '/tickets/agent-scanner';
  const AgentScannerScreen({Key? key}) : super(key: key);

  @override
  State<AgentScannerScreen> createState() => _AgentScannerScreenState();
}

class _AgentScannerScreenState extends State<AgentScannerScreen> {
  final _qrInputCtrl = TextEditingController();

  @override
  void dispose() {
    _qrInputCtrl.dispose();
    super.dispose();
  }

  void _validateQr(String code) {
    if (code.trim().isEmpty) return;
    final provider = Provider.of<TicketProvider>(context, listen: false);
    provider.validateAgentQr(code.trim());
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TicketProvider>(context);
    final isValidating = provider.state == TicketState.validatingQr;
    final result = provider.lastQrValidation;

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Contrôle Embarquement Agent',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Badge de rôle Habilité ─────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.secondary.withOpacity(0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.badge_rounded, color: AppColors.secondary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Mode Agent / Opérateur — Scan officiel Saamaya Gate',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Viseur de Scan QR ──────────────────────────────
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.secondary, width: 2),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.secondary,
                    size: 80,
                  ),
                  Positioned(
                    bottom: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Pointez la caméra ou saisissez le QR ci-dessous',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Champ de saisie / Simulation Scanner ──────────
            TextField(
              controller: _qrInputCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Code QR ou Identifiant Billet',
                hintText: 'Collez la chaîne saamayaQrCode',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13),
                labelStyle: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                prefixIcon: const Icon(Icons.qr_code_rounded, color: Colors.white54, size: 20),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send_rounded, color: AppColors.secondary),
                  onPressed: () => _validateQr(_qrInputCtrl.text),
                ),
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.secondary)),
              ),
              onSubmitted: _validateQr,
            ),

            const SizedBox(height: 16),

            GestureDetector(
              onTap: isValidating ? null : () => _validateQr(_qrInputCtrl.text),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, Color(0xFFEA580C)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: isValidating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          'Valider le Billet',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── Résultat de validation (VERT si 200, ROUGE si Erreur) ──────
            if (result != null) ...[
              if (result.isSuccess) ...[
                // RESULTAT VERT — EMBARQUEMENT AUTORISÉ
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF10B981), width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ACCÈS AUTORISÉ — BILLET VALIDÉ !',
                              style: TextStyle(
                                color: Color(0xFF10B981),
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        result.message,
                        style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 14),
                      ),
                      const Divider(color: Colors.white24, height: 24),
                      if (result.passenger != null) ...[
                        Text(
                          'Voyageur principal : ${result.passenger!.fullName}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          'Téléphone : ${result.passenger!.phone}',
                          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                        ),
                      ],
                      if (result.passengersList.length > 1) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Accompagnateurs (${result.passengersList.length}) :',
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        ...result.passengersList.map((p) => Text('• ${p.fullName} (${p.phone})', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12))),
                      ],
                      if (result.trip != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${result.trip!.origin} ➔ ${result.trip!.destination}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Text(
                                result.trip!.operator,
                                style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // RESULTAT ROUGE — REFUS D'EMBARQUEMENT
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade900.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.redAccent, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'REFUS D\'EMBARQUEMENT',
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        result.message,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      if (result.errorCode != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Code motif : ${result.errorCode}',
                          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              Center(
                child: TextButton.icon(
                  onPressed: () {
                    _qrInputCtrl.clear();
                    provider.resetQrValidation();
                  },
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
                  label: const Text('Scanner un autre billet', style: TextStyle(color: Colors.white70)),
                ),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
