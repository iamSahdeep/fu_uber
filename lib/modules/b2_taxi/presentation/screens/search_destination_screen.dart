import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/animations/app_animations.dart';
import '../../data/models/estimation_model.dart';
import '../../data/repositories/taxi_service.dart';
import 'ride_request_screen.dart';
import 'map_picker_screen.dart';

class SearchDestinationScreen extends StatefulWidget {
  final double originLat;
  final double originLng;
  final String originAddress;

  const SearchDestinationScreen({
    super.key,
    required this.originLat,
    required this.originLng,
    required this.originAddress,
  });

  @override
  State<SearchDestinationScreen> createState() =>
      _SearchDestinationScreenState();
}

class _SearchDestinationScreenState extends State<SearchDestinationScreen>
    with SingleTickerProviderStateMixin {
  final _searchCtrl  = TextEditingController();
  final _searchFocus = FocusNode();

  bool   _isLoading   = false;
  String _query       = '';
  Timer? _debounce;

  List<AutocompleteResult> _recents   = [];
  List<SavedAddress>       _saved     = [];
  List<AutocompleteResult> _results   = [];
  bool                     _initDone  = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _searchFocus.requestFocus();
      _loadInitialData();
    });
    _searchCtrl.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        TaxiService.instance.getRecentDestinations(
          lat: widget.originLat, lng: widget.originLng),
        TaxiService.instance.getSavedAddresses(),
      ]);
      if (!mounted) return;
      setState(() {
        _recents  = results[0] as List<AutocompleteResult>;
        _saved    = results[1] as List<SavedAddress>;
        _initDone = true;
      });
    } catch (_) {
      if (mounted) setState(() => _initDone = true);
    }
  }

  void _onQueryChanged() {
    final q = _searchCtrl.text.trim();
    if (q == _query) return;
    setState(() => _query = q);
    _debounce?.cancel();
    if (q.isEmpty) {
      setState(() { _isLoading = false; _results = []; });
      return;
    }
    setState(() => _isLoading = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(q));
  }

  Future<void> _search(String q) async {
    try {
      final list = await TaxiService.instance.autocomplete(
        q:   q,
        lat: widget.originLat,
        lng: widget.originLng,
      );
      if (!mounted || _query != q) return;
      setState(() { _isLoading = false; _results = list; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _selectResult(AutocompleteResult r) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      AppAnimations.slideLeft(RideRequestScreen(
        originLat:     widget.originLat,
        originLng:     widget.originLng,
        originAddress: widget.originAddress,
        destLat:       r.lat,
        destLng:       r.lng,
        destAddress:   r.name,
      )),
    );
  }

  void _selectSaved(SavedAddress s) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      AppAnimations.slideLeft(RideRequestScreen(
        originLat:     widget.originLat,
        originLng:     widget.originLng,
        originAddress: widget.originAddress,
        destLat:       s.lat,
        destLng:       s.lng,
        destAddress:   s.name,
      )),
    );
  }

  Future<void> _openMapPicker() async {
    final result = await Navigator.of(context).push<MapPickerResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLat: widget.originLat,
          initialLng: widget.originLng,
        ),
      ),
    );
    if (result == null || !mounted) return;
    Navigator.of(context).push(
      AppAnimations.slideLeft(RideRequestScreen(
        originLat:     widget.originLat,
        originLng:     widget.originLng,
        originAddress: widget.originAddress,
        destLat:       result.lat,
        destLng:       result.lng,
        destAddress:   result.address,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                children: [
                  Container(
                    width: 44, height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.gray200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Origin row
                  Row(
                    children: [
                      const Icon(Icons.radio_button_checked,
                          color: AppColors.success, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.originAddress,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppColors.gray600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(children: [
                      Container(width: 2, height: 20,
                          color: AppColors.gray200),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  // Destination input
                  AnimatedContainer(
                    duration: AppAnimations.normal,
                    decoration: BoxDecoration(
                      color: _searchFocus.hasFocus
                          ? AppColors.accentLight
                          : AppColors.gray50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _searchFocus.hasFocus
                            ? AppColors.secondary
                            : AppColors.gray200,
                        width: _searchFocus.hasFocus ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.location_on,
                              color: AppColors.secondary, size: 20),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            focusNode:  _searchFocus,
                            autofocus:  true,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppColors.gray900,
                            ),
                            decoration: const InputDecoration(
                              hintText:       'Où allons-nous ?',
                              hintStyle:      TextStyle(
                                color: AppColors.gray400,
                                fontWeight: FontWeight.w400,
                              ),
                              border:         InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 0, vertical: 14),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _openMapPicker,
                          child: const Text('Carte',
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w700,
                              )),
                        ),
                        if (_query.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: AppColors.gray400, size: 18),
                            onPressed: () => _searchCtrl.clear(),
                          ),
                      ],
                    ),
                  ),
                ],
              )
                  .animate()
                  .fadeIn(duration: 300.ms)
                  .slideY(begin: -0.1, end: 0, duration: 300.ms),
            ),
            const SizedBox(height: 8),
            Divider(color: AppColors.gray100, thickness: 1),

            // ── Results ──────────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? _buildShimmer()
                  : _query.isEmpty
                      ? _buildDefaultList()
                      : _buildSearchResults(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() => ListView.builder(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    itemCount: 5,
    itemBuilder: (_, __) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Shimmer.fromColors(
        baseColor:      AppColors.gray100,
        highlightColor: Colors.white,
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 14, width: 160,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 6)),
                Container(height: 11, width: 220, color: Colors.white),
              ],
            ),
          ),
        ]),
      ),
    ),
  );

  Widget _buildDefaultList() {
    if (!_initDone) return _buildShimmer();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (_saved.isNotEmpty) ...[
          _sectionHeader('Favoris', Icons.bookmark_rounded),
          ..._saved.asMap().entries.map((e) => _SavedTile(
                saved: e.value,
                onTap:  _selectSaved,
              )
                  .animate(delay: (40 * e.key).ms)
                  .fadeIn()
                  .slideX(begin: -0.05)),
        ],
        if (_recents.isNotEmpty) ...[
          _sectionHeader('Récents', Icons.history_rounded),
          ..._recents.asMap().entries.map((e) => _ResultTile(
                result: e.value,
                onTap:  _selectResult,
              )
                  .animate(
                    delay: (40 * e.key + (_saved.length * 40)).ms,
                  )
                  .fadeIn()
                  .slideX(begin: -0.05)),
        ],
        if (_saved.isEmpty && _recents.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(
              children: [
                Icon(Icons.search_rounded,
                    size: 48, color: AppColors.gray200),
                const SizedBox(height: 12),
                const Text(
                  'Tapez une destination\nou appuyez sur Carte',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.gray400, fontSize: 15),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 48, color: AppColors.gray200),
            const SizedBox(height: 12),
            const Text('Aucun résultat',
                style: TextStyle(
                    color: AppColors.gray400, fontSize: 15)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: _results.length,
      itemBuilder: (_, i) => _ResultTile(
        result: _results[i],
        onTap:  _selectResult,
      )
          .animate(delay: (50 * i).ms)
          .fadeIn(duration: 250.ms)
          .slideX(begin: -0.08, end: 0),
    );
  }

  Widget _sectionHeader(String label, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Row(
      children: [
        Icon(icon, size: 14, color: AppColors.gray400),
        const SizedBox(width: 6),
        Text(label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.gray400,
              letterSpacing: 0.8,
            )),
      ],
    ),
  );
}

