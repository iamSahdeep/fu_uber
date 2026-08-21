class CacheManager {
  final Map<String, dynamic> _cache = {};

  void write(String key, dynamic value) {
    _cache[key] = value;
  }

  dynamic read(String key) {
    return _cache[key];
  }
}
