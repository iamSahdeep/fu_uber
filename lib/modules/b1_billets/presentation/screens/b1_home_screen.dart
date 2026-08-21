// ════════════════════════════════════════════════════════════════════
// lib/modules/b1_billets/presentation/screens/b1_home_screen.dart
// Recherche publique de voyages interurbains & Billetterie B1
// Base URL : https://api.saamayaocity.com/api/v1/tickets/search
// (Contrat B1 v1.0 §1)
// ════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../f1_auth/presentation/providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../../data/models/trip_model.dart';
import 'passenger_form_screen.dart';
import 'active_ticket_screen.dart';
import 'agent_scanner_screen.dart';

class B1HomeScreen extends StatefulWidget {
  static const route = '/tickets';
  const B1HomeScreen({Key? key}) : super(key: key);

  @override
  State<B1HomeScreen> createState() => _B1HomeScreenState();
}

class _B1HomeScreenState extends State<B1HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Codes gares interurbaines CEMAC (3 lettres)
  final List<Map<String, String>> _stations = [
    {'code': 'DLA', 'name': 'Douala (Gare Bessengue / Ndokoti)'},
    {'code': 'YAO', 'name': 'Yaoundé (Gare Mvan / Voyageurs)'},
    {'code': 'GBV', 'name': 'Libreville (Gare Owendo)'},
    {'code': 'PNO', 'name': 'Pointe-Noire (Gare Centrale)'},
    {'code': 'NDJ', 'name': 'N\'Djamena (Gare Kousseri)'},
    {'code': 'MOU', 'name': 'Moundou (Gare Sud)'},
    {'code': 'BAF', 'name': 'Bafoussam (Gare Ouest)'},
    {'code': 'GAR', 'name': 'Garoua (Gare Nord)'},
  ];

  final List<String> _modes = ['TOUS', 'BUS', 'TRAIN', 'EXPRESS', 'COUCHETTE'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Lancer une recherche initiale par défaut
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<TicketProvider>(context, listen: false);
      if (!provider.hasSearched) {
        provider.searchTrips();
      }
      provider.fetchMyTickets();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showStationPicker(bool isOrigin) {
    final provider = Provider.of<TicketProvider>(context, listen: false);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.primary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isOrigin ? 'Sélectionner la gare de départ' : 'Sélectionner la gare d\'arrivée',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _stations.length,
                  itemBuilder: (context, i) {
                    final st = _stations[i];
                    final code = st['code']!;
                    final name = st['name']!;
                    final isSelected = isOrigin ? provider.originCode == code : provider.destCode == code;

                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.secondary : Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          code,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      title: Text(name, style: const TextStyle(color: Colors.white, fontSize: 14)),
                      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.secondary) : null,
                      onTap: () {
                        if (isOrigin) {
                          provider.setOrigin(code);
                        } else {
                          provider.setDestination(code);
                        }
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _selectDate() async {
    final provider = Provider.of<TicketProvider>(context, listen: false);
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.departureDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.secondary,
              onPrimary: Colors.white,
              surface: AppColors.primary,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      provider.setDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TicketProvider>(context);
    final auth = Provider.of<AuthProvider>(context);

    final isAgentRole = ['AGENT', 'OPERATOR', 'ADMIN', 'SUPER_ADMIN'].contains(auth.currentUser?.role);
    final isSearching = provider.state == TicketState.searching;
    final trips = provider.searchResults;

    return Scaffold(
      backgroundColor: AppColors.primary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Billetterie Interurbaine',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (isAgentRole)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.secondary),
              tooltip: 'Contrôle Agent QR',
              onPressed: () => Navigator.pushNamed(context, AgentScannerScreen.route),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.secondary,
          labelColor: AppColors.secondary,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Rechercher un Voyage'),
            Tab(text: 'Mes Billets Actifs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── ONGLET 1 : RECHERCHE PUBLIQUE DE VOYAGES ───────────────
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Barre de recherche Gares & Date ────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Column(
                    children: [
                      // Gares Départ ➔ Arrivée
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _showStationPicker(true),
                              child: _StationSelectorCard(
                                label: 'Gare Départ',
                                code: provider.originCode,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.secondary, size: 28),
                            onPressed: () => provider.swapOriginDestination(),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _showStationPicker(false),
                              child: _StationSelectorCard(
                                label: 'Gare Arrivée',
                                code: provider.destCode,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Sélection Date
                      GestureDetector(
                        onTap: _selectDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.08)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today_rounded, color: AppColors.secondary, size: 18),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${provider.departureDate.day}/${provider.departureDate.month}/${provider.departureDate.year}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ],
                              ),
                              const Text('Modifier', style: TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Filtres par Mode (BUS, TRAIN, EXPRESS, COUCHETTE)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _modes.map((mode) {
                            final isSelected = provider.selectedMode == mode;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(mode),
                                selected: isSelected,
                                selectedColor: AppColors.secondary,
                                backgroundColor: Colors.white.withOpacity(0.08),
                                labelStyle: TextStyle(
                                  color: isSelected ? Colors.white : Colors.white70,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 12,
                                ),
                                onSelected: (_) => provider.setMode(mode),
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Bouton de lancement de recherche
                      GestureDetector(
                        onTap: isSearching ? null : () => provider.searchTrips(),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.secondary, Color(0xFFEA580C)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: isSearching
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                  )
                                : const Text(
                                    'Rechercher les voyages',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ── Résultats de recherche ────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Voyages disponibles (${trips.length})',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (isSearching)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: AppColors.secondary, strokeWidth: 2),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Gestion des erreurs
                if (provider.state == TicketState.error && provider.errorMessage.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade900.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.red.shade700),
                    ),
                    child: Text(
                      provider.errorMessage,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                    ),
                  ),

                // État vide normal (Contrat B1 v1.0 §1) : "Aucun voyage disponible" sans erreur
                if (!isSearching && trips.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.directions_bus_filled_outlined, color: Colors.white.withOpacity(0.3), size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Aucun voyage disponible',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Essayez une autre date ou d\'autres gares de départ/arrivée.',
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                // Cartes de voyages trouvés
                ...trips.map((trip) {
                  final canBook = trip.availableSeats > 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: canBook ? AppColors.secondary.withOpacity(0.3) : Colors.white.withOpacity(0.06),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Opérateur & Heures
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    trip.operator.shortName,
                                    style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                                    const SizedBox(width: 2),
                                    Text(
                                      trip.operator.rating.toStringAsFixed(1),
                                      style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              CurrencyFormatter.formatXAF(trip.price.toDouble()),
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Horaires & Durée
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${trip.departure.hour.toString().padLeft(2, '0')}:${trip.departure.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                                Text(trip.originCode, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
                              ],
                            ),
                            Column(
                              children: [
                                Text(
                                  trip.formattedDuration,
                                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                                ),
                                Container(
                                  width: 80,
                                  height: 2,
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  color: AppColors.secondary.withOpacity(0.5),
                                ),
                                Text(
                                  trip.mode,
                                  style: const TextStyle(color: AppColors.secondary, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${trip.arrival.hour.toString().padLeft(2, '0')}:${trip.arrival.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                                Text(trip.destCode, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Badges Équipements + Places
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                if (trip.hasAC) _AmenityIcon(icon: Icons.ac_unit_rounded, tooltip: 'Climatisation'),
                                if (trip.hasWifi) _AmenityIcon(icon: Icons.wifi_rounded, tooltip: 'Wi-Fi'),
                                if (trip.hasUsb) _AmenityIcon(icon: Icons.usb_rounded, tooltip: 'Prise USB'),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: canBook ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                canBook ? '${trip.availableSeats} places dispo' : 'COMPLET',
                                style: TextStyle(
                                  color: canBook ? Colors.greenAccent : Colors.redAccent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Bouton Réserver (proposé UNIQUEMENT si availableSeats > 0 per contrat v1 §1)
                        if (canBook)
                          GestureDetector(
                            onTap: () {
                              provider.selectTrip(trip);
                              Navigator.pushNamed(context, PassengerFormScreen.route);
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: AppColors.secondary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Center(
                                child: Text(
                                  'Réserver ce voyage',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),

          // ── ONGLET 2 : MES BILLETS ACTIFS ─────────────────────────
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mes Billets Réservez & QR Codes',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                if (provider.myTickets.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.confirmation_number_outlined, color: Colors.white.withOpacity(0.3), size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Aucun billet actif pour le moment',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Vos billets réservés s\'afficheront ici avec leurs QR Codes.',
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
                        ),
                      ],
                    ),
                  ),

                ...provider.myTickets.map((t) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.qr_code_rounded, color: AppColors.secondary, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.paymentRef.isNotEmpty ? t.paymentRef : 'TCK-${t.id.substring(0, 6)}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${t.passengers.length} voyageur(s) • ${CurrencyFormatter.formatXAF(t.totalAmount.toDouble())}',
                                style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ActiveTicketScreen(ticket: t),
                              ),
                            );
                          },
                          child: const Text('Voir QR', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StationSelectorCard extends StatelessWidget {
  final String label;
  final String code;

  const _StationSelectorCard({required this.label, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
          const SizedBox(height: 4),
          Text(code, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _AmenityIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;

  const _AmenityIcon({required this.icon, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tooltip(
        message: tooltip,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white70, size: 14),
        ),
      ),
    );
  }
}
