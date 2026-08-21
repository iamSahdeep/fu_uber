import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/animations/app_animations.dart';
import '../../../../core/utils/basic_shape_utils.dart';
import 'search_destination_screen.dart';
import '../providers/map_provider.dart';
import '../providers/ui_notifiers_provider.dart';
import '../../../f1_auth/presentation/providers/profile_provider.dart';
import '../widgets/predictions_autocomplete.dart';
import '../widgets/bottom_sheet_menu_map.dart';
import '../../../f1_auth/presentation/screens/profile_screen.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';

class B2HomeScreen extends StatefulWidget {
  static const route = "/b2HomeScreen";
  static const TAG = "B2HomeScreen";

  const B2HomeScreen({Key? key}) : super(key: key);

  @override
  _B2HomeScreenState createState() => _B2HomeScreenState();
}

class _B2HomeScreenState extends State<B2HomeScreen> with TickerProviderStateMixin {
  late AnimationController loadingController;
  late Animation<double> animation;

  @override
  void initState() {
    super.initState();
    loadingController =
        AnimationController(vsync: this, duration: const Duration(seconds: 5));
    animation = Tween<double>(begin: 0, end: 40).animate(CurvedAnimation(
        parent: loadingController, curve: Curves.easeInOutCirc));
    loadingController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        loadingController.reverse(from: 1);
      }
    });
    loadingController.forward();
  }

  @override
  void dispose() {
    loadingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mapModel = Provider.of<MapProvider>(context);
    final userDetailsModel = Provider.of<ProfileProvider>(context);
    final uiNotifiersModel = Provider.of<UINotifiersProvider>(context);
    final isDriver = userDetailsModel.currentProfile?.isDriver ?? false;

    if (isDriver) {
      // ── POINT DE VUE CHAUFFEUR ──────────────────────────────────────────
      return Scaffold(
        body: Stack(
          children: [
            // Carte Google Map prenant tout l'écran
            GoogleMap(
              initialCameraPosition: CameraPosition(
                  target: mapModel.currentPosition ?? const LatLng(4.0511, 9.7679), // Douala par défaut
                  zoom: mapModel.currentZoom),
              onMapCreated: mapModel.onMapCreated,
              mapType: MapType.normal,
              rotateGesturesEnabled: false,
              tiltGesturesEnabled: false,
              zoomGesturesEnabled: true,
              markers: mapModel.markers,
              onCameraMove: mapModel.onCameraMove,
              polylines: mapModel.polyLines,
            ),
            
            // Bouton retour flottant en haut à gauche
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(left: 20.0, top: 12.0),
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.primary, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ),
            
            // Bandeau d'erreurs flottant résilient en haut
            _buildErrorBanners(mapModel),
            
            // Bouton Ma position flottant à droite au dessus du HUD
            Positioned(
              bottom: 280,
              right: 20,
              child: FloatingActionButton(
                onPressed: mapModel.onMyLocationFabClicked,
                backgroundColor: AppColors.primary,
                mini: true,
                child: const Icon(Icons.my_location, color: Colors.white),
              ),
            ),
            
            // HUD Chauffeur Premium en bas
            Align(
              alignment: Alignment.bottomCenter,
              child: _buildDriverHUD(context, mapModel, userDetailsModel),
            ),
          ],
        ),
      );
    }

    // ── POINT DE VUE PASSAGER ───────────────────────────────────────────
    return Material(
      child: Scaffold(
          resizeToAvoidBottomInset: true,
          body: Stack(
            children: <Widget>[
              SlidingUpPanel(
                onPanelSlide: uiNotifiersModel.setOriginDestinationVisibility,
                onPanelOpened: () {
                  uiNotifiersModel.onPanelOpen();
                  mapModel.panelIsOpened();
                },
                onPanelClosed: () {
                  uiNotifiersModel.onPanelClosed();
                  mapModel.panelIsClosed();
                },
                maxHeight: MediaQuery.of(context).size.height / 1.3,
                parallaxEnabled: true,
                parallaxOffset: 0.5,
                color: Colors.transparent,
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    blurRadius: 8.0,
                    color: Color.fromRGBO(0, 0, 0, 0),
                  )
                ],
                controller: uiNotifiersModel.panelController,
                borderRadius: ShapeUtils.borderRadiusGeometry,
                body: GoogleMap(
                  initialCameraPosition: CameraPosition(
                      target: mapModel.currentPosition ?? const LatLng(28.612912, 77.227321),
                      zoom: mapModel.currentZoom),
                  onMapCreated: mapModel.onMapCreated,
                  mapType: MapType.normal,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                  zoomGesturesEnabled: true,
                  markers: mapModel.markers,
                  onCameraMove: mapModel.onCameraMove,
                  polylines: mapModel.polyLines,
                ),
                collapsed: _CollapsedPanel(mapModel: mapModel),
                panel: const BottomSheetMapMenu(),
              ),
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: SizedBox(),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 40.0, right: 20),
                          child: SizedBox(
                            height: 50,
                            child: InkResponse(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const ProfileScreen()),
                                );
                              },
                              child: ClipOval(
                                child: FadeInImage(
                                    placeholder: const AssetImage(
                                        "images/destinationIcon.png"),
                                    image: NetworkImage(
                                        userDetailsModel.photoUrl,
                                        scale: 0.5)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Visibility(
                      visible:
                      uiNotifiersModel.originDestinationVisibility < 0.2 ||
                          uiNotifiersModel.searchingRide
                          ? false
                          : true,
                      child: Opacity(
                        opacity: uiNotifiersModel.originDestinationVisibility,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                              border: Border.all(color: Colors.grey.shade100, width: 1.5),
                            ),
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Padding(
                                  padding: const EdgeInsets.only(top: 16.0, right: 12),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.radio_button_checked, color: AppColors.success, size: 20),
                                      Container(
                                        width: 2,
                                        height: 40,
                                        color: Colors.grey.shade300,
                                      ),
                                      const Icon(Icons.location_on, color: AppColors.secondary, size: 20),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    children: <Widget>[
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: PredictionListAutoComplete(
                                          data: mapModel.pickupPredictions,
                                          textField: TextField(
                                            cursorColor: Colors.black,
                                            onSubmitted: mapModel.onPickupTextFieldChanged,
                                            controller: mapModel.pickupFormFieldController,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                            decoration: const InputDecoration(
                                              labelText: "Point de départ",
                                              labelStyle: TextStyle(color: AppColors.textGrey, fontSize: 13),
                                              border: InputBorder.none,
                                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                                            ),
                                          ),
                                          itemTap: mapModel.onPickupPredictionItemClick,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: PredictionListAutoComplete(
                                          data: mapModel.destinationPredictions,
                                          textField: TextField(
                                            cursorColor: Colors.black,
                                            onSubmitted: mapModel.onDestinationTextFieldChanged,
                                            controller: mapModel.destinationFormFieldController,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                            decoration: const InputDecoration(
                                              labelText: "Destination",
                                              labelStyle: TextStyle(color: AppColors.textGrey, fontSize: 13),
                                              border: InputBorder.none,
                                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                                            ),
                                          ),
                                          itemTap: mapModel.onDestinationPredictionItemClick,
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Top-level passenger warning banners
              _buildErrorBanners(mapModel),
            ],
          )),
    );
  }

  // ── HUD CHAUFFEUR PREMIUM GLASSMORPHISM ────────────────────────────────
  Widget _buildDriverHUD(BuildContext context, MapProvider mapModel, ProfileProvider profile) {
    final driver = profile.currentProfile?.driverProfile;
    final plate = driver?.vehiclePlate ?? "LT-884-AB";
    final model = driver?.vehicleModel ?? "Toyota Corolla";
    final type = driver?.vehicleType ?? "TAXI";
    final rating = driver?.rating ?? 4.8;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF0A1628).withOpacity(0.85),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withOpacity(0.12),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Titre statut avec point clignotant
                Row(
                  children: [
                    _DriverPulseDot(isOnline: mapModel.isDriverOnline),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mapModel.isDriverOnline ? "EN LIGNE" : "HORS LIGNE",
                            style: TextStyle(
                              color: mapModel.isDriverOnline ? const Color(0xFF22C55E) : Colors.grey.shade400,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mapModel.isDriverOnline
                                ? "En attente de courses dans Douala..."
                                : "Passez en ligne pour recevoir des courses.",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const Divider(color: Colors.white24, height: 28),

                // Détails véhicule et note
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        type == "MOTO" ? Icons.motorcycle_rounded : Icons.directions_car_rounded,
                        color: AppColors.secondary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            model,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  plate,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Bouton tactile premium
                GestureDetector(
                  onTap: () => mapModel.toggleDriverOnline(!mapModel.isDriverOnline),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: mapModel.isDriverOnline
                            ? [const Color(0xFF22C55E), const Color(0xFF16A34A)]
                            : [AppColors.secondary, const Color(0xFFEA580C)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: (mapModel.isDriverOnline ? const Color(0xFF22C55E) : AppColors.secondary).withOpacity(0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Center(
                      child: mapModel.isDriverToggleLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : Text(
                              mapModel.isDriverOnline ? "SE METTRE HORS LIGNE" : "PASSER EN LIGNE",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                letterSpacing: 1.2,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── BANDEAUX D'ERREURS RÉSILIENTS EN VERRE DÉPOLI ───────────────────────
  Widget _buildErrorBanners(MapProvider mapModel) {
    String? errorMsg;
    IconData icon = Icons.warning_amber_rounded;
    Color color = Colors.red;

    if (!mapModel.hasGpsPermission) {
      errorMsg = "Accès GPS refusé. Veuillez autoriser la localisation dans vos réglages.";
    } else if (!mapModel.isGpsEnabled) {
      errorMsg = "GPS désactivé. Veuillez activer les services de localisation.";
      icon = Icons.gps_off_rounded;
    } else if (mapModel.bookingError.isNotEmpty) {
      errorMsg = mapModel.bookingError;
      icon = Icons.cloud_off_rounded;
      if (mapModel.bookingError.contains('reconnexion') || mapModel.bookingError.contains('connexion')) {
        color = Colors.amber.shade800;
        icon = Icons.sync_problem_rounded;
      }
    }

    if (errorMsg == null) return const SizedBox.shrink();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.25), width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      errorMsg,
                      style: TextStyle(
                        color: color,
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
    );
  }
}

// ── COLLAPSED PANEL PASSAGER ────────────────────────────────────────
class _CollapsedPanel extends StatelessWidget {
  final MapProvider mapModel;
  const _CollapsedPanel({required this.mapModel});

  @override
  Widget build(BuildContext context) {
    final count = mapModel.nearbyDriversCount;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft:  Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
            child: Row(
              children: [
                // Champ destination factice (tape pour ouvrir)
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      AppAnimations.slideUp(SearchDestinationScreen(
                        originLat: mapModel.currentPosition?.latitude ?? 3.848,
                        originLng: mapModel.currentPosition?.longitude ?? 11.502,
                        originAddress: mapModel.pickupFormFieldController.text.isNotEmpty
                            ? mapModel.pickupFormFieldController.text
                            : 'Position actuelle',
                      )),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.bgLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded,
                              color: AppColors.secondary, size: 18),
                          const SizedBox(width: 10),
                          Text(
                            'Où allez-vous ?',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          if (count > 0)
                            AnimatedOpacity(
                              opacity: count > 0 ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 500),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.success.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: AppColors.success,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$count taxi${count > 1 ? 's' : ''}',
                                      style: const TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Bouton Ma position
                GestureDetector(
                  onTap: mapModel.onMyLocationFabClicked,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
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
}

// ── POINT CLIGNOTANT CHAUFFEUR HAUTE FLUIDITÉ ───────────────────────────
class _DriverPulseDot extends StatefulWidget {
  final bool isOnline;
  const _DriverPulseDot({required this.isOnline});

  @override
  State<_DriverPulseDot> createState() => _DriverPulseDotState();
}

class _DriverPulseDotState extends State<_DriverPulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.isOnline ? const Color(0xFF22C55E) : Colors.grey.shade500;
    
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController),
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: activeColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: activeColor.withValues(alpha: 0.6),
              blurRadius: 10,
              spreadRadius: 2,
            )
          ],
        ),
      ),
    );
  }
}
