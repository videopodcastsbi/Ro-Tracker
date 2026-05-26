import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/roblox_user.dart';
import '../services/roblox_service.dart';
import '../services/watchlist_service.dart';

/// Halaman Detail Roblox User - Menampilkan avatar 3D render, info profil,
/// status pantauan, dan list item katalog yang sedang dikenakan.
class UserDetailsScreen extends StatefulWidget {
  final int userId;
  final Map<String, dynamic> searchData;

  const UserDetailsScreen({
    super.key,
    required this.userId,
    required this.searchData,
  });

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final RobloxService _robloxService = RobloxService();
  final WatchlistService _watchlistService = WatchlistService();

  RobloxUser? _user;
  List<RobloxAsset> _wearingAssets = [];
  bool _isLoading = true;
  bool _isTracked = false;
  bool _isTrackingActionLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    // Cek status watchlist
    final isTracked = await _watchlistService.isTracked(widget.userId);
    
    // Ambil detail user & item yang dikenakan secara paralel
    final user = await _robloxService.getUserDetails(widget.userId, widget.searchData);
    List<RobloxAsset> assets = [];
    if (user != null) {
      assets = await _robloxService.getCurrentlyWearing(widget.userId);
    }

    if (mounted) {
      setState(() {
        _user = user;
        _wearingAssets = assets;
        _isTracked = isTracked;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleTrack() async {
    if (_user == null || _isTrackingActionLoading) return;

    setState(() => _isTrackingActionLoading = true);

    if (_isTracked) {
      await _watchlistService.removeFromWatchlist(_user!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_user!.displayName} dihapus dari daftar pantauan'),
            backgroundColor: Colors.orange.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      await _watchlistService.addToWatchlist(
        id: _user!.id,
        username: _user!.username,
        displayName: _user!.displayName,
        headshotUrl: _user!.headshotUrl,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_user!.displayName} ditambahkan ke daftar pantauan!'),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    final isTracked = await _watchlistService.isTracked(_user!.id);
    if (mounted) {
      setState(() {
        _isTracked = isTracked;
        _isTrackingActionLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Dark mode gaming theme
    final themeColor = _isTracked ? Colors.cyanAccent : Colors.purpleAccent;

    return Scaffold(
      backgroundColor: const Color(0xFF0F101A), // Sangat gelap keunguan
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _user?.displayName ?? 'Memuat Profil...',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_user != null)
            IconButton(
              icon: _isTrackingActionLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      _isTracked ? Icons.bookmark : Icons.bookmark_border,
                      color: themeColor,
                      size: 28,
                    ),
              onPressed: _toggleTrack,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.purpleAccent),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Menghubungkan ke server Roblox...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            )
          : _user == null
              ? const Center(
                  child: Text(
                    'Gagal memuat profil user Roblox.',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 10),
                      // Tampilan Avatar Render
                      Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Efek sinar di belakang avatar
                            Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    themeColor.withOpacity(0.25),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            // Gambar Avatar Render Full Body
                            _user!.avatarUrl.isNotEmpty
                                ? Image.network(
                                    _user!.avatarUrl,
                                    height: 280,
                                    fit: BoxFit.contain,
                                    loadingBuilder: (context, child, progress) {
                                      if (progress == null) return child;
                                      return const SizedBox(
                                        height: 280,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                                Colors.purpleAccent),
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Icon(
                                        Icons.person,
                                        size: 150,
                                        color: Colors.white24,
                                      );
                                    },
                                  )
                                : const Icon(
                                    Icons.person,
                                    size: 150,
                                    color: Colors.white24,
                                  ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Identitas & Username
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _user!.displayName,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (_user!.hasVerifiedBadge) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified,
                                    color: Colors.blueAccent,
                                    size: 22,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '@${_user!.username}',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.white60,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Tombol Pantau (Watchlist)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _isTrackingActionLoading ? null : _toggleTrack,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isTracked
                                  ? Colors.cyanAccent.withOpacity(0.1)
                                  : Colors.purpleAccent,
                              foregroundColor: _isTracked ? Colors.cyanAccent : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                                side: BorderSide(
                                  color: _isTracked ? Colors.cyanAccent : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              elevation: _isTracked ? 0 : 5,
                              shadowColor: Colors.purpleAccent.withOpacity(0.4),
                            ),
                            icon: Icon(
                              _isTracked ? Icons.check_circle : Icons.add_circle_outline,
                            ),
                            label: Text(
                              _isTracked ? 'SEDANG DIPANTAU' : 'PANTAU USER INI',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Profil Card (ID, Join Date, Status)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B1C2A),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.05),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'INFORMASI PROFIL',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.purpleAccent,
                                letterSpacing: 1,
                              ),
                            ),
                            const Divider(color: Colors.white12, height: 20),
                            _buildInfoRow('User ID', _user!.id.toString()),
                            _buildInfoRow(
                              'Tanggal Join',
                              DateFormat('dd MMMM yyyy').format(_user!.createdDate),
                            ),
                            _buildInfoRow(
                              'Status Akun',
                              _user!.isBanned ? '🔴 Banned' : '🟢 Aktif / Normal',
                            ),
                            if (_user!.description.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              const Text(
                                'Tentang / Blurb',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _user!.description,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white60,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),

                      // Section Item yang Dikenakan
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'SEDANG DIKENAKAN (CURRENTLY WEARING)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.cyanAccent,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 15),
                            _wearingAssets.isEmpty
                                ? Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(25),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1B1C2A),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Tidak ada asset yang terdeteksi sedang digunakan.',
                                        style: TextStyle(color: Colors.white54),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                : GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                      childAspectRatio: 0.78,
                                    ),
                                    itemCount: _wearingAssets.length,
                                    itemBuilder: (context, index) {
                                      final asset = _wearingAssets[index];
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1B1C2A),
                                          borderRadius: BorderRadius.circular(15),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(0.03),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Asset Image
                                            Expanded(
                                              child: Container(
                                                width: double.infinity,
                                                padding: const EdgeInsets.all(8),
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF141520),
                                                  borderRadius: BorderRadius.vertical(
                                                    top: Radius.circular(15),
                                                  ),
                                                ),
                                                child: Image.network(
                                                  asset.imageUrl,
                                                  fit: BoxFit.contain,
                                                  errorBuilder:
                                                      (context, error, stackTrace) {
                                                    return const Icon(
                                                      Icons.image_not_supported,
                                                      color: Colors.white24,
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                            // Asset Info
                                            Padding(
                                              padding: const EdgeInsets.all(10),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    asset.name,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Oleh: ${asset.creatorName}',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: Colors.white54,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  // Robux Price
                                                  Row(
                                                    children: [
                                                      // Robux icon placeholder
                                                      const Icon(
                                                        Icons.monetization_on,
                                                        color: Colors.greenAccent,
                                                        size: 13,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        asset.price != null
                                                            ? '${asset.price} Robux'
                                                            : 'Offsale / Free',
                                                        style: TextStyle(
                                                          color: asset.price != null
                                                              ? Colors.greenAccent
                                                              : Colors.white38,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
