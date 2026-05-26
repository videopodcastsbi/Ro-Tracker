/// Model untuk menyimpan informasi profil Roblox User.
class RobloxUser {
  final int id;
  final String username;
  final String displayName;
  final String description;
  final DateTime createdDate;
  final bool isBanned;
  final bool hasVerifiedBadge;
  final String avatarUrl;
  final String headshotUrl;

  RobloxUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.description,
    required this.createdDate,
    required this.isBanned,
    required this.hasVerifiedBadge,
    required this.avatarUrl,
    required this.headshotUrl,
  });

  factory RobloxUser.fromJson({
    required Map<String, dynamic> userJson,
    required Map<String, dynamic> searchJson,
    required String avatarUrl,
    required String headshotUrl,
  }) {
    return RobloxUser(
      id: userJson['id'] ?? 0,
      username: userJson['name'] ?? '',
      displayName: userJson['displayName'] ?? '',
      description: userJson['description'] ?? '',
      createdDate: DateTime.parse(userJson['created'] ?? DateTime.now().toIso8601String()),
      isBanned: userJson['isBanned'] ?? false,
      hasVerifiedBadge: searchJson['hasVerifiedBadge'] ?? false,
      avatarUrl: avatarUrl,
      headshotUrl: headshotUrl,
    );
  }
}

/// Model untuk detail item katalog Roblox yang sedang dipakai.
class RobloxAsset {
  final int id;
  final String name;
  final String creatorName;
  final int? price;
  final String imageUrl;

  RobloxAsset({
    required this.id,
    required this.name,
    required this.creatorName,
    this.price,
    required this.imageUrl,
  });
}
