// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/presentation/screens/register_screen.dart
//
// Inscription PASSENGER & DRIVER — Contrat v1
// POST /auth/register → https://api.saamayaocity.com/api/v1
//
// Erreurs gérées :
//   201              → OtpScreen(purpose: 'register')
//   409 PHONE_EXISTS → lien "Se connecter"
//   409 EMAIL_EXISTS → lien "Se connecter"
//   422              → champ invalide
//   429 FORBIDDEN    → afficher Retry-After
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  static const route = '/register';
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _firstCtrl   = TextEditingController();
  final _lastCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  String _role       = 'PASSENGER';

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    auth.clearError();
    await auth.register(
      phone:     _phoneCtrl.text.trim(),
      email:     _emailCtrl.text.trim(),
      password:  _passCtrl.text,
      firstName: _firstCtrl.text.trim(),
      lastName:  _lastCtrl.text.trim(),
      role:      _role,
    );
    if (!mounted) return;
    if (auth.state == AuthState.otpPending) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpScreen(
            purpose: 'register',
            phone: _phoneCtrl.text.trim(),
          ),
        ),
      );
    }
  }

  void _goToLogin() => Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final isLoading = auth.state == AuthState.loading;
    final isPhoneExists = auth.state == AuthState.phoneExists;
    final isEmailExists = auth.state == AuthState.emailExists;
    final isRateLimited = auth.state == AuthState.rateLimited;
    final hasError = auth.state == AuthState.error && auth.error.isNotEmpty;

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
        title: const Text(
          'Créer un compte',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Type de compte ─────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _RoleTab(
                      label: 'Passager',
                      icon: Icons.person_rounded,
                      selected: _role == 'PASSENGER',
                      onTap: () => setState(() => _role = 'PASSENGER'),
                    ),
                    _RoleTab(
                      label: 'Chauffeur',
                      icon: Icons.directions_car_rounded,
                      selected: _role == 'DRIVER',
                      onTap: () => setState(() => _role = 'DRIVER'),
                    ),
                  ],
                ),
              ),

              // ── Banner informatif DRIVER ────────────────────────
              if (_role == 'DRIVER') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.30)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: Color(0xFF10B981), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Votre compte chauffeur sera créé hors ligne. '
                          'Après inscription, vous devrez compléter la '
                          'validation de votre véhicule avant de pouvoir '
                          'commencer à recevoir des courses.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.80),
                            fontSize: 12.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // ── Champs ─────────────────────────────────────────
              _RegisterField(
                ctrl: _firstCtrl,
                label: 'Prénom',
                icon: Icons.badge_rounded,
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 14),
              _RegisterField(
                ctrl: _lastCtrl,
                label: 'Nom',
                icon: Icons.badge_outlined,
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 14),
              _RegisterField(
                ctrl: _phoneCtrl,
                label: 'Téléphone',
                hint: '+237691000099',
                icon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Requis';
                  final regex = RegExp(r'^\+\d{9,15}$');
                  if (!regex.hasMatch(v.trim())) {
                    return 'Format international requis (+237...)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _RegisterField(
                ctrl: _emailCtrl,
                label: 'Email (optionnel)',
                hint: 'marie@gmail.com',
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              _RegisterField(
                ctrl: _passCtrl,
                label: 'Mot de passe',
                icon: Icons.lock_rounded,
                obscure: true,
                validator: (v) =>
                    v!.length < 8 ? 'Minimum 8 caractères' : null,
              ),

              const SizedBox(height: 24),

              // ── Banners d'erreur contextuels ───────────────────

              // 409 PHONE_EXISTS
              if (isPhoneExists)
                _ConflictBanner(
                  message: '${auth.error} Vous avez déjà un compte.',
                  onLogin: _goToLogin,
                ),

              // 409 EMAIL_EXISTS
              if (isEmailExists)
                _ConflictBanner(
                  message: '${auth.error} Vous avez déjà un compte.',
                  onLogin: _goToLogin,
                ),

              // 429 RATE LIMITED
              if (isRateLimited)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: Colors.amber.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.timer_rounded,
                          color: Colors.amber, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          auth.error,
                          style: const TextStyle(
                              color: Colors.amber, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              // Erreur générique (422 validation, réseau)
              if (hasError)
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
                    style:
                        const TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                ),

              // ── Bouton ─────────────────────────────────────────
              GestureDetector(
                onTap: (isLoading || isRateLimited) ? null : _submit,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isRateLimited
                          ? [Colors.grey.shade700, Colors.grey.shade600]
                          : [AppColors.secondary, const Color(0xFFEA580C)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: isRateLimited
                        ? []
                        : [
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
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Créer mon compte',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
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

// ─────────────────────────────────────────────────────────────────
//  Banner 409 — proposer la connexion
// ─────────────────────────────────────────────────────────────────

class _ConflictBanner extends StatelessWidget {
  final String message;
  final VoidCallback onLogin;

  const _ConflictBanner({required this.message, required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.secondary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.secondary.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_rounded,
                  color: AppColors.secondary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.9), fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onLogin,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
                border:
                    Border.all(color: AppColors.secondary.withOpacity(0.5)),
              ),
              child: const Center(
                child: Text(
                  'Se connecter avec ce compte →',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  Onglet rôle (Passager / Chauffeur)
// ─────────────────────────────────────────────────────────────────

class _RoleTab extends StatelessWidget {
  final String   label;
  final IconData icon;
  final bool     selected;
  final VoidCallback onTap;

  const _RoleTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.secondary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  Champ de saisie
// ─────────────────────────────────────────────────────────────────

class _RegisterField extends StatelessWidget {
  final TextEditingController ctrl;
  final String                label;
  final String?               hint;
  final IconData              icon;
  final bool                  obscure;
  final TextInputType?        keyboardType;
  final String? Function(String?)? validator;

  const _RegisterField({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.hint,
    this.obscure     = false,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller:   ctrl,
      obscureText:  obscure,
      keyboardType: keyboardType,
      validator:    validator,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText:  label,
        hintText:   hint,
        hintStyle:  TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13),
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white38, size: 20),
        filled:     true,
        fillColor:  Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }
}
