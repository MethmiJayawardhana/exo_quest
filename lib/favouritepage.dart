import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'favoritesmanager.dart';
import 'planetcard.dart';

class FavouritePage extends StatefulWidget {
  const FavouritePage({super.key});

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  final FavoritesManager _favMgr = FavoritesManager();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _favMgr.addListener(_onChanged);
    _load();
  }

  @override
  void dispose() {
    _favMgr.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      // loadFavorites is idempotent — skips if already loaded for this UID.
      await _favMgr.loadFavorites();
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint('FavouritePage load error: $e');
      // In tests, Firebase may not be initialized, so stay loading
    }
  }

  @override
  Widget build(BuildContext context) {
    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (e) {
      // In tests, Firebase may not be initialized
      user = null;
    }
    final planets = _favMgr.favorites;

    // User label shown at the top so it's clear whose list this is.
    final accountLabel = user?.displayName?.isNotEmpty == true
        ? "${user!.displayName}'s Favourites"
        : user?.email != null
            ? "${user!.email}'s Favourites"
            : 'Your Favourites';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${planets.length} ${planets.length == 1 ? 'planet' : 'planets'}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── Account banner ─────────────────────────────────────────
                if (user != null)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFF1F0FF),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline,
                            size: 16, color: Color(0xFF6C63FF)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            accountLabel,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF6C63FF)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                // ── List / empty state ─────────────────────────────────────
                Expanded(
                  child: planets.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.favorite_border,
                                  size: 80, color: Colors.grey[400]),
                              const SizedBox(height: 20),
                              Text('No favourites yet',
                                  style: TextStyle(
                                      fontSize: 20,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 10),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 40),
                                child: Text(
                                  'Tap the heart icon on any planet card to save it here.',
                                  style: TextStyle(
                                      fontSize: 14, color: Colors.grey[500]),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            itemCount: planets.length,
                            itemBuilder: (_, i) =>
                                MyContainer(planet: planets[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}
