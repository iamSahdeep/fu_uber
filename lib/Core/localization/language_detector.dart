class LanguageDetector {
  static String detectLanguageFromMsisdn(String msisdn) {
    // Détection MSISDN CEMAC
    if (msisdn.startsWith("+2376")) {
      return 'fr';
    }
    return 'fr';
  }
}
