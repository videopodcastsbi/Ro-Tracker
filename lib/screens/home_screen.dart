import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/roblox_service.dart';
import '../services/watchlist_service.dart';
import 'login_screen.dart';
import 'user_details_screen.dart';

/// Halaman Dashboard Utama Ro-Tracker.
/// Menyediakan fitur pencarian user Roblox secara global dan mengelola daftar pantauan (watchlist).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final RobloxService _robloxService = RobloxService();
  final WatchlistService _watchlistService = WatchlistService();

  final TextEditingController _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _watchlist = [];
  
  bool _isSearching = false;
  bool _isLoadingWatchlist = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadWatchlist();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Memuat daftar pantauan user secara lokal
  Future<void> _loadWatchlist() async {
    setState(() => _isLoadingWatchlist = true);
    final list = await _watchlistService.getWatchlist();
    if (mounted) {
      setState(() {
        _watchlist = list;
        _isLoadingWatchlist = false;
      });
    }
  }

  /// Melakukan pencarian user Roblox via API
  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _searchQuery = '';
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchQuery = query;
    });

    final results = await _robloxService.searchUsers(query.trim());

    if (mounted) {
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String userEmail = _authService.currentUser?.email ?? 'User';

    return Scaffold(
      backgroundColor: const Color(0xFF0F101A), // Dark space gaming theme
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadWatchlist,
          color: Colors.purpleAccent,
          backgroundColor: const Color(0xFF1B1C2A),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Firebase User Profile & Logout)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ro-Tracker 🚀',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Halo, $userEmail',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: Colors.redAccent,
                        size: 26,
                      ),
                      tooltip: 'Keluar Akun',
                      onPressed: () async {
                        final shouldLogout = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: const Color(0xFF1B1C2A),
                            title: const Text(
                              'Konfirmasi Logout',
                              style: TextStyle(color: Colors.white),
                            ),
                            content: const Text(
                              'Apakah Anda yakin ingin keluar dari aplikasi?',
                              style: TextStyle(color: Colors.white70),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(false),
                                child: const Text('Batal', style: TextStyle(color: Colors.cyanAccent)),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(true),
                                child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
                              ),
                            ],
                          ),
                        );

                        if (shouldLogout == true) {
                          await _authService.signOut();
                          if (mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 25),

                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B1C2A),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.05),
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Cari Username Roblox...',
                      hintStyle: const TextStyle(color: Colors.white30),
                      prefixIcon: const Icon(Icons.search, color: Colors.purpleAccent),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.white54),
                              onPressed: () {
                                _searchController.clear();
                                _performSearch('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onChanged: (val) {
                      // Trigger pencarian
                      _performSearch(val);
                    },
                  ),
                ),
                const SizedBox(height: 25),

                // Search Results Section ATAU Watchlist Section
                _searchQuery.isNotEmpty
                    ? _buildSearchResults()
                    : _buildWatchlistSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tampilan hasil pencarian user Roblox
  Widget _buildSearchResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'HASIL PENCARIAN',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.purpleAccent,
                letterSpacing: 1,
              ),
            ),
            if (_isSearching)
              const SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.purpleAccent),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _searchResults.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    _isSearching ? 'Mencari...' : 'User tidak ditemukan.',
                    style: const TextStyle(color: Colors.white38),
                  ),
                ),
              )
            : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final user = _searchResults[index];
                  final int userId = user['id'] ?? 0;
                  final String username = user['name'] ?? '';
                  final String displayName = user['displayName'] ?? '';
                  final bool hasVerified = user['hasVerifiedBadge'] ?? false;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B1C2A),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F101A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        // Menampilkan headshot Roblox avatar via API thumbnail langsung
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            'https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=$userId&size=150x150&format=Png&isCircular=false',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(Icons.person, color: Colors.white24);
                            },
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (hasVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified, color: Colors.blueAccent, size: 16),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        '@$username',
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, color: Colors.purpleAccent, size: 16),
                      onTap: () async {
                        // Membuka Detail Profil Roblox
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UserDetailsScreen(
                              userId: userId,
                              searchData: user,
                            ),
                          ),
                        );
                        // Refresh watchlist ketika kembali karena bisa saja user difavoritkan/dihapus
                        _loadWatchlist();
                      },
                    ),
                  );
                },
              ),
      ],
    );
  }

  /// Tampilan section Watchlist (User-user yang dipantau)
  Widget _buildWatchlistSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Watchlist
        const Text(
          'DAFTAR PANTAUAN (WATCHLIST)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.cyanAccent,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 15),

        _isLoadingWatchlist
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                  ),
                ),
              )
            : _watchlist.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B1C2A),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.02),
                      ),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.bookmark_border,
                          size: 40,
                          color: Colors.white30,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada user yang dipantau.\nCari dan tambahkan developer/YouTuber favoritmu!',
                          style: TextStyle(color: Colors.white30, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _watchlist.length,
                    itemBuilder: (context, index) {
                      final user = _watchlist[index];
                      final int id = user['id'] ?? 0;
                      final String username = user['username'] ?? '';
                      final String displayName = user['displayName'] ?? '';
                      final String headshotUrl = user['headshotUrl'] ?? '';

                      return GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserDetailsScreen(
                                userId: id,
                                searchData: {
                                  'id': id,
                                  'name': username,
                                  'displayName': displayName,
                                  'hasVerifiedBadge': false, // Fallback default
                                },
                              ),
                            ),
                          );
                          _loadWatchlist();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B1C2A),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.04),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Headshot Image
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          Colors.cyanAccent.withOpacity(0.15),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(35),
                                    child: headshotUrl.isNotEmpty
                                        ? Image.network(
                                            headshotUrl,
                                            width: 65,
                                            height: 65,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return const Icon(Icons.person, size: 40, color: Colors.white24);
                                            },
                                          )
                                        : const Icon(Icons.person, size: 40, color: Colors.white24),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Display Name
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              // Username
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  '@$username',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ],
    );
  }
}
