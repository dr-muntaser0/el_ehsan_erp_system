// lib/utils/data_cache_manager.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parse_server_sdk/parse_server_sdk.dart';

class DataCacheManager {
  static final DataCacheManager _instance = DataCacheManager._internal();
  factory DataCacheManager() => _instance;
  DataCacheManager._internal();

  static const int cacheValidityMinutes = 30;

  Future<void> cacheQueryResult(String queryKey, List<dynamic> results) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheData = {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'data': results.map((e) => (e as ParseObject).toJson()).toList(),
      };
      await prefs.setString('cache_$queryKey', json.encode(cacheData));
    } catch (e) {
      debugPrint('Cache error: $e');
    }
  }

  Future<List<ParseObject>?> getCachedQueryResult(String queryKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedString = prefs.getString('cache_$queryKey');
      
      if (cachedString != null) {
        final cacheData = json.decode(cachedString);
        final timestamp = cacheData['timestamp'] as int;
        final now = DateTime.now().millisecondsSinceEpoch;
        final cacheAge = (now - timestamp) / (1000 * 60);

        if (cacheAge < cacheValidityMinutes) {
          final data = cacheData['data'] as List;
          return data.map((item) => ParseObject('Subscribers')..fromJson(item)).toList();
        } else {
          await prefs.remove('cache_$queryKey');
        }
      }
    } catch (e) {
      debugPrint('Get cache error: $e');
    }
    return null;
  }

  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('cache_')) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      debugPrint('Clear cache error: $e');
    }
  }
}