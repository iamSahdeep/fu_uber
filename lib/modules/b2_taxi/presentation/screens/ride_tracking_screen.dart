// ════════════════════════════════════════════════════════════════════
// lib/modules/b2_taxi/presentation/screens/ride_tracking_screen.dart
//
// Suivi temps réel de la course (connecté au WebSocket Saamaya)
// Montre : chauffeur, ETA, plaque, statut live
// ════════════════════════════════════════════════════════════════════

import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/ride_booked_provider.dart';
import '../providers/map_provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:url_launcher/url_launcher.dart';

class RideTrackingScreen extends StatelessWidget {
  static const route = '/rideTrackingScreen';

  const RideTrackingScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rp = Provider.of<RideBookedProvider>(context);

    return Scaffold(
      body: Stack(
        children: [
          // ── Carte Google Maps ─────────────────────────────────
          SlidingUpPanel(
            maxHeight: MediaQuery.of(context).size.height * 0.38,
            minHeight: 160,
            parallaxEnabled: true,
            parallaxOffset: 0.4,
            isDraggable: true,
            defaultPanelState: PanelState.OPEN,
            color: Colors.transparent,
            boxShadow: const [],
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
            body: Stack(
              children: [
                Listener(
                  onPointerDown: (_) => rp.onUserMapInteraction(),
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: rp.originLatLng ?? const LatLng(3.848, 11.502),
                      zoom: 15,
                    ),
                    onMapCreated: rp.onMapCreated,
                    mapType: MapType.normal,
                    rotateGesturesEnabled: false,
                    tiltGesturesEnabled: false,
                    zoomGesturesEnabled: true,
                    markers: rp.markers,
                    circles: rp.circles,
                    onCameraMove: rp.onCameraMove,
                    polylines: rp.polyLines,
                  ),
                ),
                if (rp.isMapInteractedByUser)
                  Positioned(
                    bottom: 180,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: InkWell(
                            onTap: rp.forceRecenter,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                color:
                                    const Color(0xFF0A1628).withOpacity(0.85),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.12)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.gps_fixed_rounded,
                                      color: AppColors.secondary, size: 16),
                                  const SizedBox(width: 8),
                                  const Text(
                                    "Recentrer la carte",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            panel: _TrackingPanel(rp: rp),
          ),

          // ── AppBar flottante ──────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _GlassButton(
                    onTap: () => Navigator.of(context).pop(),
                    icon: Icons.arrow_back_ios_new_rounded,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Suivi de course',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black45)],
                    ),
                  ),
                  const Spacer(),
                  _GlassButton(
                    onTap: rp.focusOnRoute,
                    icon: Icons.fit_screen_rounded,
                  ),
                ],
              ),
            ),
          ),

          // ── Connection error banner ───────────────────────────
          if (rp.hasConnectionError)
            Positioned(
              top: 80,
              left: 16,
              right: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade800.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.amber.shade800.withOpacity(0.25),
                          width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sync_problem_rounded,
                            color: Colors.amber.shade800, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Connexion interrompue. Reconnexion en cours...",
                            style: TextStyle(
                              color: Colors.amber.shade800,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ── Glassmorphic Tracking HUD Overlay ─────────────────
          Positioned(
            top: 80 + (rp.hasConnectionError ? 65.0 : 0.0),
            left: 16,
            right: 16,
            child: _GlassmorphicTrackingHUD(rp: rp),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Panneau bas — infos chauffeur
// ═══════════════════════════════════════════════════════════════════

class _TrackingPanel extends StatelessWidget {
  final RideBookedProvider rp;
  const _TrackingPanel({required this.rp});

  @override
  Widget build(BuildContext context) {
    final driver = rp.matchedDriver;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 16),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),

          // ── Status pill ──────────────────────────────────────
          _StatusPill(status: rp.driverStatus),

          const SizedBox(height: 20),

          // ── Driver card ──────────────────────────────────────
          if (driver != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _DriverCard(driver: driver, rp: rp),
            ),

          const Spacer(),

          // ── Bouton annuler ───────────────────────────────────
          if (rp.driverStatus == DriverStatus.OnWay)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: OutlinedButton(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Annuler la course ?'),
                      content: const Text('Des frais peuvent s\'appliquer.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Non'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Oui, annuler',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && context.mounted) {
                    Provider.of<MapProvider>(context, listen: false)
                        .cancelRide();
                    Navigator.of(context).pop();
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  minimumSize: const Size(double.infinity, 52),
                ),
                child: const Text('Annuler la course',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Carte chauffeur ──────────────────────────────────────────────

class _DriverCard extends StatelessWidget {
  final dynamic driver; // MatchedDriver
  final RideBookedProvider rp;
  const _DriverCard({required this.driver, required this.rp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF1E3A5F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Center(
              child: Text(
                driver.firstName.isNotEmpty
                    ? driver.firstName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driver.fullName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  driver.vehicleModel,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                // Plaque
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    driver.plate,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Appel
          if (driver.phone?.toString().isNotEmpty == true)
            GestureDetector(
              onTap: () => launchUrl(Uri(scheme: 'tel', path: driver.phone)),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.call_rounded,
                  color: AppColors.secondary,
                  size: 22,
                ),
              ),
            ),

          if (driver.phone?.toString().isNotEmpty == true)
            const SizedBox(width: 8),

          // Message
          GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => _ChatBottomSheet(rp: rp),
              );
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status pill ─────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final DriverStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    String label;
    Color bg;
    IconData icon;

    switch (status) {
      case DriverStatus.OnWay:
        label = 'Chauffeur en route…';
        bg = AppColors.secondary;
        icon = Icons.directions_car_rounded;
        break;
      case DriverStatus.Reached:
        label = 'Chauffeur arrivé !';
        bg = const Color(0xFF22C55E);
        icon = Icons.location_on_rounded;
        break;
      case DriverStatus.InRide:
        label = 'Course en cours';
        bg = AppColors.primary;
        icon = Icons.speed_rounded;
        break;
      case DriverStatus.Completed:
        label = 'Course terminée ✓';
        bg = Colors.blueGrey;
        icon = Icons.check_circle_rounded;
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: bg.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: bg.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: bg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: bg,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Glassmorphic Tracking HUD Overlay ─────────────────────────────

class _GlassmorphicTrackingHUD extends StatelessWidget {
  final RideBookedProvider rp;
  const _GlassmorphicTrackingHUD({Key? key, required this.rp})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (rp.driverStatus == DriverStatus.Completed) {
      return const SizedBox.shrink();
    }

    String statusTitle;
    String statusSubtitle;
    double progress;
    IconData icon;
    Color color;

    switch (rp.driverStatus) {
      case DriverStatus.OnWay:
        statusTitle = "Votre chauffeur arrive";
        statusSubtitle = rp.driverEta <= 1
            ? "Arrive d'un instant à l'autre"
            : "En route • Approche dans ${rp.driverEta} min";
        progress = 0.35;
        icon = Icons.directions_car_filled_rounded;
        color = AppColors.secondary;
        break;
      case DriverStatus.Reached:
        statusTitle = "Chauffeur arrivé !";
        statusSubtitle = "Votre taxi est au point de rencontre";
        progress = 0.50;
        icon = Icons.door_front_door_rounded;
        color = const Color(0xFF22C55E);
        break;
      case DriverStatus.InRide:
        statusTitle = "Course en cours";
        statusSubtitle =
            "Destination : ${rp.destinationLatLng != null ? 'En route' : 'Douala'}";
        progress = 0.75;
        icon = Icons.map_rounded;
        color = AppColors.primary;
        break;
      case DriverStatus.Completed:
        statusTitle = "Arrivé à destination";
        statusSubtitle = "Merci d'avoir voyagé avec nous !";
        progress = 1.0;
        icon = Icons.stars_rounded;
        color = Colors.blueGrey;
        break;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1628).withOpacity(0.82),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.12),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 15,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          statusSubtitle,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.65),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (rp.driverStatus == DriverStatus.OnWay && rp.driverEta > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "${rp.driverEta} MIN",
                        style: const TextStyle(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              // Live Progress Indicator
              Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 5,
                      color: Colors.white.withOpacity(0.15),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: 5,
                        color: color,
                      ),
                    ),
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

// ── Glass button ─────────────────────────────────────────────────

class _GlassButton extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  const _GlassButton({required this.onTap, required this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Icon(icon, size: 18, color: AppColors.primary),
      ),
    );
  }
}

// ── DOUBLE POINT DE VUE CHAT PANEL (PASSAGER/CHAUFFEUR) ───────────────
class _ChatBottomSheet extends StatefulWidget {
  final RideBookedProvider rp;
  const _ChatBottomSheet({required this.rp});

  @override
  State<_ChatBottomSheet> createState() => _ChatBottomSheetState();
}

class _ChatBottomSheetState extends State<_ChatBottomSheet> {
  final TextEditingController _messageCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.rp.loadChatHistory();
    });
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    widget.rp.sendMessage(text);
    _messageCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 12),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.forum_rounded,
                    color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
                Text(
                  widget.rp.matchedDriver != null
                      ? 'Chat avec ${widget.rp.matchedDriver!.firstName}'
                      : 'Discussion en direct',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close,
                      color: AppColors.primary, size: 20),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
          ),

          const Divider(height: 1),

          // Messages
          Expanded(
            child: widget.rp.isChatHistoryLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.secondary))
                : widget.rp.chatMessages.isEmpty
                    ? Center(
                        child: Text(
                          "Aucun message. Démarrer la discussion.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        reverse: true,
                        itemCount: widget.rp.chatMessages.length,
                        itemBuilder: (context, index) {
                          final msg = widget.rp.chatMessages[
                              widget.rp.chatMessages.length - 1 - index];
                          return _buildMessageBubble(msg);
                        },
                      ),
          ),

          // Message input bar
          Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              top: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _messageCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      cursorColor: AppColors.primary,
                      decoration: const InputDecoration(
                        hintText: "Écrivez votre message...",
                        hintStyle:
                            TextStyle(color: AppColors.textGrey, fontSize: 14),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(dynamic msg) {
    // ChatMessage
    final bool isMe = msg.isMe;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.secondary : Colors.grey.shade100,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft:
                isMe ? const Radius.circular(18) : const Radius.circular(4),
            bottomRight:
                isMe ? const Radius.circular(4) : const Radius.circular(18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              msg.content,
              style: TextStyle(
                color: isMe ? Colors.white : AppColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(msg.createdAt),
              style: TextStyle(
                color: isMe
                    ? Colors.white.withOpacity(0.65)
                    : Colors.grey.shade500,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final min = dt.minute.toString().padLeft(2, '0');
      final hr = dt.hour.toString().padLeft(2, '0');
      return '$hr:$min';
    } catch (_) {
      return '';
    }
  }
}
