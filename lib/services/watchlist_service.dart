import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk mengelola Daftar Pantauan (Watchlist) Roblox User secara lokal.
class WatchlistService {
  static const String _storageKey = 'ro_tracker_watchlist';

  /// Mendapatkan daftar semua user yang dilacak.
  /// Mengembalikan list map berisi data minimal user (id, username, displayName, headshotUrl).
  Future<List<Map<String, dynamic>>> getWatchlist() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_storageKey);
    if (data == null) return [];

    try {
      final List<dynamic> decoded = json.decode(data);
      return List<Map<String, dynamic>>.from(decoded);
    } catch (e) {
      print('Error decoding watchlist: $e');
      return [];
    }
  }

  /// Menambahkan user baru ke daftar pantauan.
  Future<bool> addToWatchlist({
    required int id,
    required String username,
    required String displayName,
    required String headshotUrl,
  }) async {
    final watchlist = await getWatchlist();
    
    // Cek apakah sudah ada
    if (watchlist.any((user) => user['id'] == id)) {
      return false; // Sudah ada
    }

    watchlist.add({
      'id': id,
      'username': username,
      'displayName': displayName,
      'headshotUrl': headshotUrl,
      'trackedAt': DateTime.now().toIso8601String(),
    });

    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_storageKey, json.encode(watchlist));
  }

  /// Menghapus user dari daftar pantauan.
  Future<bool> removeFromWatchlist(int id) async {
    final watchlist = await getWatchlist();
    watchlist.removeWhere((user) => user['id'] == id);

    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_storageKey, json.encode(watchlist));
  }

  /// Mengecek apakah user tertentu sedang dilacak.
  Future<bool> isTracked(int id) async {
    final watchlist = await getWatchlist();
    return watchlist.any((user) => user['id'] == id);
  }
}
