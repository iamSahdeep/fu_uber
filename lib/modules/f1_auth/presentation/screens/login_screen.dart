// ════════════════════════════════════════════════════════════════════
// lib/modules/f1_auth/presentation/screens/login_screen.dart
//
// Connexion premium SaamayaOcity — 2026
// POST /auth/login → base URL https://api.saamayaocity.com/api/v1
//
// Gestion complète du contrat v1 :
//   200             → redirection basée sur data.user.role
//   401 INVALID_CREDENTIALS → message neutre
//   403 NOT_VERIFIED        → OtpScreen(purpose: 'register')
//   403 ACCOUNT_SUSPENDED   → message support
//   423 ACCOUNT_LOCKED      → bouton désactivé + timer
//   429 FORBIDDEN           → Retry-After
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'otp_screen.dart';
import '../../../b2_taxi/data/repositories/taxi_service.dart';

class LoginScreen extends StatefulWidget {
  static const route = '/login';
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    auth.clearError();
    final success = await auth.login(
      phone: _phoneCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (!mounted) return;

    if (success) {
      // ── Redirection basée UNIQUEMENT sur data.user.role (contrat v1 §4)
      final role = TaxiService.instance.session?.role;
      if (role == 'DRIVER') {
        // Vérifier si le chauffeur est validé
        final driverProfile = auth.currentUser?.driverProfile;
        if (driverProfile == null || !driverProfile.isVerified) {
          context.go('/driver/onboarding');
        } else {
          context.go('/taxi/driver');
        }
      } else if (role == 'PASSENGER') {
        context.go('/home');
      } else {
        // Rôle inattendu — déconnexion de sécurité
        await auth.logout();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Accès non autorisé pour ce type de compte.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // ── Redirection 403 NOT_VERIFIED → OTP (contrat v1 §login)
    if (auth.state == AuthState.otpPending && mounted) {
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

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final size = MediaQuery.of(context).size;
    final isLocked = auth.state == AuthState.accountLocked;
    final isSuspended = auth.state == AuthState.accountSuspended;
    final isRateLimited = auth.state == AuthState.rateLimited;
    final isLoading = auth.state == AuthState.loading;
    final hasError = auth.state == AuthState.error && auth.error.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Stack(
          children: [
            // ── Background décor ─────────────────────────────────
            Positioned(
              top: -60,
              right: -60,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withOpacity(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: size.height * 0.35,
              left: -40,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),

            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 48),

                    // ── Logo / titre ─────────────────────────────
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.directions_car_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Ocity',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 48),

                    const Text(
                      'Bon retour 👋',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Connectez-vous pour continuer',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 40),

                    // ── Formulaire ────────────────────────────────
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          _SaamayaField(
                            controller: _phoneCtrl,
                            label: 'Numéro de téléphone',
                            hint: '+237677777777',
                            icon: Icons.phone_android_rounded,
                            keyboardType: TextInputType.phone,
                            enabled: !isLocked && !isSuspended,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Numéro requis';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _SaamayaField(
                            controller: _passCtrl,
                            label: 'Mot de passe',
                            icon: Icons.lock_rounded,
                            obscure: auth.obscurePassword,
                            enabled: !isLocked && !isSuspended,
                            suffixIcon: IconButton(
                              icon: Icon(
                                auth.obscurePassword
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: Colors.white54,
                                size: 20,
                              ),
                              onPressed: auth.togglePasswordVisibility,
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty)
                                return 'Mot de passe requis';
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),

                    // ── Mot de passe oublié ───────────────────────
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen(),
                          ),
                        ),
                        child: Text(
                          'Mot de passe oublié ?',
                          style: TextStyle(
                            color: AppColors.secondary.withOpacity(0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // ── Banners d'erreur contextuels ─────────────

                    // 423 ACCOUNT_LOCKED
                    if (isLocked)
                      _StatusBanner(
                        icon: Icons.lock_clock_rounded,
                        color: Colors.orange,
                        message: auth.error,
                      ),

                    // 403 ACCOUNT_SUSPENDED
                    if (isSuspended)
                      _StatusBanner(
                        icon: Icons.block_rounded,
                        color: Colors.red,
                        message: auth.error,
                        action: TextButton(
                          onPressed: () => context.push('/support'),
                          child: const Text(
                            'Contacter le support →',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),

                    // 429 RATE LIMITED
                    if (isRateLimited)
                      _StatusBanner(
                        icon: Icons.timer_rounded,
                        color: Colors.amber,
                        message: auth.error,
                      ),

                    // Erreur générique (401 INVALID_CREDENTIALS, etc.)
                    if (hasError)
                      _StatusBanner(
                        icon: Icons.warning_rounded,
                        color: Colors.red,
                        message: auth.error,
                      ),

                    const SizedBox(height: 8),

                    // ── Bouton connexion ──────────────────────────
                    GestureDetector(
                      onTap: (isLoading || isLocked || isSuspended)
                          ? null
                          : _submit,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: (isLocked || isSuspended)
                                ? [Colors.grey.shade700, Colors.grey.shade600]
                                : [
                                    AppColors.secondary,
                                    const Color(0xFFEA580C)
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: (isLocked || isSuspended)
                              ? []
                              : [
                                  BoxShadow(
                                    color: AppColors.secondary.withOpacity(0.4),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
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
                              : Text(
                                  isLocked
                                      ? 'Compte temporairement bloqué'
                                      : isSuspended
                                          ? 'Compte suspendu'
                                          : 'Se connecter',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Quick Seed Logins ──────────────────────────
                    Row(
                      children: [
                        Expanded(
                            child: Divider(
                                color: Colors.white.withOpacity(0.12))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            'ACCÈS DE DÉMO SAAMAYA',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Expanded(
                            child: Divider(
                                color: Colors.white.withOpacity(0.12))),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        // Card Passager
                        Expanded(
                          child: GestureDetector(
                            onTap: isLocked || isSuspended
                                ? null
                                : () {
                                    _phoneCtrl.text = '+237677777777';
                                    _passCtrl.text = 'SaamayaOcity2026!';
                                    _submit();
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14, horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.08)),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.person_rounded,
                                      color: AppColors.secondary, size: 24),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Passager',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Frank Kouam',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Card Chauffeur
                        Expanded(
                          child: GestureDetector(
                            onTap: isLocked || isSuspended
                                ? null
                                : () {
                                    _phoneCtrl.text = '+237688888888';
                                    _passCtrl.text = 'SaamayaOcity2026!';
                                    _submit();
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14, horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.08)),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.directions_car_rounded,
                                      color: Color(0xFF10B981), size: 24),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Chauffeur',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Alain Tchakounté',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ── Lien inscription ──────────────────────────
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen()),
                        ),
                        child: RichText(
                          text: TextSpan(
                            text: 'Pas encore de compte ? ',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.55),
                                fontSize: 14),
                            children: const [
                              TextSpan(
                                text: "S'inscrire",
                                style: TextStyle(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  Banner d'état contextuel (locked / suspended / rate-limited / error)
// ─────────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final Widget? action;

  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: 4),
            action!,
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
//  Champ de saisie premium
// ─────────────────────────────────────────────────────────────────

class _SaamayaField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final bool obscure;
  final bool enabled;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _SaamayaField({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.obscure = false,
    this.enabled = true,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      enabled: enabled,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 13),
        labelStyle:
            TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white38, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: enabled
            ? Colors.white.withOpacity(0.08)
            : Colors.white.withOpacity(0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.secondary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      ),
    );
  }
}
