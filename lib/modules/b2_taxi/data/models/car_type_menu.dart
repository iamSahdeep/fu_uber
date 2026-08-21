enum RideType { Affordable, Classic, Sedan, Suv, Luxury }

class CarTypeMenu {
  final String image;
  final String info;
  final RideType rideType;

  CarTypeMenu(this.image, this.info, this.rideType);
}
