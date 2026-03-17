import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../shared/models/exoplanet_api.dart';

// ─────────────────────── FAVORITES MANAGER ────────────────────────────────────
//
// Favourites are now stored in Firestore under the signed-in user's UID:
//
//   users/{uid}/favourites/{pl_name}   (each planet is its own document)
//
// This means:
//   • Every Google account / email has its own independent list.
//   • The list survives uninstalls and works across devices.
//   • No SharedPreferences — no shared device storage.
//
// The manager is a singleton ChangeNotifier so every widget that listens
// (planet cards, detail page, favourites page) rebuilds automatically.

class FavoritesManager extends ChangeNotifier {
  // ── Singleton ────────────────────────────────────────────────────────────
  static final FavoritesManager _instance = FavoritesManager._internal();
  factory FavoritesManager() => _instance;
  FavoritesManager._internal();

  // ── Firebase refs ─────────────────────────────────────────────────────────
  FirebaseFirestore? _db;
  FirebaseAuth? _auth;

  // Returns the sub-collection for the currently signed-in user, or null.
  CollectionReference<Map<String, dynamic>>? get _favCol {
    _db ??= FirebaseFirestore.instance;
    _auth ??= FirebaseAuth.instance;
    final uid = _auth!.currentUser?.uid;
    if (uid == null) return null;
    return _db!.collection('users').doc(uid).collection('favourites');
  }

  // ── In-memory cache ───────────────────────────────────────────────────────
  final Map<String, Exoplanet> _cache = {}; // key = pl_name
  bool _loaded = false;
  String? _loadedForUid;

  List<Exoplanet> get favorites => List.unmodifiable(_cache.values.toList());
  bool get isLoaded => _loaded;
  int get favoriteCount => _cache.length;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Load (or reload) the favourites for the current user from Firestore.
  /// Safe to call multiple times — skips if already loaded for this UID.
  Future<void> loadFavorites() async {
    _auth ??= FirebaseAuth.instance;
    final uid = _auth!.currentUser?.uid;

    // Already loaded for this exact user — nothing to do.
    if (_loaded && _loadedForUid == uid) return;

    // Clear cache whenever the effective user changes.
    _cache.clear();
    _loaded = false;
    _loadedForUid = uid;

    if (uid == null) {
      // Not signed in — empty list is correct.
      _loaded = true;
      notifyListeners();
      return;
    }

    try {
      final snapshot = await _favCol!.get();
      for (final doc in snapshot.docs) {
        try {
          final planet = Exoplanet.fromJson(doc.data());
          _cache[planet.plName] = planet;
        } catch (_) {
          // Skip malformed docs silently.
        }
      }
    } catch (e) {
      debugPrint('FavoritesManager.loadFavorites: $e');
    }

    _loaded = true;
    notifyListeners();
  }

  /// Clear in-memory cache — call this when the user logs out.
  void reset() {
    _cache.clear();
    _loaded = false;
    _loadedForUid = null;
    notifyListeners();
  }

  // ── Read ──────────────────────────────────────────────────────────────────

  bool isFavorite(String planetName) => _cache.containsKey(planetName);

  // ── Write ─────────────────────────────────────────────────────────────────

  Future<void> addFavorite(Exoplanet planet) async {
    if (_cache.containsKey(planet.plName)) return; // already saved

    // Optimistic UI update.
    _cache[planet.plName] = planet;
    notifyListeners();

    // Persist to Firestore.
    try {
      // Use pl_name as the document ID (encoded to be Firestore-safe).
      final docId = Uri.encodeComponent(planet.plName);
      await _favCol?.doc(docId).set(planet.toJson());
    } catch (e) {
      // Rollback on failure.
      _cache.remove(planet.plName);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> removeFavorite(String planetName) async {
    if (!_cache.containsKey(planetName)) return;

    final removed = _cache.remove(planetName);
    notifyListeners();

    try {
      final docId = Uri.encodeComponent(planetName);
      await _favCol?.doc(docId).delete();
    } catch (e) {
      // Rollback on failure.
      if (removed != null) _cache[planetName] = removed;
      notifyListeners();
      rethrow;
    }
  }

  /// Returns true if the planet is now a favourite, false if it was removed.
  Future<bool> toggleFavorite(Exoplanet planet) async {
    if (isFavorite(planet.plName)) {
      await removeFavorite(planet.plName);
      return false;
    } else {
      await addFavorite(planet);
      return true;
    }
  }

  Future<void> clearAllFavorites() async {
    final names = List<String>.from(_cache.keys);
    _cache.clear();
    notifyListeners();

    for (final name in names) {
      try {
        await _favCol?.doc(Uri.encodeComponent(name)).delete();
      } catch (_) {}
    }
  }
}
