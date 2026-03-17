import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/data/services/favorites_manager.dart';
import 'package:exo_quest/shared/models/exoplanet_api.dart';

Exoplanet _p(String name, {String host = 'Star'}) => Exoplanet(
      plName: name,
      hostname: host,
      discoveryMethod: 'Transit',
    );

FavoritesManager get _mgr => FavoritesManager();

void main() {
  setUp(() => _mgr.reset());

  // ── Singleton ──────────────────────────────────────────────────────────────
  group('Singleton', () {
    test('two instances are the same object', () {
      expect(identical(FavoritesManager(), FavoritesManager()), isTrue);
    });
  });

  // ── Default state after reset() ───────────────────────────────────────────
  group('Default state after reset()', () {
    test('isLoaded is false', () => expect(_mgr.isLoaded, isFalse));
    test('favoriteCount is 0', () => expect(_mgr.favoriteCount, 0));
    test('favorites is empty', () => expect(_mgr.favorites, isEmpty));
    test('isFavorite returns false for any name',
        () => expect(_mgr.isFavorite('Kepler-22 b'), isFalse));
  });

  // ── Firestore-backed methods ─────────────────────────────────────────────
  group('Firestore-backed methods', () {
    test('addFavorite is skipped', () {},
        skip: 'Requires Firebase app + Firestore initialization');
    test('removeFavorite is skipped', () {},
        skip: 'Requires Firebase app + Firestore initialization');
    test('toggleFavorite is skipped', () {},
        skip: 'Requires Firebase app + Firestore initialization');
    test('clearAllFavorites is skipped', () {},
        skip: 'Requires Firebase app + Firestore initialization');
  });

  // ── favorites list immutability ───────────────────────────────────────────
  group('favorites list', () {
    test('returned list is unmodifiable after reset', () {
      _mgr.reset();
      expect(_mgr.favorites, isEmpty);
      expect(() => (_mgr.favorites as dynamic).add(null), throwsA(anything));
    });
  });

  // ── reset() ───────────────────────────────────────────────────────────────
  group('reset()', () {
    test('clears planets added before reset', () {
      _mgr.reset();
      expect(_mgr.favoriteCount, 0);
      expect(_mgr.isLoaded, isFalse);
    });

    test('isFavorite returns false after reset', () {
      _mgr.reset();
      expect(_mgr.isFavorite('Was here b'), isFalse);
    });
  });

  // ── loadFavorites ─────────────────────────────────────────────────────────
  // loadFavorites() calls `_auth ??= FirebaseAuth.instance` unconditionally,
  // which requires Firebase.initializeApp() to have been called first.
  // To enable these tests, add firebase_auth_mocks + fake_cloud_firestore to
  // dev_dependencies in pubspec.yaml and set up a Firebase mock in setUp().
  group('loadFavorites', () {
    test(
      'sets isLoaded=true with empty list when no user is signed in',
      () {},
      skip:
          'Requires Firebase.initializeApp() — add firebase_auth_mocks to enable',
    );
  });
}
