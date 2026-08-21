import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/animations/app_animations.dart';
import '../../data/models/estimation_model.dart';
import '../../data/repositories/taxi_service.dart';
import '../widgets/service_class_card.dart';
import 'driver_matching_screen.dart';

class RideRequestScreen extends StatefulWidget {
  final double originLat;
  final double originLng;
  final String originAddress;
  final double destLat;
  final double destLng;
  final String destAddress;

  const RideRequestScreen({
    super.key,
    required this.originLat,
    required this.originLng,
    required this.originAddress,
    required this.destLat,
    required this.destLng,
    required this.destAddress,
  });

  @override
  State<RideRequestScreen> createState() => _RideRequestScreenState();
}

class _RideRequestScreenState extends State<RideRequestScreen>
    with SingleTickerProviderStateMixin {
  String _selectedClass = 'eco';
  bool   _textOnly      = false;
  final  _noteCtrl       = TextEditingController();
  final  _forSomeoneCtrl = TextEditingController();
  bool   _forSomeone    = false;
  bool   _isCommanding  = false;

  // API data
  EstimateClassesResponse? _estimate;
  bool   _estimateLoading = true;
  String? _estimateError;

  late final MapController _mapCtrl;

  // Displayed classes — API if available, fallback to defaults
  List<ServiceClassData> get _displayClasses {
    if (_estimate == null) return ServiceClassData.defaults;
    return _estimate!.classes.map((c) {
      final def = ServiceClassData.defaults
          .firstWhere((d) => d.id == c.id, orElse: () => ServiceClassData.defaults.first);
      return ServiceClassData(
        id:          c.id,
        name:        def.name,
        description: def.description,
        priceXaf:    c.priceXaf,
        etaMin:      c.etaMin,
        available:   c.available,
        vehicleIcon: def.vehicleIcon,
        accentColor: def.accentColor,
      );
    }).toList();
  }

  ServiceClassData get _selected {
    final list = _displayClasses;
    try { return list.firstWhere((c) => c.id == _selectedClass); }
    catch (_) { return list.first; }
  }

  // Real polyline from API, or straight line fallback
  List<LatLng> get _routePoints {
    final pts = _estimate?.route.points ?? [];
    if (pts.isNotEmpty) {
      return pts.map((p) => LatLng(p[0], p[1])).toList();
    }
    return [_origin, _dest];
  }

  @override
  void initState() {
    super.initState();
    _mapCtrl = MapController();
    _loadEstimate();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _forSomeoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEstimate() async {
    try {
      final resp = await TaxiService.instance.estimateClasses(
        originLat: widget.originLat,
        originLng: widget.originLng,
        destLat:   widget.destLat,
        destLng:   widget.destLng,
      );
      if (!mounted) return;
      setState(() {
        _estimate        = resp;
        _estimateLoading = false;
        // auto-select first available class
        final first = resp.classes.firstWhere(
          (c) => c.available,
          orElse: () => resp.classes.first,
        );
        _selectedClass = first.id;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _estimateLoading = false;
        _estimateError   = e.toString();
      });
    }
  }

  LatLng get _origin => LatLng(widget.originLat, widget.originLng);
  LatLng get _dest   => LatLng(widget.destLat,   widget.destLng);

  LatLng get _mapCenter => LatLng(
    (widget.originLat + widget.destLat) / 2,
    (widget.originLng + widget.destLng) / 2,
  );

  Future<void> _commander() async {
    HapticFeedback.mediumImpact();
    setState(() => _isCommanding = true);

    // Vérification solde wallet préalable (Checklist Passager Section 10)
    try {
      final walletData = await TaxiService.instance.getWalletBalance();
      final data = walletData['data'] as Map<String, dynamic>? ?? walletData;
      final balance = (data['balance'] as num? ?? 0).toInt();
      final requiredFare = _selected.priceXaf;

      if (balance < requiredFare) {
        if (!mounted) return;
        setState(() => _isCommanding = false);
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Solde Wallet Insuffisant'),
            content: Text(
              'Votre solde disponible est de $balance XAF. '
              'La course sélectionnée coûte $requiredFare XAF.\n\n'
              'Veuillez recharger votre compte avant de commander.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fermer'),
              ),
            ],
          ),
        );
        return;
      }
    } catch (_) {
      // Ignorer si indisponible, le serveur vérifiera de toute façon sur REQUEST_RIDE
    }

    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      AppAnimations.slideLeft(DriverMatchingScreen(
        originLat:       widget.originLat,
        originLng:       widget.originLng,
        originAddress:   widget.originAddress,
        destLat:         widget.destLat,
        destLng:         widget.destLng,
        destAddress:     widget.destAddress,
        serviceClass:    _selectedClass,
        fareXaf:         _selected.priceXaf,
        driverNote:      _noteCtrl.text.trim(),
        forSomeonePhone: _forSomeone ? _forSomeoneCtrl.text.trim() : null,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortOrigin = widget.originAddress.split(',').first;
    final shortDest   = widget.destAddress.split(',').first;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppColors.primary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          children: [
            Text('$shortOrigin → $shortDest',
                style: const TextStyle(
                  color: AppColors.gray900,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('Sélectionner une classe',
                style: const TextStyle(
                  color: AppColors.gray400,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                )),
          ],
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.gray100),
        ),
      ),
      body: Column(
        children: [
          // ── MiniMap ──────────────────────────────────────────
          SizedBox(
            height: 190,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(0)),
              child: FlutterMap(
                mapController: _mapCtrl,
                options: MapOptions(
                  initialCenter: _mapCenter,
                  initialZoom:   13,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.saamaya.fu_uber',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 4,
                        color: AppColors.success,
                        borderColor: Colors.white,
                        borderStrokeWidth: 1,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _origin,
                        width: 28, height: 28,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.circle,
                              color: Colors.white, size: 10),
                        ),
                      ),
                      Marker(
                        point: _dest,
                        width: 32, height: 32,
                        child: const Icon(Icons.location_on,
                            color: AppColors.secondary, size: 32),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ).animate().fadeIn(duration: 400.ms),

          // ── Best option badge ────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded,
                          color: AppColors.success, size: 14),
                      SizedBox(width: 4),
                      Text('Le plus rapide',
                          style: TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          )),
                    ],
                  ),
                ),
                const Spacer(),
                Text('${_selected.etaMin} min · ',
                    style: const TextStyle(
                        color: AppColors.gray400, fontSize: 12)),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    '${_selected.priceXaf} F',
                    key: ValueKey(_selectedClass),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.gray900,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Classes ──────────────────────────────────────────
          Expanded(
            child: ListView(
              children: [
                ..._displayClasses.asMap().entries.map((e) =>
                  ServiceClassCard(
                    data:       e.value,
                    isSelected: _selectedClass == e.value.id,
                    onTap: () => setState(
                        () => _selectedClass = e.value.id),
                  )
                      .animate(delay: (60 * e.key).ms)
                      .fadeIn(duration: 300.ms)
                      .slideX(begin: 0.05, end: 0),
                ),

                // ── Extra options ─────────────────────────────
                const _SectionDivider(),
                _ExpandableOption(
                  icon:  Icons.chat_bubble_outline_rounded,
                  label: 'Commentaire pour le conducteur',
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      controller: _noteCtrl,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Ex: "Appelez à l\'arrivée"',
                        hintStyle: const TextStyle(
                            color: AppColors.gray400),
                        filled: true,
                        fillColor: AppColors.gray50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.all(12),
                      ),
                    ),
                  ),
                ),
                _ExpandableOption(
                  icon:  Icons.person_add_alt_1_rounded,
                  label: 'Commander pour quelqu\'un d\'autre',
                  child: _forSomeone
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: TextField(
                            controller: _forSomeoneCtrl,
                            keyboardType: TextInputType.phone,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: '+237 6XX XXX XXX',
                              hintStyle: const TextStyle(
                                  color: AppColors.gray400),
                              filled: true,
                              fillColor: AppColors.gray50,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(Icons.phone_rounded,
                                  size: 18, color: AppColors.gray400),
                              contentPadding: const EdgeInsets.all(12),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                  onToggle: (v) => setState(() => _forSomeone = v),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_off_rounded,
                          size: 20, color: AppColors.gray600),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Je ne peux communiquer que par écrit',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.gray900,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _textOnly,
                        onChanged: (v) => setState(() => _textOnly = v),
                        activeThumbColor: AppColors.secondary,
                        activeTrackColor: AppColors.secondary.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),

      // ── Bottom Bar ───────────────────────────────────────────
      bottomSheet: _BottomBar(
        selectedClass:  _selected,
        isLoading:      _isCommanding || _estimateLoading,
        onCommander:    _estimateLoading ? () {} : _commander,
      ),
    );
  }
}