// ── Result tile (autocomplete) ────────────────────────────────────
class _ResultTile extends StatelessWidget {
  final AutocompleteResult             result;
  final void Function(AutocompleteResult) onTap;
  const _ResultTile({required this.result, required this.onTap});

  IconData get _icon => switch (result.type) {
    'saved'  => Icons.bookmark_rounded,
    'recent' => Icons.history_rounded,
    'poi'    => Icons.store_rounded,
    _        => Icons.location_on_rounded,
  };

  Color get _iconColor => switch (result.type) {
    'saved'  => AppColors.secondary,
    'recent' => AppColors.gray400,
    'poi'    => AppColors.info,
    _        => AppColors.gray600,
  };

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onTap(result),
    splashColor: AppColors.secondary.withValues(alpha: 0.08),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: _iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: _iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.gray900,
                    )),
                const SizedBox(height: 2),
                Text(result.address,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray400,
                    ),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (result.etaMin != null) ...[
            const SizedBox(width: 8),
            Text('${result.etaMin} min',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondary,
                )),
          ],
        ],
      ),
    ),
  );
}

// ── Saved address tile ────────────────────────────────────────────
class _SavedTile extends StatelessWidget {
  final SavedAddress           saved;
  final void Function(SavedAddress) onTap;
  const _SavedTile({required this.saved, required this.onTap});

  IconData get _icon => switch (saved.label.toLowerCase()) {
    'maison' || 'home' => Icons.home_rounded,
    'travail' || 'work' => Icons.work_rounded,
    _ => Icons.bookmark_rounded,
  };

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onTap(saved),
    splashColor: AppColors.secondary.withValues(alpha: 0.08),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: AppColors.secondary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(saved.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.gray900,
                    )),
                const SizedBox(height: 2),
                Text(saved.name,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray400,
                    ),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.gray200, size: 18),
        ],
      ),
    ),
  );
}
