import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/roblox_user.dart';

/// Service untuk berinteraksi dengan API Resmi Roblox secara publik tanpa autentikasi.
class RobloxService {
  /// Mencari user berdasarkan username (keyword)
  Future<List<Map<String, dynamic>>> searchUsers(String keyword) async {
    try {
      final url = Uri.parse('https://users.roblox.com/v1/users/search?keyword=$keyword&limit=12');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> users = data['data'] ?? [];
        return List<Map<String, dynamic>>.from(users);
      }
      return [];
    } catch (e) {
      print('Error searchUsers: $e');
      return [];
    }
  }

  /// Mengambil data detail lengkap RobloxUser berdasarkan ID
  Future<RobloxUser?> getUserDetails(int userId, Map<String, dynamic> searchData) async {
    try {
      // 1. Ambil detail profil (description, join date)
      final profileUrl = Uri.parse('https://users.roblox.com/v1/users/$userId');
      final profileResponse = await http.get(profileUrl);
      if (profileResponse.statusCode != 200) return null;
      final profileJson = json.decode(profileResponse.body);

      // 2. Ambil gambar full body avatar
      final avatarThumbUrl = Uri.parse(
          'https://thumbnails.roblox.com/v1/users/avatar?userIds=$userId&size=352x352&format=Png&isCircular=false');
      final avatarResponse = await http.get(avatarThumbUrl);
      String fullAvatar = '';
      if (avatarResponse.statusCode == 200) {
        final avatarJson = json.decode(avatarResponse.body);
        if (avatarJson['data'] != null && avatarJson['data'].isNotEmpty) {
          fullAvatar = avatarJson['data'][0]['imageUrl'] ?? '';
        }
      }

      // 3. Ambil gambar headshot avatar
      final headshotThumbUrl = Uri.parse(
          'https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=$userId&size=150x150&format=Png&isCircular=false');
      final headshotResponse = await http.get(headshotThumbUrl);
      String headshotAvatar = '';
      if (headshotResponse.statusCode == 200) {
        final headshotJson = json.decode(headshotResponse.body);
        if (headshotJson['data'] != null && headshotJson['data'].isNotEmpty) {
          headshotAvatar = headshotJson['data'][0]['imageUrl'] ?? '';
        }
      }

      return RobloxUser.fromJson(
        userJson: profileJson,
        searchJson: searchData,
        avatarUrl: fullAvatar,
        headshotUrl: headshotAvatar,
      );
    } catch (e) {
      print('Error getUserDetails: $e');
      return null;
    }
  }

  /// Mengambil list asset (item catalog) yang sedang dipakai user
  Future<List<RobloxAsset>> getCurrentlyWearing(int userId) async {
    try {
      // 1. Dapatkan daftar ID asset
      final wearingUrl = Uri.parse('https://avatar.roblox.com/v1/users/$userId/currently-wearing');
      final wearingResponse = await http.get(wearingUrl);
      if (wearingResponse.statusCode != 200) return [];
      
      final Map<String, dynamic> wearingJson = json.decode(wearingResponse.body);
      final List<dynamic> assetIds = wearingJson['assetIds'] ?? [];
      if (assetIds.isEmpty) return [];

      // Ambil detail item catalog (maksimal 20 item untuk performa)
      final List<int> idsToFetch = assetIds.cast<int>().take(20).toList();
      
      // 2. Fetch detail asset dari Catalog API
      final detailsUrl = Uri.parse('https://catalog.roblox.com/v1/catalog/items/details');
      final detailsResponse = await http.post(
        detailsUrl,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "items": idsToFetch.map((id) => {"itemType": "Asset", "id": id}).toList()
        }),
      );

      List<Map<String, dynamic>> itemsDetails = [];
      if (detailsResponse.statusCode == 200) {
        final Map<String, dynamic> detailsJson = json.decode(detailsResponse.body);
        itemsDetails = List<Map<String, dynamic>>.from(detailsJson['data'] ?? []);
      }

      // 3. Fetch thumbnail untuk setiap asset
      final assetIdsString = idsToFetch.join(',');
      final thumbUrl = Uri.parse(
          'https://thumbnails.roblox.com/v1/assets?assetIds=$assetIdsString&size=150x150&format=Png');
      final thumbResponse = await http.get(thumbUrl);
      
      Map<int, String> thumbnailsMap = {};
      if (thumbResponse.statusCode == 200) {
        final Map<String, dynamic> thumbJson = json.decode(thumbResponse.body);
        final List<dynamic> thumbsData = thumbJson['data'] ?? [];
        for (var thumb in thumbsData) {
          final targetId = thumb['targetId'] as int?;
          final imageUrl = thumb['imageUrl'] as String?;
          if (targetId != null && imageUrl != null) {
            thumbnailsMap[targetId] = imageUrl;
          }
        }
      }

      // 4. Gabungkan informasi menjadi List<RobloxAsset>
      List<RobloxAsset> assets = [];
      for (var detail in itemsDetails) {
        final id = detail['id'] as int;
        final name = detail['name'] ?? 'Unknown Item';
        final creator = detail['creatorName'] ?? 'Roblox';
        final price = detail['price'] as int?;
        final imageUrl = thumbnailsMap[id] ?? 'https://www.roblox.com/images/Icons/not-found.png';

        assets.add(RobloxAsset(
          id: id,
          name: name,
          creatorName: creator,
          price: price,
          imageUrl: imageUrl,
        ));
      }

      return assets;
    } catch (e) {
      print('Error getCurrentlyWearing: $e');
      return [];
    }
  }
}
