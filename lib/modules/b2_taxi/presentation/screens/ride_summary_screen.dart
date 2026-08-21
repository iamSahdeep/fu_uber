import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/animations/app_animations.dart';
import '../../data/repositories/taxi_service.dart';
import 'ride_rating_screen.dart';

class RideSummaryScreen extends StatefulWidget {
  final String rideId;
  final String originAddress;
  final String destAddress;
  final double distanceKm;
  final int    durationMin;
  final int    baseFare;
  final int    surgeFare;
  final double surgeFactor;
  final int    totalFare;
  final String driverFirstName;
  final String driverLastName;
  final int    loyaltyPoints;

  const RideSummaryScreen({
    super.key,
    required this.rideId,
    required this.originAddress,
    required this.destAddress,
    required this.distanceKm,
    required this.durationMin,
    required this.baseFare,
    required this.surgeFare,
    required this.surgeFactor,
    required this.totalFare,
    required this.driverFirstName,
    required this.driverLastName,
    this.loyaltyPoints = 0,
  });

  String get driverFullName => '$driverFirstName $driverLastName'.trim();

  @override
  State<RideSummaryScreen> createState() => _RideSummaryScreenState();
}

class _RideSummaryScreenState extends State<RideSummaryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkCtrl;

  @override
  void initState() {
    super.initState();
    _checkCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _checkCtrl.forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() { _checkCtrl.dispose(); super.dispose(); }

  void _goToRating() => Navigator.of(context).push(
    AppAnimations.slideUp(RideRatingScreen(
      rideId:          widget.rideId,
      driverFirstName: widget.driverFirstName,
      driverLastName:  widget.driverLastName,
    )),
  );

  void _newRide() => Navigator.of(context).popUntil((r) => r.isFirst);

  void _showReportDialog(BuildContext context) {
    final reasons = [
      ('wrong_route',  'Mauvais itinéraire'),
      ('attitude',     'Mauvaise attitude'),
      ('vehicle',      'Problème véhicule'),
      ('other',        'Autre'),
    ];
    String? selected;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Signaler un problème',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.gray900,
                  )),
              const SizedBox(height: 16),
              ...reasons.map((r) => InkWell(
                onTap: () => setState(() => selected = r.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 20, height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected == r.$1
                                ? AppColors.secondary
                                : AppColors.gray200,
                            width: selected == r.$1 ? 6 : 2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(r.$2,
                          style: const TextStyle(
                              fontSize: 15, color: AppColors.gray900)),
                    ],
                  ),
                ),
              )),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selected == null ? null : () async {
                    Navigator.pop(ctx);
                    try {
                      await TaxiService.instance.reportRide(
                        rideId: widget.rideId,
                        reason: selected!,
                      );
                    } catch (_) {}
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Signalement envoyé')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text('Envoyer le signalement',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ),
              SizedBox(height: MediaQuery.of(ctx).padding.bottom + 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── Success header ───────────────────────────────
            ScaleTransition(
              scale: CurvedAnimation(
                  parent: _checkCtrl, curve: AppAnimations.spring),
              child: Container(
                width: 80, height: 80,
                decoration: const BoxDecoration(
                  gradient: AppColors.successGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 44),
              ),
            ).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 16),
            const Text('Course terminée !',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  color: AppColors.gray900,
                )).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
            const SizedBox(height: 4),
            Text(
              widget.driverFullName.isNotEmpty
                  ? 'Merci d\'avoir voyagé avec ${widget.driverFirstName}'
                  : 'Merci d\'avoir utilisé Nagho My Taxi',
              style: const TextStyle(
                color: AppColors.gray400,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 28),

            // ── Trip card ────────────────────────────────────
            _Card(
              child: Column(
                children: [
                  _TripRow(
                    origin: widget.originAddress,
                    dest:   widget.destAddress,
                  ),
                  const Divider(height: 24, color: AppColors.gray100),
                  Row(
                    children: [
                      _StatChip(
                        icon:  Icons.straighten_rounded,
                        label: '${widget.distanceKm.toStringAsFixed(1)} km',
                      ),
                      const SizedBox(width: 12),
                      _StatChip(
                        icon:  Icons.timer_outlined,
                        label: '${widget.durationMin} min',
                      ),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),
            const SizedBox(height: 16),

            // ── Fare breakdown ───────────────────────────────
            _Card(
              child: Column(
                children: [
                  _FareRow(label: 'Tarif de base', amount: widget.baseFare),
                  if (widget.surgeFactor > 1.0) ...[
                    const SizedBox(height: 8),
                    _FareRow(
                      label:  'Surge ×${widget.surgeFactor.toStringAsFixed(1)}',
                      amount: widget.surgeFare,
                      color:  AppColors.warning,
                    ),
                  ],
                  const Divider(height: 20, color: AppColors.gray100),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.gray900,
                          )),
                      Text('${widget.totalFare} F',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.secondary,
                          )),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_rounded,
                          size: 14, color: AppColors.gray400),
                      const SizedBox(width: 6),
                      const Text('SaamayaPay',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.gray400,
                          )),
                    ],
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
            const SizedBox(height: 16),

            // ── Loyalty points ───────────────────────────────
            if (widget.loyaltyPoints > 0)
              _Card(
                color: AppColors.accentLight,
                child: Row(
                  children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.stars_rounded,
                          color: AppColors.secondary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('+${widget.loyaltyPoints} points Ocity',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.secondary,
                              )),
                          const Text('Ajoutés à votre solde fidélité',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.gray600,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(delay: 600.ms)
                  .shimmer(
                      color: Colors.white.withValues(alpha: 0.5),
                      delay: 800.ms,
                      duration: 900.ms),
            const SizedBox(height: 32),

            // ── Rate the driver ──────────────────────────────
            _RatePrompt(
              driverName: widget.driverFirstName,
              onTap:      _goToRating,
            ).animate().fadeIn(delay: 700.ms),
            const SizedBox(height: 16),

            // ── Action buttons ───────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showReportDialog(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.gray200),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Signaler',
                        style: TextStyle(
                          color: AppColors.gray600,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _newRide,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: const Text('Nouvelle course',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        )),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 800.ms),
          ],
        ),
      ),
    ),
  );
}

