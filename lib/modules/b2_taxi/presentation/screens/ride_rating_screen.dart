import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/taxi_service.dart';

class RideRatingScreen extends StatefulWidget {
  final String rideId;
  final String driverFirstName;
  final String driverLastName;
  final String? driverPhotoUrl;

  const RideRatingScreen({
    super.key,
    required this.rideId,
    required this.driverFirstName,
    required this.driverLastName,
    this.driverPhotoUrl,
  });

  @override
  State<RideRatingScreen> createState() => _RideRatingScreenState();
}

class _RideRatingScreenState extends State<RideRatingScreen>
    with TickerProviderStateMixin {
  int    _stars       = 0;
  bool   _submitting  = false;
  bool   _submitted   = false;
  final  _commentCtrl = TextEditingController();
  final  Set<String> _selectedTags = {};

  late final List<AnimationController> _starCtrls;

  static const _positiveTags = [
    'Conduite sûre', 'Ponctuel', 'Véhicule propre', 'Poli', 'Musique agréable',
  ];
  static const _negativeTags = [
    'Conduite dangereuse', 'En retard', 'Mauvaise attitude', 'Mauvais itinéraire',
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
    _commentCtrl.dispose();
    super.dispose();
  }

  void _tapStar(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _stars = index + 1;
      _selectedTags.clear();
    });
    _starCtrls[index]
      ..value = 0.8
      ..animateTo(1.0, curve: Curves.elasticOut);
  }

  Future<void> _submit() async {
    if (_stars == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez un nombre d\'étoiles')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await TaxiService.instance.rateRide(
        rideId:  widget.rideId,
        score:   _stars,
        comment: _commentCtrl.text.trim().isEmpty
            ? null
            : _commentCtrl.text.trim(),
      );
      HapticFeedback.heavyImpact();
      setState(() { _submitting = false; _submitted = true; });
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (_) {
      setState(() => _submitting = false);
      if (mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) return _buildSuccessState();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.gray600),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Évaluer la course',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppColors.gray900,
            )),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── Driver avatar ────────────────────────────────
            Column(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.accentLight,
                  backgroundImage: widget.driverPhotoUrl != null
                      ? NetworkImage(widget.driverPhotoUrl!)
                      : null,
                  child: widget.driverPhotoUrl == null
                      ? Text(
                          widget.driverFirstName.isNotEmpty
                              ? widget.driverFirstName[0].toUpperCase()
                              : 'D',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  '${widget.driverFirstName} ${widget.driverLastName}'.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.gray900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text('Comment s\'est passée votre course ?',
                    style: TextStyle(
                      color: AppColors.gray400,
                      fontSize: 14,
                    )),
              ],
            ).animate().fadeIn(duration: 300.ms),
            const SizedBox(height: 32),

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
                        size: 48,
                        color: filled ? Colors.amber : AppColors.gray200,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            if (_stars > 0)
              Text(
                ['', 'Très mauvais', 'Mauvais', 'Correct', 'Bien', 'Excellent'][_stars],
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: _stars >= 4 ? AppColors.success : AppColors.warning,
                ),
              ).animate().fadeIn(duration: 200.ms),
            const SizedBox(height: 24),

            // ── Tags ─────────────────────────────────────────
            if (_stars > 0) ...[
              Wrap(
                spacing: 8, runSpacing: 8,
                children: _tags.asMap().entries.map((e) {
                  final selected = _selectedTags.contains(e.value);
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        if (selected) _selectedTags.remove(e.value);
                        else          _selectedTags.add(e.value);
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.secondary.withValues(alpha: 0.1)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? AppColors.secondary
                              : AppColors.gray200,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(e.value,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? AppColors.secondary
                                : AppColors.gray600,
                          )),
                    ),
                  )
                      .animate(delay: (40 * e.key).ms)
                      .fadeIn(duration: 200.ms)
                      .scale(begin: const Offset(0.9, 0.9));
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ── Comment ─────────────────────────────────────
              TextField(
                controller: _commentCtrl,
                maxLines: 3,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Commentaire optionnel...',
                  hintStyle: const TextStyle(color: AppColors.gray400),
                  filled: true,
                  fillColor: AppColors.gray50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ],
            const SizedBox(height: 32),

            // ── Submit button ────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _stars > 0 && !_submitting ? _submit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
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
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessState() => Scaffold(
    backgroundColor: Colors.white,
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 72),
          const SizedBox(height: 16),
          const Text('Merci pour votre avis !',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: AppColors.gray900,
              )),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms)
        .scale(begin: const Offset(0.8, 0.8)),
  );
}
