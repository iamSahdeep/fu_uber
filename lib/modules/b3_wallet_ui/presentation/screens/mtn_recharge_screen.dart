// ════════════════════════════════════════════════════════════════════
// lib/modules/b3_wallet_ui/presentation/screens/mtn_recharge_screen.dart
//
// Écran Premium de Recharge MTN MoMo
// Intègre le flux API réel avec polling sans consommation excessive.
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/phone_validator.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../b2_taxi/data/repositories/taxi_service.dart';

class MtnRechargeScreen extends StatefulWidget {
  static const route = '/wallet/recharge/mtn';

  const MtnRechargeScreen({Key? key}) : super(key: key);

  @override
  State<MtnRechargeScreen> createState() => _MtnRechargeScreenState();
}

enum RechargePhase {
  input,       // Saisie du montant / téléphone
  requesting,  // Requête API initiale en cours
  pending,     // Attente de validation de l'utilisateur sur son téléphone (push)
  success,     // Succès !
  failed       // Échec
}

class _MtnRechargeScreenState extends State<MtnRechargeScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  RechargePhase _phase = RechargePhase.input;
  String _errorMessage = '';
  String? _referenceId;
  Timer? _pollingTimer;
  int _pollCount = 0;
  final int _maxPolls = 24; // 24 * 10 secondes = 4 minutes max
  int _countdown = 240; // 240 secondes de countdown visuel (4 minutes)
  Timer? _countdownTimer;

  // Montants suggérés pour une UX rapide
  final List<int> _suggestedAmounts = [1000, 2000, 5000, 10000, 25000, 50000];
  int? _selectedAmount;

  @override
  void initState() {
    super.initState();
    // Pré-remplir avec le numéro de téléphone de la session actuelle s'il existe
    final sessionPhone = TaxiService.instance.session?.phone;
    if (sessionPhone != null && sessionPhone.isNotEmpty) {
      _phoneController.text = sessionPhone;
    }
  }

  @override
  void dispose() {
    _cleanupTimers();
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _cleanupTimers() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  // Sélectionner un montant prédéfini
  void _selectAmount(int amount) {
    setState(() {
      _selectedAmount = amount;
      _amountController.text = amount.toString();
    });
  }

  // Lancement de la recharge MTN
  Future<void> _initiateTopup() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;

    if (amount <= 0) {
      setState(() {
        _errorMessage = "Le montant doit être supérieur à 0 XAF";
      });
      return;
    }

    setState(() {
      _phase = RechargePhase.requesting;
      _errorMessage = '';
    });

    try {
      final res = await TaxiService.instance.initiateMtnTopup(
        amount: amount,
        phone: phone,
      );

      final data = res['data'] ?? res;
      final refId = data['referenceId']?.toString() ?? data['refId']?.toString();

      if (refId != null && refId.isNotEmpty) {
        setState(() {
          _referenceId = refId;
          _phase = RechargePhase.pending;
          _countdown = 240;
        });
        _startCountdown();
        _startPolling(refId);
      } else {
        throw const TaxiApiException("Référence de transaction manquante.");
      }
    } on TaxiApiException catch (e) {
      setState(() {
        _phase = RechargePhase.failed;
        _errorMessage = e.message;
      });
    } catch (e) {
      setState(() {
        _phase = RechargePhase.failed;
        _errorMessage = "Impossible de se connecter au serveur de paiement.";
      });
    }
  }

  // Début du timer de décompte visuel
  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          timer.cancel();
        }
      });
    });
  }

  // Polling efficace toutes les 10 secondes pendant 4 minutes sans consommation excessive
  void _startPolling(String refId) {
    _pollCount = 0;
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (!mounted) return;
      _pollCount++;

      if (_pollCount > _maxPolls) {
        _handlePollingTimeout();
        return;
      }

      try {
        final res = await TaxiService.instance.checkMtnTopupStatus(refId);
        final data = res['data'] ?? res;
        final status = data['status']?.toString().toUpperCase();

        if (status == 'SUCCESSFUL' || status == 'SUCCESS') {
          timer.cancel();
          _countdownTimer?.cancel();
          setState(() {
            _phase = RechargePhase.success;
          });
        } else if (status == 'FAILED') {
          timer.cancel();
          _countdownTimer?.cancel();
          setState(() {
            _phase = RechargePhase.failed;
            _errorMessage = "La transaction a été refusée ou a échoué.";
          });
        }
        // Si PENDING, on continue le polling tranquillement au prochain intervalle
      } catch (e) {
        // En cas d'erreur de réseau temporaire pendant le poll, on n'arrête pas le timer immédiatement
        // pour assurer une résilience, mais on logue/ignore
      }
    });
  }

  void _handlePollingTimeout() {
    _cleanupTimers();
    setState(() {
      _phase = RechargePhase.failed;
      _errorMessage = "Délai d'attente dépassé. Veuillez vérifier si vous avez reçu le push de paiement ou réessayez.";
    });
  }

  void _reset() {
    _cleanupTimers();
    setState(() {
      _phase = RechargePhase.input;
      _errorMessage = '';
      _referenceId = null;
      _selectedAmount = null;
      _amountController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070B11), // Fond sombre premium
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () {
            if (_phase == RechargePhase.pending) {
              _showCancelConfirmation();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          "Recharge MTN MoMo",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _buildPhaseContent(),
        ),
      ),
    );
  }

  Widget _buildPhaseContent() {
    switch (_phase) {
      case RechargePhase.input:
        return _buildInputView();
      case RechargePhase.requesting:
        return _buildLoadingView("Initialisation de la transaction sécurisée...");
      case RechargePhase.pending:
        return _buildPendingView();
      case RechargePhase.success:
        return _buildSuccessView();
      case RechargePhase.failed:
        return _buildFailedView();
    }
  }

  // 1. Vue Saisie
  Widget _buildInputView() {
    return SingleChildScrollView(
      key: const ValueKey('input_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFEC400), Color(0xFFE5A600)], // Jaune MTN MoMo
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFEC400).withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/mtn_momo.png', // Fallback visuel élégant sinon conteneur
                    width: 54,
                    height: 54,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        color: Colors.black87,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Text(
                          "MoMo",
                          style: TextStyle(
                            color: Color(0xFFFEC400),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          "MTN Mobile Money",
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Recharge instantanée et sécurisée",
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Saisie Montant
            const Text(
              "Combien souhaitez-vous recharger ?",
              style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF131A26),
                hintText: "0 XAF",
                hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 20),
                prefixIcon: const Icon(Icons.account_balance_wallet, color: AppColors.secondary),
                suffixText: "XAF",
                suffixStyle: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Veuillez saisir un montant';
                final amt = int.tryParse(v);
                if (amt == null || amt <= 0) return 'Veuillez saisir un montant valide';
                return null;
              },
              onChanged: (v) {
                setState(() {
                  _selectedAmount = int.tryParse(v);
                });
              },
            ),
            const SizedBox(height: 16),

            // Piles de montants rapides
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _suggestedAmounts.map((amt) {
                final isSelected = _selectedAmount == amt;
                return InkWell(
                  onTap: () => _selectAmount(amt),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.secondary : const Color(0xFF131A26),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.secondary : Colors.white10,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      CurrencyFormatter.formatXAF(amt.toDouble()),
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),

            // Saisie Numéro de Téléphone MTN
            const Text(
              "Numéro de téléphone MTN MoMo",
              style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF131A26),
                hintText: "+237 6XX XX XX XX",
                hintStyle: TextStyle(color: Colors.grey.shade600),
                prefixIcon: const Icon(Icons.phone_iphone, color: Colors.white54),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Veuillez saisir le numéro de téléphone';
                if (!PhoneValidator.validateCEMAC(v)) return 'Format invalide (Ex: +237677777777)';
                // S'assurer que c'est bien MTN Cameroun (+237 67 ou 68 ou 650-654...)
                if (!v.startsWith('+23767') && !v.startsWith('+23768') && !v.startsWith('+23765')) {
                  return 'Veuillez renseigner un numéro MTN valide';
                }
                return null;
              },
            ),
            const SizedBox(height: 36),

            // Bouton Soumettre
            ElevatedButton(
              onPressed: _initiateTopup,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text(
                "Initier la recharge",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 0.5),
              ),
            ),
            const SizedBox(height: 20),

            // Note de sécurité
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white30, size: 14),
                const SizedBox(width: 6),
                Text(
                  "Paiement sécurisé crypté SSL",
                  style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 2. Vue de chargement initiale
  Widget _buildLoadingView(String msg) {
    return Center(
      key: const ValueKey('loading_view'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              color: AppColors.secondary,
              strokeWidth: 4,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            msg,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // 3. Vue attente de validation MTN (Pending)
  Widget _buildPendingView() {
    final amtText = CurrencyFormatter.formatXAF(double.tryParse(_amountController.text) ?? 0.0);
    return Padding(
      key: const ValueKey('pending_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Icône animée de Push Notification
          Center(
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFFFEC400).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.install_mobile_rounded,
                  color: Color(0xFFFEC400),
                  size: 48,
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),

          const Text(
            "Attente de validation...",
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          Text(
            "Un push de confirmation de paiement MTN MoMo de $amtText a été envoyé sur le numéro ${_phoneController.text}.",
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          Text(
            "Veuillez saisir votre code PIN secret MoMo sur l'invite de votre téléphone pour valider la transaction.",
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          // Compteur circulaire d'expiration
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: CircularProgressIndicator(
                    value: _countdown / 240,
                    strokeWidth: 3,
                    color: const Color(0xFFFEC400),
                    backgroundColor: Colors.white10,
                  ),
                ),
                Text(
                  "${_countdown}s",
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 48),

          // Bouton pour annuler proprement
          OutlinedButton(
            onPressed: _showCancelConfirmation,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white54,
              side: const BorderSide(color: Colors.white10),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text("Annuler la demande", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // 4. Vue Succès
  Widget _buildSuccessView() {
    final amtText = CurrencyFormatter.formatXAF(double.tryParse(_amountController.text) ?? 0.0);
    return Padding(
      key: const ValueKey('success_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: Icon(
              Icons.check_circle_rounded,
              color: AppColors.success,
              size: 80,
            ),
          ),
          const SizedBox(height: 28),

          const Text(
            "Recharge Réussie !",
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          Text(
            "Votre compte Ocity a été crédité avec succès de $amtText.",
            style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true); // signale un succès pour rafraîchir le solde
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              "Retour au portefeuille",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // 5. Vue Échec
  Widget _buildFailedView() {
    return Padding(
      key: const ValueKey('failed_view'),
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 80,
            ),
          ),
          const SizedBox(height: 28),

          const Text(
            "Échec de la recharge",
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          Text(
            _errorMessage.isNotEmpty
                ? _errorMessage
                : "La transaction n'a pas pu aboutir. Veuillez vous assurer d'avoir le solde MTN nécessaire et réessayez.",
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          ElevatedButton(
            onPressed: _reset,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1C2533),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              "Réessayer",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  void _showCancelConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF131A26),
        title: const Text("Annuler la recharge ?", style: TextStyle(color: Colors.white)),
        content: const Text(
          "Êtes-vous sûr de vouloir annuler l'attente du paiement ? La transaction en cours sur votre mobile pourrait être interrompue.",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Poursuivre l'attente", style: TextStyle(color: AppColors.secondary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // fermer dialog
              _reset();
            },
            child: const Text("Annuler", style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
