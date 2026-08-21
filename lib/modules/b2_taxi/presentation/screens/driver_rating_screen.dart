import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/taxi_service.dart';

class DriverRatingScreen extends StatefulWidget {
  final String rideId;
  final String passengerFirstName;
  final String passengerLastName;

  const DriverRatingScreen({
    super.key,
    required this.rideId,
    required this.passengerFirstName,
    required this.passengerLastName,
  });

  @override
  State<DriverRatingScreen> createState() => _DriverRatingScreenState();
}

class _DriverRatingScreenState extends State<DriverRatingScreen>
    with TickerProviderStateMixin {
  int  _stars      = 0;
  bool _submitting = false;
  final Set<String> _selectedTags = {};

  late final List<AnimationController> _starCtrls;

  static const _positiveTags = [
    'Respectueux', 'Ponctuel', 'Patient', 'Communication facile',
  ];
  static const _negativeTags = [
    'Impoli', 'En retard', 'Comportement agressif', 'Mauvaise hygiène',
  ];

  List<String> get _tags => _stars >= 4 ? _positiveTags : _negativeTags;

  @override
  void initState() {
    super.initState();
    _starCtrls = List.generate(
      5,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
        lowerBound: 0.8,
        upperBound: 1.2,
        value: 1.0,
      ),
    );
  }

  @override
  void dispose() {
    for (final c in _starCtrls) c.dispose();
    super.dispose();
  }

  void _tapStar(int index) {
    HapticFeedback.lightImpact();
    setState(() { _stars = index + 1; _selectedTags.clear(); });
    _starCtrls[index]
      ..value = 0.8
      ..animateTo(1.0, curve: Curves.elasticOut);
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await TaxiService.instance.ratePassenger(
        rideId:  widget.rideId,
        score:   _stars,
        tags:    _selectedTags.toList(),
      );
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close, color: AppColors.gray600),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text('Évaluer le passager',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppColors.gray900,
          )),
      centerTitle: true,
    ),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // ── Avatar ───────────────────────────────────────
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.gray100,
            child: Text(
              widget.passengerFirstName.isNotEmpty
                  ? widget.passengerFirstName[0].toUpperCase()
                  : 'P',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${widget.passengerFirstName} ${widget.passengerLastName}'.trim(),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 17,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 4),
          const Text('Comment était ce passager ?',
              style: TextStyle(color: AppColors.gray400, fontSize: 14)),
          const SizedBox(height: 28),

          // ── Stars ────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = i < _stars;
              return GestureDetector(
                onTap: () => _tapStar(i),
                child: ScaleTransition(
                  scale: _starCtrls[i],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      filled ? Icons.star_rounded : Icons.star_border_rounded,
                      size: 44,
                      color: filled ? Colors.amber : AppColors.gray200,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),

          // ── Tags ─────────────────────────────────────────
          if (_stars > 0)
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _tags.asMap().entries.map((e) {
                final selected = _selectedTags.contains(e.value);
                return GestureDetector(
                  onTap: () => setState(() {
                    HapticFeedback.selectionClick();
                    if (selected) _selectedTags.remove(e.value);
                    else          _selectedTags.add(e.value);
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.gray200,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(e.value,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? AppColors.primary
                              : AppColors.gray600,
                        )),
                  ),
                )
                    .animate(delay: (40 * e.key).ms)
                    .fadeIn(duration: 200.ms);
              }).toList(),
            ),

          const Spacer(),

          // ── Submit ───────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _stars > 0 && !_submitting ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.gray200,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                  : const Text('Soumettre',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      )),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    ),
  );
}
