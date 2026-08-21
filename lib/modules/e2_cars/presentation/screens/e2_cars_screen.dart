import 'package:flutter/material.dart';
import '../../../../core/widgets/saamaya_app_bar.dart';
import '../../../../core/widgets/saamaya_card.dart';
import '../../../../core/widgets/saamaya_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class E2CarsScreen extends StatefulWidget {
  const E2CarsScreen({Key? key}) : super(key: key);

  @override
  State<E2CarsScreen> createState() => _E2CarsScreenState();
}

class _E2CarsScreenState extends State<E2CarsScreen> {
  final List<Map<String, dynamic>> _vehicles = [
    {
      "name": "Toyota Prado VX",
      "type": "SUV Luxe",
      "price": 65000.0,
      "seats": 7,
      "fuel": "Diesel",
      "available": true
    },
    {
      "name": "Hyundai Accent",
      "type": "Berline",
      "price": 30000.0,
      "seats": 5,
      "fuel": "Essence",
      "available": true
    },
    {
      "name": "Suzuki Super Carry",
      "type": "Utilitaire",
      "price": 25000.0,
      "seats": 2,
      "fuel": "Essence",
      "available": false
    },
  ];

  int? _selectedVehicleIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SaamayaAppBar(title: "Location de Véhicules Ocity"),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _vehicles.length,
              itemBuilder: (context, index) {
                final car = _vehicles[index];
                final isSelected = _selectedVehicleIndex == index;
                return GestureDetector(
                  onTap: () {
                    if (car["available"]) {
                      setState(() {
                        _selectedVehicleIndex = index;
                      });
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected ? AppColors.secondary : Colors.transparent,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SaamayaCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                car["name"],
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: car["available"]
                                      ? AppColors.success.withOpacity(0.15)
                                      : AppColors.error.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  car["available"] ? "Disponible" : "Occupé",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: car["available"] ? AppColors.success : AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            car["type"],
                            style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.airline_seat_recline_normal, size: 18, color: AppColors.textGrey),
                                  const SizedBox(width: 4),
                                  Text("${car["seats"]} Places", style: const TextStyle(color: AppColors.textGrey)),
                                  const SizedBox(width: 16),
                                  const Icon(Icons.local_gas_station, size: 18, color: AppColors.textGrey),
                                  const SizedBox(width: 4),
                                  Text(car["fuel"], style: const TextStyle(color: AppColors.textGrey)),
                                ],
                              ),
                              Text(
                                "${CurrencyFormatter.formatXAF(car["price"])} / Jour",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_selectedVehicleIndex != null) ...[
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SaamayaButton(
                text: "Réserver ${ _vehicles[_selectedVehicleIndex!]["name"] }",
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        "Réservation enregistrée pour ${_vehicles[_selectedVehicleIndex!]["name"]} ! L'agence prendra contact avec vous.",
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
              ),
            ),
          ]
        ],
      ),
    );
  }
}
