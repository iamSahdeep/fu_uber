import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/theme/app_colors.dart';

class B6GaresScreen extends StatelessWidget {
  const B6GaresScreen({Key? key}) : super(key: key);

  final List<Map<String, String>> gares = const [
    {"name": "Gare Voyageurs de Bessengue", "city": "Douala, Cameroun", "phone": "+237 670 11 22 33", "services": "Trains Interurbains, Bus Express, Cafétéria, Wi-Fi"},
    {"name": "Gare Routière de Mvan", "city": "Yaoundé, Cameroun", "phone": "+237 690 44 55 66", "services": "Bus Express, Agence Cargo, Billetterie Rapide"},
    {"name": "Gare Maritime & Routière d'Owendo", "city": "Libreville, Gabon", "phone": "+241 077 88 99 00", "services": "Transports Fluviaux, Liaisons Intérieures"},
    {"name": "Gare Centrale de Brazzaville", "city": "Brazzaville, Congo", "phone": "+242 066 33 22 11", "services": "Trains CFCO, Agence Fret, Bureau Support"},
    {"name": "Gare Routière du Kilomètre 5", "city": "Bangui, RCA", "phone": "+236 755 44 33 22", "services": "Taxis collectifs, Navette Aéroport"},
    {"name": "Gare Principale de N'Djamena", "city": "N'Djamena, Tchad", "phone": "+235 660 77 88 99", "services": "Bus Transsahariens, Cargo National"},
    {"name": "Gare de Malabo Terminal", "city": "Malabo, Guinée Équatoriale", "phone": "+240 222 55 44 33", "services": "Navettes Portuaires, Taxis VIP"},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Nos Gares & Stations CEMAC"),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: gares.length,
        itemBuilder: (context, index) {
          final gare = gares[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: SaamayaCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.directions_bus_rounded, color: AppColors.secondary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gare["name"]!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              gare["city"]!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.phone_rounded, size: 16, color: AppColors.textGrey),
                      const SizedBox(width: 8),
                      Text(
                        gare["phone"]!,
                        style: const TextStyle(fontSize: 13, color: AppColors.textGrey, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.room_service_rounded, size: 16, color: AppColors.textGrey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Services: ${gare["services"]!}",
                          style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
