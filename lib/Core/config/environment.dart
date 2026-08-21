class Environment {
  static const String restBaseUrl = 'https://api.saamayaocity.com/api/v1';
  static const String taxiWebSocketUrl = 'wss://api.saamayaocity.com/ws/taxi';

  static void validate() {
    final rest = Uri.parse(restBaseUrl);
    final ws = Uri.parse(taxiWebSocketUrl);
    if (rest.scheme != 'https' || ws.scheme != 'wss') {
      throw StateError('Production network endpoints must use HTTPS and WSS.');
    }
  }
}
