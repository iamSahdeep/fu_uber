// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/widgets/bottom_sheet_menu_map.dart
//
// Panneau de réservation — animations premium, fare breakdown, WS live
// ════════════════════════════════════════════════════════════════════

import 'package:carousel_slider_plus/carousel_slider_plus.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/demo_data.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/current_ride_creation_provider.dart';
import '../providers/map_provider.dart';
import '../providers/ui_notifiers_provider.dart';
import 'card_selection_card.dart';
import '../screens/ride_tracking_screen.dart';
import 'package:provider/provider.dart';

class BottomSheetMapMenu extends StatelessWidget {
  const BottomSheetMapMenu({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rideCreation = Provider.of<CurrentRideCreationProvider>(context);
    final mapModel     = Provider.of<MapProvider>(context);

    final bool hideCarousel = mapModel.bookingState == BookingState.noDrivers ||
        mapModel.bookingState == BookingState.searching ||
        mapModel.bookingState == BookingState.matched ||
        mapModel.bookingState == BookingState.requesting;

    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ─────────────────────────────────────────
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // ── Panel ────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft:  Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                // ── Header ────────────────────────────────────────
                _PanelHeader(mapModel: mapModel),

                // ── Carousel sélection véhicule ────────────────────
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: hideCarousel
                      ? const SizedBox.shrink()
                      : SizedBox(
                          height: 170,
                          child: CarouselSlider(
                            options: CarouselOptions(
                              enableInfiniteScroll: false,
                              initialPage: 1,
                              enlargeCenterPage: true,
                              viewportFraction: 0.5,
                              scrollDirection: Axis.horizontal,
                              onPageChanged: (i, _) =>
                                  rideCreation.carTypeChanged(i),
                            ),
                            items: DemoData.typesOfCar.map((car) {
                              return Builder(
                                builder: (_) => CarSelectionCard(carTypeMenu: car),
                              );
                            }).toList(),
                          ),
                        ),
                ),

                const SizedBox(height: 12),

                // ── Carte principale — animée selon l'état ─────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _buildStateCard(mapModel),
                  ),
                ),

                // ── Erreur ─────────────────────────────────────────
                if (mapModel.bookingError.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: _ErrorBanner(message: mapModel.bookingError),
                  ),

                const SizedBox(height: 20),

                // ── Bouton CTA ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _BookingButton(
                    mapModel:     mapModel,
                    rideCreation: rideCreation,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStateCard(MapProvider mapModel) {
    switch (mapModel.bookingState) {
      case BookingState.searching:
      case BookingState.requesting:
        return _SearchingCard(
          key: const ValueKey('searching'),
          driversNotified:   mapModel.driversNotified,
          secondsElapsed:    mapModel.searchSecondsElapsed,
        );
      case BookingState.matched:
        if (mapModel.matchedDriver != null) {
          return _MatchedDriverCard(
            key: const ValueKey('matched'),
            driver:   mapModel.matchedDriver!,
            fare:     mapModel.matchedFare,
            distKm:   mapModel.matchedDistKm,
          );
        }
        return const SizedBox.shrink(key: ValueKey('empty'));
      case BookingState.noDrivers:
        return _NoDriversCard(key: const ValueKey('noDrivers'));
      default:
        final est = mapModel.currentEstimation;
        if (est != null) {
          return _FareCard(key: ValueKey('fare_${est.totalFare}'), est: est);
        }
        return _IdleHint(
          key: const ValueKey('idle'),
          hasRoute: mapModel.checkDestinationOriginForNull(),
        );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Header avec titre + badge taxis disponibles
// ═══════════════════════════════════════════════════════════════════

class _PanelHeader extends StatelessWidget {
  final MapProvider mapModel;
  const _PanelHeader({required this.mapModel});

  String get _title {
    switch (mapModel.bookingState) {
      case BookingState.noDrivers:   return 'Aucun chauffeur disponible';
      case BookingState.searching:
      case BookingState.requesting:  return 'Recherche en cours…';
      case BookingState.matched:     return 'Chauffeur trouvé !';
      case BookingState.cancelled:   return 'Course annulée';
      default:                       return 'Réserver un taxi';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showBadge = mapModel.nearbyDriversCount > 0 &&
        mapModel.bookingState == BookingState.idle;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          if (showBadge)
            AnimatedOpacity(
              opacity: showBadge ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 400),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${mapModel.nearbyDriversCount} taxi${mapModel.nearbyDriversCount > 1 ? 's' : ''}',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Hint initial (pas de trajet défini)
// ═══════════════════════════════════════════════════════════════════

class _IdleHint extends StatelessWidget {
  final bool hasRoute;
  const _IdleHint({Key? key, required this.hasRoute}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.bgLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_rounded, color: AppColors.secondary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              hasRoute
                  ? 'Calcul du tarif en cours…'
                  : 'Saisissez votre destination ci-dessus pour voir le tarif.',
              style: TextStyle(
                color: hasRoute ? AppColors.primary : AppColors.textGrey,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Carte tarif détaillée
// ═══════════════════════════════════════════════════════════════════

class _FareCard extends StatelessWidget {
  final dynamic est; // RideEstimation
  const _FareCard({Key? key, required this.est}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final surcharge = (est.breakdown['surcharge'] as num? ?? 0).toInt();
    final distCharge = (est.breakdown['distance'] as num? ?? 0).toInt();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF1A3050)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Ligne principale tarif ────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Tarif estimé',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (est.nightRate) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.indigo.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.indigo.shade300.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Text(
                              '🌙 Nuit +25%',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      est.fareFormatted,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              // ── Distance + Durée ──────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _MetaChip(
                    icon: Icons.route_outlined,
                    label: est.distanceFormatted,
                  ),
                  const SizedBox(height: 6),
                  _MetaChip(
                    icon: Icons.schedule_rounded,
                    label: est.durationFormatted,
                  ),
                ],
              ),
            ],
          ),

          const Divider(color: Colors.white12, height: 24),

          // ── Détail de la facturation ───────────────────────────
          Row(
            children: [
              _BreakdownItem(label: 'Base', amount: est.baseFare),
              const SizedBox(width: 20),
              _BreakdownItem(label: 'Distance', amount: distCharge),
              if (surcharge > 0) ...[
                const SizedBox(width: 20),
                _BreakdownItem(label: 'Supplément', amount: surcharge),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Carte searching — pulsing rings + countdown
// ═══════════════════════════════════════════════════════════════════

class _SearchingCard extends StatefulWidget {
  final int driversNotified;
  final int secondsElapsed;
  const _SearchingCard({
    Key? key,
    required this.driversNotified,
    required this.secondsElapsed,
  }) : super(key: key);

  @override
  State<_SearchingCard> createState() => _SearchingCardState();
}

class _SearchingCardState extends State<_SearchingCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = (60 - widget.secondsElapsed).clamp(0, 60);
    final progress  = (widget.secondsElapsed / 60.0).clamp(0.0, 1.0);
    final isUrgent  = remaining <= 15;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF1A3050)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // ── Pulsing rings animation ──────────────────────
              SizedBox(
                width: 60,
                height: 60,
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) {
                    final p = _ctrl.value;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        _PulseRing(progress: p,
                            color: AppColors.secondary),
                        _PulseRing(progress: (p + 0.40) % 1.0,
                            color: AppColors.secondary),
                        _PulseRing(progress: (p + 0.72) % 1.0,
                            color: AppColors.secondary),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_taxi_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(width: 16),

              // ── Texte + drivers chip ──────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recherche du meilleur chauffeur',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (widget.driversNotified > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          '${widget.driversNotified} chauffeur${widget.driversNotified > 1 ? 's' : ''} notifié${widget.driversNotified > 1 ? 's' : ''}',
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      )
                    else
                      Text(
                        'Connexion en cours…',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),

              // ── Compte à rebours ───────────────────────────────
              if (widget.driversNotified > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: (isUrgent ? Colors.orange : Colors.white)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isUrgent ? Colors.orange : Colors.white)
                          .withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    '${remaining}s',
                    style: TextStyle(
                      color: isUrgent ? Colors.orange : Colors.white70,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 18),

          // ── Barre de progression ──────────────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: progress),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (_, val, __) => LinearProgressIndicator(
                value: val,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isUrgent ? Colors.orange : AppColors.secondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  final double progress;
  final Color  color;
  const _PulseRing({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.25 + progress * 0.75,
      child: Opacity(
        opacity: ((1 - progress) * 0.55).clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2.0),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Carte chauffeur matché
// ═══════════════════════════════════════════════════════════════════

class _MatchedDriverCard extends StatelessWidget {
  final dynamic driver; // MatchedDriver
  final int    fare;
  final String distKm;
  const _MatchedDriverCard({
    Key? key,
    required this.driver,
    required this.fare,
    required this.distKm,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF1A3050)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A1628).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.secondary.withValues(alpha: 0.8),
                      AppColors.secondary,
                    ],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    driver.firstName.isNotEmpty
                        ? driver.firstName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      driver.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      driver.model,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        // Plaque immatriculation
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            driver.plate,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Note
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: Colors.amber, size: 13),
                            const SizedBox(width: 3),
                            Text(
                              driver.rating.toStringAsFixed(1),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (fare > 0) ...[
            const Divider(color: Colors.white12, height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (distKm.isNotEmpty)
                  _MetaChip(icon: Icons.route_outlined, label: '$distKm km'),
                _MetaChip(
                  icon: Icons.payments_outlined,
                  label: '$fare XAF',
                  highlight: true,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Carte aucun chauffeur
// ═══════════════════════════════════════════════════════════════════

class _NoDriversCard extends StatelessWidget {
  const _NoDriversCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.no_transfer_rounded,
                color: Colors.orange.shade700, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aucun taxi disponible',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aucun chauffeur n\'a répondu dans les 60s. Réessayez dans quelques instants.',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Bannière d'erreur
// ═══════════════════════════════════════════════════════════════════

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Helpers visuels
// ═══════════════════════════════════════════════════════════════════

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String   label;
  final bool     highlight;
  const _MetaChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppColors.secondary : Colors.white70;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}

class _BreakdownItem extends StatelessWidget {
  final String label;
  final int    amount;
  const _BreakdownItem({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white38,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$amount XAF',
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Booking Button — multi-état
// ═══════════════════════════════════════════════════════════════════

class _BookingButton extends StatelessWidget {
  final MapProvider                 mapModel;
  final CurrentRideCreationProvider rideCreation;

  const _BookingButton({
    required this.mapModel,
    required this.rideCreation,
  });

  @override
  Widget build(BuildContext context) {
    final state   = mapModel.bookingState;
    final loading = state == BookingState.requesting;

    String label;
    VoidCallback? onTap;
    List<Color> gradientColors = [AppColors.secondary, const Color(0xFFEA580C)];

    switch (state) {
      case BookingState.idle:
      case BookingState.pickupSet:
        label = 'Définir la destination';
        onTap = null;
        break;

      case BookingState.routeReady:
        final est = mapModel.currentEstimation;
        label = est != null
            ? 'Commander · ${est.fareFormatted}'
            : 'Trouver un taxi';
        onTap = mapModel.requestRide;
        break;

      case BookingState.requesting:
        label = 'Connexion…';
        onTap = null;
        break;

      case BookingState.searching:
        label = 'Annuler la recherche';
        onTap = mapModel.cancelRide;
        gradientColors = [Colors.blueGrey.shade700, Colors.blueGrey.shade500];
        break;

      case BookingState.matched:
        label = 'Suivre le chauffeur →';
        onTap = () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RideTrackingScreen()),
        );
        gradientColors = [const Color(0xFF22C55E), const Color(0xFF16A34A)];
        break;

      case BookingState.noDrivers:
        label = 'Réessayer';
        onTap = mapModel.resetBooking;
        gradientColors = [Colors.orange.shade700, Colors.orange.shade500];
        break;

      case BookingState.cancelled:
        label = 'Recommencer';
        onTap = mapModel.resetBooking;
        gradientColors = [Colors.blueGrey.shade700, Colors.blueGrey.shade500];
        break;
    }

    final isActive = onTap != null && !loading;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isActive
                ? gradientColors
                : [Colors.grey.shade300, Colors.grey.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: gradientColors.first.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  )
                ]
              : [],
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5),
                )
              : Text(
                  label,
                  style: TextStyle(
                    color: isActive ? Colors.white : Colors.grey.shade600,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }
}
