// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/screens/passenger_form_screen.dart
// Écran de réservation & saisie des voyageurs (Contrat B1 v1.0 §2)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../providers/ticket_provider.dart';
import '../../data/models/passenger_model.dart';
import 'active_ticket_screen.dart';

class PassengerFormScreen extends StatefulWidget {
  static const route = '/tickets/book';
  const PassengerFormScreen({Key? key}) : super(key: key);

  @override
  State<PassengerFormScreen> createState() => _PassengerFormScreenState();
}

class _PassengerFormScreenState extends State<PassengerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _firstNameCtrls = [];
  final List<TextEditingController> _lastNameCtrls = [];
  final List<TextEditingController> _phoneCtrls = [];
  final List<TextEditingController> _idCardCtrls = [];

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<TicketProvider>(context, listen: false);
    _syncControllers(provider.passengers);
  }

  void _syncControllers(List<PassengerModel> list) {
    // Adapter les contrôleurs au nombre de voyageurs
    while (_firstNameCtrls.length < list.length) {
      final p = list[_firstNameCtrls.length];
      _firstNameCtrls.add(TextEditingController(text: p.firstName));
      _lastNameCtrls.add(TextEditingController(text: p.lastName));
      _phoneCtrls.add(TextEditingController(text: p.phone));
      _idCardCtrls.add(TextEditingController(text: p.idCardNumber ?? ''));
    }
    while (_firstNameCtrls.length > list.length) {
      _firstNameCtrls.removeLast().dispose();
      _lastNameCtrls.removeLast().dispose();
      _phoneCtrls.removeLast().dispose();
      _idCardCtrls.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final c in _firstNameCtrls) c.dispose();
    for (final c in _lastNameCtrls) c.dispose();
    for (final c in _phoneCtrls) c.dispose();
    for (final c in _idCardCtrls) c.dispose();
    super.dispose();
  }

  void _updatePassengerInProvider(int i) {
    final provider = Provider.of<TicketProvider>(context, listen: false);
    provider.updatePassenger(
      i,
      PassengerModel(
        firstName: _firstNameCtrls[i].text.trim(),
        lastName: _lastNameCtrls[i].text.trim(),
        phone: _phoneCtrls[i].text.trim(),
        idCardNumber: _idCardCtrls[i].text.trim(),
      ),
    );
  }

  Future<void> _submitBooking() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final provider = Provider.of<TicketProvider>(context, listen: false);

    // Mettre à jour les voyageurs dans le provider
    for (int i = 0; i < provider.passengers.length; i++) {
      _updatePassengerInProvider(i);
    }

    final success = await provider.bookTicket();

    if (!mounted) return;

    if (success && provider.activeTicket != null) {
      // Succès 201 -> Ouvrir immédiatement l'écran "Billet Actif" (Contrat v1 §2)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveTicketScreen(ticket: provider.activeTicket!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TicketProvider>(context);
    final trip = provider.selectedTrip;

    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Réservation')),
        body: const Center(child: Text('Aucun voyage sélectionné.')),
      );
    }

    _syncControllers(provider.passengers);

    final totalAmount = provider.calculatedTotalAmount;
    final isLoading = provider.state == TicketState.booking;
    final isInsufficientFunds = provider.errorCode == 'WALLET_INSUFFICIENT_FUNDS';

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
          'Passagers & Règlement',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Carte Récapitulatif Voyage ───────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          trip.operator.name,
                          style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            trip.mode,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${trip.originCode} ➔ ${trip.destCode}',
                          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${CurrencyFormatter.formatXAF(trip.price.toDouble())} / pers.',
                          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Liste des voyageurs ─────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Voyageurs (${provider.passengers.length})',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: () => provider.addPassenger(),
                    icon: const Icon(Icons.person_add_rounded, color: AppColors.secondary, size: 18),
                    label: const Text('Ajouter', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              ...List.generate(provider.passengers.length, (index) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Passager ${index + 1}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          if (provider.passengers.length > 1)
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
                              onPressed: () => provider.removePassenger(index),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _InputField(
                              controller: _firstNameCtrls[index],
                              label: 'Prénom',
                              validator: (v) => v!.trim().isEmpty ? 'Requis' : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _InputField(
                              controller: _lastNameCtrls[index],
                              label: 'Nom',
                              validator: (v) => v!.trim().isEmpty ? 'Requis' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _InputField(
                        controller: _phoneCtrls[index],
                        label: 'Téléphone SMS',
                        hint: '+237699999999',
                        keyboardType: TextInputType.phone,
                        validator: (v) => v!.trim().isEmpty ? 'Requis' : null,
                      ),
                      const SizedBox(height: 12),
                      _InputField(
                        controller: _idCardCtrls[index],
                        label: 'N° CNI / Passeport (optionnel)',
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 16),

              // ── Bannières d'erreur ─────────────────────────────
              if (provider.state == TicketState.error && provider.errorMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.red.shade900.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.shade700),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              provider.errorMessage,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      if (isInsufficientFunds) ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pushNamed(context, '/wallet/recharge/mtn'),
                          icon: const Icon(Icons.account_balance_wallet_rounded, size: 18),
                          label: const Text('Recharger mon Wallet MTN/Orange'),
                        ),
                      ],
                    ],
                  ),
                ),

              // ── Total et Débit Wallet ─────────────────────────
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Montant total à régler', style: TextStyle(color: Colors.white70, fontSize: 15)),
                        Text(
                          CurrencyFormatter.formatXAF(totalAmount.toDouble()),
                          style: const TextStyle(color: AppColors.secondary, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.lock_outline_rounded, color: Colors.white38, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Débit immédiat depuis votre portefeuille Saamaya Wallet. Transaction sécurisée avec clé d\'idempotence unique.',
                            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Bouton de confirmation ─────────────────────────
              GestureDetector(
                onTap: isLoading ? null : _submitBooking,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.secondary, Color(0xFFEA580C)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.secondary.withOpacity(0.4),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                          )
                        : const Text(
                            'Confirmer & Régler mon billet',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _InputField({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 12),
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.secondary)),
        errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 11),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      ),
    );
  }
}
