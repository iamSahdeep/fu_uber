import 'package:flutter/material.dart';
import '../../../../core/constants/enums.dart';

class CurrentRideCreationProvider extends ChangeNotifier {
  RideType selectedRideType = RideType.Classic;
  bool riderFound = false;

  String getEstimationFromOriginDestination() {
    return "2000";
  }

  carTypeChanged(int index) {
    selectedRideType = RideType.values[index];
    notifyListeners();
  }

  searchForRides() {
    Future.delayed(const Duration(seconds: 5), () {
      riderFound = true;
      notifyListeners();
    });
  }
}
