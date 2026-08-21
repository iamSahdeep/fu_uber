import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class ServiceClassData {
  final String id;
  final String name;
  final String description;
  final int    priceXaf;
  final int    etaMin;
  final bool   available;
  final IconData vehicleIcon;
  final Color  accentColor;

  const ServiceClassData({
    required this.id,
    required this.name,
    required this.description,
    required this.priceXaf,
    required this.etaMin,
    required this.available,
    required this.vehicleIcon,
    required this.accentColor,
  });

  static List<ServiceClassData> defaults = const [
    ServiceClassData(
      id: 'eco', name: 'Éco', description: 'Confortable et économique',
      priceXaf: 950, etaMin: 5, available: true,
      vehicleIcon: Icons.directions_car, accentColor: AppColors.classEco,
    ),
    ServiceClassData(
      id: 'confort', name: 'Confort', description: 'Véhicule climatisé',
      priceXaf: 1050, etaMin: 6, available: true,
      vehicleIcon: Icons.airport_shuttle, accentColor: AppColors.classConfort,
    ),
    ServiceClassData(
      id: 'confort_plus', name: 'Confort+', description: 'Berline premium',
      priceXaf: 1200, etaMin: 8, available: true,
      vehicleIcon: Icons.directions_car_filled, accentColor: AppColors.classConfortPlus,
    ),
  ];
}

class ServiceClassCard extends StatefulWidget {
  final ServiceClassData data;
  final bool             isSelected;
  final VoidCallback     onTap;

  const ServiceClassCard({
    super.key,
    required this.data,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<ServiceClassCard> createState() => _ServiceClassCardState();
}

class _ServiceClassCardState extends State<ServiceClassCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
    _scale = _ctrl;
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _onTapDown(_) => _ctrl.reverse();
  void _onTapUp(_)   { _ctrl.forward(); widget.onTap(); }
  void _onTapCancel() => _ctrl.forward();

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;
    final data     = widget.data;

    return GestureDetector(
      onTapDown:   _onTapDown,
      onTapUp:     _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? data.accentColor.withValues(alpha: 0.06) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? data.accentColor : AppColors.gray200,
              width: selected ? 2.0 : 1.0,
            ),
            boxShadow: selected ? [
              BoxShadow(
                color: data.accentColor.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ] : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Vehicle icon + ETA badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: data.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(data.vehicleIcon, color: data.accentColor, size: 28),
                  ),
                  Positioned(
                    bottom: -6, left: 0, right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.gray900,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${data.etaMin} min.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20),

              // Name + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.gray900,
                        )),
                    const SizedBox(height: 3),
                    Text(data.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.gray400,
                        )),
                  ],
                ),
              ),

              // Price
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: selected ? 17 : 15,
                      color: selected ? data.accentColor : AppColors.gray900,
                    ),
                    child: Text('${data.priceXaf} F'),
                  ),
                  const SizedBox(height: 6),
                  // Selection indicator
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? data.accentColor : Colors.transparent,
                      border: Border.all(
                        color: selected ? data.accentColor : AppColors.gray200,
                        width: 2,
                      ),
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 13)
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
