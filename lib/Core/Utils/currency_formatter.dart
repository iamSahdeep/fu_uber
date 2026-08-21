class CurrencyFormatter {
  static String formatXAF(double amount) {
    // Monnaie : XAF avec espace insécable (\u00A0) comme séparateur de milliers
    String value = amount.toStringAsFixed(0);
    RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    String result = value.replaceAllMapped(reg, (Match match) => '${match[1]}\u00A0');
    return '$result\u00A0XAF';
  }
}
