class PhoneValidator {
  static bool validateCEMAC(String phone) {
    // Formats CEMAC (+237 CM, +241 GA, +242 CG, +236 CF, +235 TD, +240 GQ)
    final cemacRegex = RegExp(r'^\+(237|241|242|236|235|240)\d{7,9}$');
    return cemacRegex.hasMatch(phone);
  }
}