// ── Reusable sub-widgets ──────────────────────────────────────────
class _Card extends StatelessWidget {
  final Widget child;
  final Color? color;
  const _Card({required this.child, this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: color ?? Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.gray100),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}

class _TripRow extends StatelessWidget {
  final String origin;
  final String dest;
  const _TripRow({required this.origin, required this.dest});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          const Icon(Icons.radio_button_checked,
              color: AppColors.success, size: 16),
          Container(width: 2, height: 28, color: AppColors.gray200),
          const Icon(Icons.location_on,
              color: AppColors.secondary, size: 16),
        ],
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(origin,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColors.gray900,
                ),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 18),
            Text(dest,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppColors.gray900,
                ),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    ],
  );
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String   label;
  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.gray50,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.gray600),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.gray600,
            )),
      ],
    ),
  );
}

class _FareRow extends StatelessWidget {
  final String label;
  final int    amount;
  final Color? color;
  const _FareRow({required this.label, required this.amount, this.color});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label,
          style: const TextStyle(
              fontSize: 13, color: AppColors.gray600)),
      Text('$amount F',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color ?? AppColors.gray900,
          )),
    ],
  );
}

class _RatePrompt extends StatelessWidget {
  final String      driverName;
  final VoidCallback onTap;
  const _RatePrompt({required this.driverName, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.secondary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.star_rounded,
              color: AppColors.secondary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driverName.isNotEmpty
                      ? 'Notez votre chauffeur $driverName'
                      : 'Notez votre chauffeur',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.secondary,
                  ),
                ),
                const Text('Votre avis aide la communauté',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray600,
                    )),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.secondary),
        ],
      ),
    ),
  );
}