// ── Bottom action bar ─────────────────────────────────────────────
class _BottomBar extends StatelessWidget {
  final ServiceClassData selectedClass;
  final bool             isLoading;
  final VoidCallback     onCommander;

  const _BottomBar({
    required this.selectedClass,
    required this.isLoading,
    required this.onCommander,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: Row(
      children: [
        // Payment chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.gray50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gray200),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_wallet_rounded,
                  size: 16, color: AppColors.primary),
              SizedBox(width: 6),
              Text('SaamayaPay',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  )),
            ],
          ),
        ),
        const SizedBox(width: 10),

        // Commander button
        Expanded(
          child: GestureDetector(
            onTap: isLoading ? null : onCommander,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.secondary.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        width: 22, height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text(
                        'Commander',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: 0.3,
                        ),
                      ),
              ),
            ),
          ),
        ),

        // Chevron (payment options)
        const SizedBox(width: 8),
        Container(
          width: 44, height: 52,
          decoration: BoxDecoration(
            color: AppColors.gray50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gray200),
          ),
          child: const Icon(Icons.keyboard_arrow_down_rounded,
              color: AppColors.gray600),
        ),
      ],
    ),
  );
}

// ── Expandable option row ─────────────────────────────────────────
class _ExpandableOption extends StatefulWidget {
  final IconData   icon;
  final String     label;
  final Widget     child;
  final void Function(bool)? onToggle;

  const _ExpandableOption({
    required this.icon,
    required this.label,
    required this.child,
    this.onToggle,
  });

  @override
  State<_ExpandableOption> createState() => _ExpandableOptionState();
}

class _ExpandableOptionState extends State<_ExpandableOption> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: () {
          setState(() => _expanded = !_expanded);
          widget.onToggle?.call(_expanded);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(widget.icon,
                  size: 20, color: AppColors.gray600),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.gray900,
                    )),
              ),
              Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_right_rounded,
                color: AppColors.gray400,
                size: 20,
              ),
            ],
          ),
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: _expanded ? widget.child : const SizedBox.shrink(),
      ),
    ],
  );
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 8),
      Divider(color: AppColors.gray100, thickness: 1, height: 1),
      const SizedBox(height: 8),
    ],
  );
}
