class SecureStorage {
  final Map<String, String> _data = {};

  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  Future<String?> read(String key) async {
    return _data[key];
  }

  Future<void> delete(String key) async {
    _data.remove(key);
  }
}
