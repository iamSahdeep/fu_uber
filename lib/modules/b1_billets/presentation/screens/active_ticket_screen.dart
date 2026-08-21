// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/screens/active_ticket_screen.dart
// Écran "Billet Actif" — Affiche le QR code et les détails du billet
// (Contrat B1 v1.0 §2 & §4)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/ticket_model.dart';
import '../widgets/saamaya_qr_widget.dart';

class ActiveTicketScreen extends StatelessWidget {
  static const route = '/tickets/active';
  final TicketModel ticket;

  const ActiveTicketScreen({Key? key, required this.ticket}) : super(key: key);

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} à ${dt.hour.toString().padLeft(2, '0')}h${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final trip = ticket.trip;
    final isUsed = ticket.isUsed;
    final isCancelled = ticket.isCancelled;

    Color statusColor = AppColors.success;
    String statusText = 'BILLET ACTIF';
    if (isUsed) {
      statusColor = Colors.grey;
      statusText = 'BILLET DÉJÀ EMBARQUÉ (UTILISÉ)';
    } else if (isCancelled) {
      statusColor = Colors.redAccent;
      statusText = 'BILLET ANNULÉ';
    }

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mon Billet Interurbain',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          children: [
            // ── Billet Style Ticket Physical Stub ───────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // En-tête statut
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(24),
                        topRight: Radius.circular(24),
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isUsed ? Icons.check_circle_outline : (isCancelled ? Icons.cancel_outlined : Icons.verified_rounded),
                            color: statusColor,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Trajet & Opérateur
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  trip != null ? '${trip.originCode} ➔ ${trip.destCode}' : 'Départ ➔ Arrivée',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  trip != null ? trip.operator.name : 'Saamaya Transport',
                                  style: const TextStyle(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.directions_bus_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // ── QR Code ──────────────────────────────────
                        Opacity(
                          opacity: isUsed ? 0.4 : 1.0,
                          child: SaamayaQrWidget(
                            data: ticket.saamayaQrCode,
                            size: 220,
                            title: 'Scannez à l\'embarquement',
                          ),
                        ),

                        if (isUsed) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Ce QR Code a déjà été scanné et validé.',
                            style: TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // Découpe pointillée style ticket
                        Row(
                          children: List.generate(
                            30,
                            (_) => Expanded(
                              child: Container(
                                height: 1.5,
                                color: Colors.grey.shade300,
                                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ── Détails Voyageurs & Paiement ─────────────
                        _TicketRow(
                          label: 'Référence',
                          value: ticket.paymentRef.isNotEmpty ? ticket.paymentRef : ticket.id.substring(0, 8),
                          valueStyle: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                        const SizedBox(height: 10),
                        _TicketRow(
                          label: 'Départ prévu',
                          value: _formatDate(ticket.expiresAt),
                        ),
                        const SizedBox(height: 10),
                        _TicketRow(
                          label: 'Voyageur(s)',
                          value: ticket.passengers.map((p) => p.fullName).join(', '),
                        ),
                        const SizedBox(height: 10),
                        _TicketRow(
                          label: 'Montant réglé',
                          value: CurrencyFormatter.formatXAF(ticket.totalAmount.toDouble()),
                          valueStyle: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.secondary,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Notice sécurité
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.shield_outlined, color: Colors.white38, size: 16),
                const SizedBox(width: 8),
                Text(
                  'QR Code signé infalsifiable par Saamaya Gate System',
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                ),
              ],
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;

  const _TicketRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: valueStyle ?? const TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
