class CemacCountry {
  final String name;
  final String code;
  final String prefix;
  final String flag;

  const CemacCountry({
    required this.name,
    required this.code,
    required this.prefix,
    required this.flag,
  });
}

class CemacCountries {
  static const List<CemacCountry> list = [
    CemacCountry(name: "Cameroun", code: "CM", prefix: "+237", flag: "🇨🇲"),
    CemacCountry(name: "Gabon", code: "GA", prefix: "+241", flag: "🇬🇦"),
    CemacCountry(name: "Congo", code: "CG", prefix: "+242", flag: "🇨🇬"),
    CemacCountry(name: "RCA", code: "CF", prefix: "+236", flag: "🇨🇫"),
    CemacCountry(name: "Tchad", code: "TD", prefix: "+235", flag: "🇹🇩"),
    CemacCountry(name: "Guinée Équatoriale", code: "GQ", prefix: "+240", flag: "🇬🇶"),
  ];
}
