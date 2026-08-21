// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/presentation/screens/otp_screen.dart
//
// Validation code OTP (6 chiffres) — register & reset_pwd
// Base URL: https://api.saamayaocity.com/api/v1
// Contrat v1:
//   - exact 6 chiffres
//   - durée de validité 10 min (600s)
//   - auto-submit à 6 chiffres
//   - renvoi OTP avec purpose 'register' ou 'reset_pwd'
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

class OtpScreen extends StatefulWidget {
  final String purpose; // 'register' | 'reset'
  final String? phone;
  const OtpScreen({Key? key, required this.purpose, this.phone}) : super(key: key);

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _ctrlList =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusList = List.generate(6, (_) => FocusNode());

  int _secondsLeft = 600; // 10 minutes par contrat v1
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (widget.phone != null && widget.phone!.isNotEmpty) {
      auth.pendingPhone = widget.phone;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0) {
        if (mounted) setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrlList) c.dispose();
    for (final f in _focusList) f.dispose();
    super.dispose();
  }

  String get _code => _ctrlList.map((c) => c.text).join();

  Future<void> _submit() async {
    if (_code.length < 6) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);

    bool ok;
    final purpose = widget.purpose == 'register' ? 'register' : 'reset_pwd';
    ok = await auth.verifyOtp(_code, purpose: purpose);

    if (!mounted) return;

    if (ok) {
      if (widget.purpose == 'register') {
        // Succès verify-otp -> effacer état temporaire et afficher connexion (contrat v1)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Compte vérifié avec succès ! Veuillez vous connecter.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        // reset-password → retourner succès pour afficher l'écran de nouveau mdp
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final phone = widget.phone ?? auth.pendingPhone ?? '…';
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // Icône
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.sms_rounded,
                color: AppColors.secondary,
                size: 30,
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Vérification SMS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              text: TextSpan(
                text: 'Code envoyé sur ',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 14,
                ),
                children: [
                  TextSpan(
                    text: phone,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // ── 6 cases OTP ──────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (i) {
                return SizedBox(
                  width: 48,
                  height: 60,
                  child: TextFormField(
                    controller: _ctrlList[i],
                    focusNode: _focusList[i],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            BorderSide(color: Colors.white.withOpacity(0.15)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.secondary, width: 2),
                      ),
                    ),
                    onChanged: (val) {
                      if (val.isNotEmpty && i < 5) {
                        _focusList[i + 1].requestFocus();
                      } else if (val.isEmpty && i > 0) {
                        _focusList[i - 1].requestFocus();
                      }
                      setState(() {});
                      if (_code.length == 6) {
                        _submit();
                      }
                    },
                  ),
                );
              }),
            ),

            const SizedBox(height: 32),

            // ── Erreur ───────────────────────────────────────────
            if (auth.state == AuthState.error && auth.error.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade700),
                ),
                child: Text(
                  auth.error,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ),

            // ── Bouton valider ────────────────────────────────────
            GestureDetector(
              onTap: (_code.length == 6 && auth.state != AuthState.loading)
                  ? _submit
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _code.length == 6
                        ? [AppColors.secondary, const Color(0xFFEA580C)]
                        : [Colors.grey.shade700, Colors.grey.shade600],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: _code.length == 6
                      ? [
                          BoxShadow(
                            color: AppColors.secondary.withOpacity(0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          )
                        ]
                      : [],
                ),
                child: Center(
                  child: auth.state == AuthState.loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Valider le code',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Compte à rebours / Renvoi ─────────────────────────
            Center(
              child: _secondsLeft > 0
                  ? RichText(
                      text: TextSpan(
                        text: 'Code valide pendant encore ',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 14,
                        ),
                        children: [
                          TextSpan(
                            text: '$mins:$secs',
                            style: const TextStyle(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  : TextButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final a =
                            Provider.of<AuthProvider>(context, listen: false);
                        final p = widget.purpose == 'register'
                            ? 'register'
                            : 'reset_pwd';
                        final ok = await a.resendOtp(purpose: p);
                        if (ok && mounted) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Un nouveau code OTP a été envoyé.'),
                            ),
                          );
                          setState(() => _secondsLeft = 600);
                          _startTimer();
                        }
                      },
                      child: const Text(
                        'Renvoyer le code SMS',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
