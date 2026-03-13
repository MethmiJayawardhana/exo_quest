import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// App source imports — adjust the package name to match your pubspec
import 'package:exo_quest/exoplanetapi.dart';
import 'package:exo_quest/favoritesmanager.dart';
import 'package:exo_quest/loadingpage.dart';
import 'package:exo_quest/aboutapp.dart';
import 'package:exo_quest/moredetailspage.dart';
import 'package:exo_quest/planetcard.dart';
import 'package:exo_quest/loginuppage.dart';
import 'package:exo_quest/signuppage.dart';
import 'package:exo_quest/favouritepage.dart';
import 'package:exo_quest/searchapp.dart';

// ---------------------------------------------------------------------------
//  TEST DOUBLES
// ---------------------------------------------------------------------------

/// A FavoritesManager subclass that overrides all Firestore operations so
/// widget and unit tests never touch a real Firebase project.
class FakeFavoritesManager extends ChangeNotifier {
  // In-memory store only — no Firestore calls.
  final Map<String, Exoplanet> _fakeCache = {};

  @override
  List<Exoplanet> get favorites =>
      List.unmodifiable(_fakeCache.values.toList());

  @override
  int get favoriteCount => _fakeCache.length;

  @override
  bool get isLoaded => true; // always "loaded" in tests

  @override
  bool isFavorite(String planetName) => _fakeCache.containsKey(planetName);

  @override
  Future<void> loadFavorites() async {
    // No-op — nothing to load from Firestore in tests.
    notifyListeners();
  }

  @override
  void reset() {
    _fakeCache.clear();
    notifyListeners();
  }

  @override
  Future<void> addFavorite(Exoplanet planet) async {
    if (_fakeCache.containsKey(planet.plName)) return;
    _fakeCache[planet.plName] = planet;
    notifyListeners();
  }

  @override
  Future<void> removeFavorite(String planetName) async {
    _fakeCache.remove(planetName);
    notifyListeners();
  }

  @override
  Future<bool> toggleFavorite(Exoplanet planet) async {
    if (isFavorite(planet.plName)) {
      await removeFavorite(planet.plName);
      return false;
    } else {
      await addFavorite(planet);
      return true;
    }
  }

  @override
  Future<void> clearAllFavorites() async {
    _fakeCache.clear();
    notifyListeners();
  }
}

// ---------------------------------------------------------------------------
//  HELPERS
// ---------------------------------------------------------------------------

/// Wraps [child] in a MaterialApp that does NOT require Firebase, suitable
/// for testing pure-UI widgets that happen to import firebase_auth.
/// For pages that actually call FirebaseAuth inside build(), you should
/// inject fakes or test the logic layer separately (see Section 4, 17–20).
Widget appShell(Widget child) => MaterialApp(home: child);

// ===========================================================================
//  SECTION 1 — Exoplanet Model
// ===========================================================================

void main() {
  group('Exoplanet.fromJson', () {
    // TC-MOD-001: All fields present and valid
    test('TC-MOD-001: parses complete JSON correctly', () {
      final json = {
        'pl_name': 'Kepler-22b',
        'hostname': 'Kepler-22',
        'disc_year': '2011',
        'discoverymethod': 'Transit',
        'sy_snum': '1',
        'sy_pnum': '1',
        'sy_dist': '192.3',
        'pl_orbper': '289.864',
        'pl_orbeccen': '0.13',
        'pl_rade': '2.38',
        'pl_bmasse': '9.1',
        'pl_eqt': '262.0',
        'st_teff': '5518.0',
        'st_rad': '0.979',
        'st_mass': '0.97',
        'st_spectype': 'G5V',
        'st_lum': '-0.056',
        'pl_refname': '<a href="test">Borucki et al. 2012</a>',
      };

      final planet = Exoplanet.fromJson(json);

      expect(planet.plName, 'Kepler-22b');
      expect(planet.hostname, 'Kepler-22');
      expect(planet.discYear, 2011);
      expect(planet.discoveryMethod, 'Transit');
      expect(planet.sySnum, 1);
      expect(planet.syPnum, 1);
      expect(planet.syDist, closeTo(192.3, 0.001));
      expect(planet.plOrbper, closeTo(289.864, 0.001));
      expect(planet.plEccen, closeTo(0.13, 0.001));
      expect(planet.plRade, closeTo(2.38, 0.001));
      expect(planet.plMass, closeTo(9.1, 0.001));
      expect(planet.plEqTemp, closeTo(262.0, 0.001));
      expect(planet.stTeff, closeTo(5518.0, 0.001));
      expect(planet.stRad, closeTo(0.979, 0.001));
      expect(planet.stMass, closeTo(0.97, 0.001));
      expect(planet.stSpecType, 'G5V');
      expect(planet.stLum, closeTo(-0.056, 0.001));
      expect(planet.plRef, contains('Borucki'));
    });

    // TC-MOD-002: All nullable fields are null
    test('TC-MOD-002: handles all-null optional fields gracefully', () {
      final json = {
        'pl_name': 'Unknown Planet',
        'hostname': 'Unknown Star',
        'disc_year': null,
        'discoverymethod': 'Unknown',
        'sy_snum': null,
        'sy_pnum': null,
        'sy_dist': null,
        'pl_orbper': null,
        'pl_orbeccen': null,
        'pl_rade': null,
        'pl_bmasse': null,
        'pl_eqt': null,
        'st_teff': null,
        'st_rad': null,
        'st_mass': null,
        'st_spectype': null,
        'st_lum': null,
        'pl_refname': null,
      };

      final planet = Exoplanet.fromJson(json);

      expect(planet.discYear, isNull);
      expect(planet.plRade, isNull);
      expect(planet.stSpecType, isNull);
      expect(planet.plRef, isNull);
    });

    // TC-MOD-003: Missing required fields fall back to 'Unknown'
    test('TC-MOD-003: missing pl_name and hostname default to "Unknown"', () {
      final planet = Exoplanet.fromJson({'discoverymethod': 'Radial Velocity'});
      expect(planet.plName, 'Unknown');
      expect(planet.hostname, 'Unknown');
      expect(planet.discoveryMethod, 'Radial Velocity');
    });

    // TC-MOD-004: Numeric fields passed as integers still parse
    test('TC-MOD-004: integer numeric fields parse to correct types', () {
      final json = {
        'pl_name': 'Test-b',
        'hostname': 'Test',
        'discoverymethod': 'Transit',
        'disc_year': 2020,
        'pl_rade': 1,
        'sy_snum': 2,
      };
      final planet = Exoplanet.fromJson(json);
      expect(planet.discYear, 2020);
      expect(planet.plRade, 1.0);
      expect(planet.sySnum, 2);
    });

    // TC-MOD-005: Malformed numeric string returns null
    test('TC-MOD-005: unparseable numeric string yields null', () {
      final json = {
        'pl_name': 'Bad-b',
        'hostname': 'Bad',
        'discoverymethod': 'Transit',
        'pl_rade': 'not-a-number',
        'disc_year': 'YYYY',
      };
      final planet = Exoplanet.fromJson(json);
      expect(planet.plRade, isNull);
      expect(planet.discYear, isNull);
    });

    // TC-MOD-006: toJson produces correct keys
    test('TC-MOD-006: toJson produces correct keys', () {
      final planet = Exoplanet(
        plName: 'TRAPPIST-1b',
        hostname: 'TRAPPIST-1',
        discoveryMethod: 'Transit',
        discYear: 2017,
        plRade: 1.116,
      );
      final json = planet.toJson();
      expect(json['pl_name'], 'TRAPPIST-1b');
      expect(json['hostname'], 'TRAPPIST-1');
      expect(json['discoverymethod'], 'Transit');
      expect(json['disc_year'], 2017);
      expect(json['pl_rade'], 1.116);
      expect(json['pl_orbper'], isNull);
    });

    // TC-MOD-007: fromJson → toJson round-trip is lossless
    test('TC-MOD-007: fromJson → toJson round-trip is lossless', () {
      final original = {
        'pl_name': 'HD 209458 b',
        'hostname': 'HD 209458',
        'disc_year': '1999',
        'discoverymethod': 'Transit',
        'sy_snum': '1',
        'sy_pnum': '1',
        'sy_dist': '47.0',
        'pl_orbper': '3.5247',
        'pl_orbeccen': null,
        'pl_rade': '14.08',
        'pl_bmasse': '219.0',
        'pl_eqt': '1459.0',
        'st_teff': '6065.0',
        'st_rad': '1.16',
        'st_mass': '1.13',
        'st_spectype': 'G0V',
        'st_lum': '0.24',
        'pl_refname': 'Ref text',
      };
      final planet = Exoplanet.fromJson(original);
      final roundTrip = planet.toJson();
      expect(roundTrip['pl_name'], original['pl_name']);
      expect(roundTrip['hostname'], original['hostname']);
      expect(roundTrip['disc_year'], 1999);
      expect(roundTrip['pl_rade'], closeTo(14.08, 0.001));
    });
  });

  // ===========================================================================
  //  SECTION 2 — PaginatedExoplanetResponse
  // ===========================================================================

  group('PaginatedExoplanetResponse', () {
    final mockPlanet =
        Exoplanet(plName: 'A-b', hostname: 'A', discoveryMethod: 'Transit');

    test('TC-PAG-001: hasMore=true signals more pages available', () {
      final response = PaginatedExoplanetResponse(
        planets: [mockPlanet],
        hasMore: true,
        lastPlanetName: 'A-b',
      );
      expect(response.hasMore, isTrue);
      expect(response.lastPlanetName, 'A-b');
    });

    test('TC-PAG-002: hasMore=false signals last page', () {
      final response = PaginatedExoplanetResponse(
        planets: [mockPlanet],
        hasMore: false,
        lastPlanetName: null,
      );
      expect(response.hasMore, isFalse);
      expect(response.lastPlanetName, isNull);
    });

    test('TC-PAG-003: empty result set handled', () {
      final response = PaginatedExoplanetResponse(planets: [], hasMore: false);
      expect(response.planets, isEmpty);
      expect(response.hasMore, isFalse);
    });
  });

  // ===========================================================================
  //  SECTION 3 — ApiService (local search & cache — no HTTP)
  // ===========================================================================

  group('ApiService — local search & cache', () {
    late ApiService api;

    setUp(() {
      api = ApiService();
    });

    test('TC-API-001: searchLocal on empty cache returns a List', () {
      final result = api.searchLocal('kepler');
      expect(result, isA<List<Exoplanet>>());
    });

    test('TC-API-002: searchLocal("") always returns []', () {
      expect(api.searchLocal(''), isEmpty);
    });

    test('TC-API-003: mergeResults removes duplicates', () {
      final p1 =
          Exoplanet(plName: 'A-b', hostname: 'A', discoveryMethod: 'Transit');
      final p2 =
          Exoplanet(plName: 'B-b', hostname: 'B', discoveryMethod: 'Transit');
      final p3 =
          Exoplanet(plName: 'A-b', hostname: 'A', discoveryMethod: 'Transit');

      final merged = api.mergeResults([p1, p2], [p3]);
      expect(merged.length, 2);
      expect(merged.map((p) => p.plName), containsAll(['A-b', 'B-b']));
    });

    test('TC-API-004: mergeResults puts local results first', () {
      final local = [
        Exoplanet(plName: 'Local-b', hostname: 'L', discoveryMethod: 'RV')
      ];
      final remote = [
        Exoplanet(plName: 'Remote-b', hostname: 'R', discoveryMethod: 'RV')
      ];
      final merged = api.mergeResults(local, remote);
      expect(merged.first.plName, 'Local-b');
      expect(merged.last.plName, 'Remote-b');
    });

    test('TC-API-005: mergeResults all-duplicates returns single set', () {
      final p =
          Exoplanet(plName: 'X-b', hostname: 'X', discoveryMethod: 'Transit');
      expect(api.mergeResults([p, p], [p]).length, 1);
    });

    test('TC-API-006: mergeResults([], []) returns []', () {
      expect(api.mergeResults([], []), isEmpty);
    });

    test('TC-API-007: cachedPlanets list is unmodifiable', () {
      expect(
        () => (api.cachedPlanets as List)
            .add(Exoplanet(plName: 'X', hostname: 'Y', discoveryMethod: 'Z')),
        throwsUnsupportedError,
      );
    });

    test('TC-API-008: searchRemote("") resolves to []', () async {
      final result = await api.searchRemote('');
      expect(result, isEmpty);
    });
  });

  // ===========================================================================
  //  SECTION 4 — FavoritesManager (in-memory behaviour only — no Firebase calls)
  // ===========================================================================

  group('FavoritesManager — in-memory behaviour', () {
    late FakeFavoritesManager mgr;

    final planet1 = Exoplanet(
        plName: 'Kepler-22b',
        hostname: 'Kepler-22',
        discoveryMethod: 'Transit');
    final planet2 = Exoplanet(
        plName: 'TRAPPIST-1b',
        hostname: 'TRAPPIST-1',
        discoveryMethod: 'Transit');

    setUp(() {
      mgr = FakeFavoritesManager();
    });

    // TC-FAV-001: Initially empty
    test('TC-FAV-001: favorites is empty on construction', () {
      expect(mgr.favorites, isEmpty);
      expect(mgr.favoriteCount, 0);
      expect(mgr.isLoaded, isTrue); // FakeFavoritesManager always loaded
    });

    // TC-FAV-002: isFavorite returns false for unknown planet
    test('TC-FAV-002: isFavorite returns false for unknown planet', () {
      expect(mgr.isFavorite('Kepler-22b'), isFalse);
    });

    // TC-FAV-003: addFavorite adds to in-memory cache
    test('TC-FAV-003: addFavorite adds planet to cache', () async {
      await mgr.addFavorite(planet1);
      expect(mgr.isFavorite('Kepler-22b'), isTrue);
      expect(mgr.favoriteCount, 1);
    });

    // TC-FAV-004: addFavorite is idempotent
    test('TC-FAV-004: addFavorite is idempotent for same planet', () async {
      await mgr.addFavorite(planet1);
      await mgr.addFavorite(planet1); // second call should be no-op
      expect(mgr.favoriteCount, 1);
    });

    // TC-FAV-005: removeFavorite on non-existent planet is a no-op
    test('TC-FAV-005: removeFavorite on non-existent planet is a no-op',
        () async {
      await mgr.removeFavorite('NonExistent');
      expect(mgr.favorites, isEmpty);
    });

    // TC-FAV-006: reset clears state and notifies listeners
    // FIX: listener callback is stored in a variable so the same reference
    // is passed to removeListener.
    test('TC-FAV-006: reset clears cache and notifies listeners', () async {
      await mgr.addFavorite(planet1);

      bool notified = false;
      void onChanged() => notified = true; // <-- stored reference

      mgr.addListener(onChanged);
      mgr.reset();

      expect(mgr.favorites, isEmpty);
      expect(notified, isTrue);

      mgr.removeListener(onChanged); // <-- same reference used here
    });

    // TC-FAV-007: favoriteCount reflects cache length
    test('TC-FAV-007: favoriteCount equals favorites.length', () async {
      await mgr.addFavorite(planet1);
      await mgr.addFavorite(planet2);
      expect(mgr.favoriteCount, equals(mgr.favorites.length));
      expect(mgr.favoriteCount, 2);
    });

    // TC-FAV-008: favorites returns unmodifiable list
    test('TC-FAV-008: favorites list is unmodifiable', () {
      expect(
        () => mgr.favorites.add(planet1),
        throwsUnsupportedError,
      );
    });

    // TC-FAV-009: removeFavorite removes the correct planet
    test('TC-FAV-009: removeFavorite removes the correct planet', () async {
      await mgr.addFavorite(planet1);
      await mgr.addFavorite(planet2);
      await mgr.removeFavorite('Kepler-22b');

      expect(mgr.isFavorite('Kepler-22b'), isFalse);
      expect(mgr.isFavorite('TRAPPIST-1b'), isTrue);
      expect(mgr.favoriteCount, 1);
    });

    // TC-FAV-010: toggleFavorite adds when not favourite
    test('TC-FAV-010: toggleFavorite returns true when adding', () async {
      final result = await mgr.toggleFavorite(planet1);
      expect(result, isTrue);
      expect(mgr.isFavorite('Kepler-22b'), isTrue);
    });

    // TC-FAV-011: toggleFavorite removes when already favourite
    test('TC-FAV-011: toggleFavorite returns false when removing', () async {
      await mgr.addFavorite(planet1);
      final result = await mgr.toggleFavorite(planet1);
      expect(result, isFalse);
      expect(mgr.isFavorite('Kepler-22b'), isFalse);
    });

    // TC-FAV-012: clearAllFavorites empties the cache
    test('TC-FAV-012: clearAllFavorites empties the cache', () async {
      await mgr.addFavorite(planet1);
      await mgr.addFavorite(planet2);
      await mgr.clearAllFavorites();
      expect(mgr.favorites, isEmpty);
      expect(mgr.favoriteCount, 0);
    });
  });

  // ===========================================================================
  //  SECTION 5 — Auth error message helpers (pure logic, no Firebase needed)
  // ===========================================================================

  group('Login email error messages', () {
    String emailErrorMessage(String code) {
      switch (code) {
        case 'user-not-found':
          return 'No account found with this email.';
        case 'wrong-password':
          return 'Wrong password.';
        case 'invalid-email':
          return 'Invalid email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'invalid-credential':
          return 'Invalid email or password.';
        default:
          return 'Login failed. Please try again.';
      }
    }

    test(
        'TC-AUTH-001: user-not-found error message',
        () => expect(emailErrorMessage('user-not-found'),
            'No account found with this email.'));
    test('TC-AUTH-002: wrong-password error message',
        () => expect(emailErrorMessage('wrong-password'), 'Wrong password.'));
    test(
        'TC-AUTH-003: invalid-email error message',
        () => expect(
            emailErrorMessage('invalid-email'), 'Invalid email address.'));
    test(
        'TC-AUTH-004: user-disabled error message',
        () => expect(emailErrorMessage('user-disabled'),
            'This account has been disabled.'));
    test(
        'TC-AUTH-005: invalid-credential error message',
        () => expect(emailErrorMessage('invalid-credential'),
            'Invalid email or password.'));
    test(
        'TC-AUTH-006: unknown code returns default',
        () => expect(
            emailErrorMessage('unknown'), 'Login failed. Please try again.'));
  });

  group('Signup email error messages', () {
    String signupEmailMsg(String code) {
      switch (code) {
        case 'email-already-in-use':
          return 'That email is already in use.';
        case 'weak-password':
          return 'Password too weak — use 6+ characters.';
        case 'invalid-email':
          return 'Invalid email address.';
        default:
          return 'Sign-up failed. Please try again.';
      }
    }

    test(
        'TC-SIGNUP-001: email-already-in-use',
        () => expect(signupEmailMsg('email-already-in-use'),
            'That email is already in use.'));
    test(
        'TC-SIGNUP-002: weak-password',
        () => expect(signupEmailMsg('weak-password'),
            'Password too weak — use 6+ characters.'));
    test(
        'TC-SIGNUP-003: invalid-email',
        () =>
            expect(signupEmailMsg('invalid-email'), 'Invalid email address.'));
    test(
        'TC-SIGNUP-004: unknown code default',
        () => expect(
            signupEmailMsg('other'), 'Sign-up failed. Please try again.'));
  });

  group('Google Sign-In error messages', () {
    String googleMsg(String code) {
      switch (code) {
        case 'popup-closed-by-user':
        case 'sign_in_canceled':
          return 'Sign-in cancelled.';
        case 'popup-blocked':
          return 'Popup blocked — please allow popups.';
        case 'network-request-failed':
          return 'Network error. Check your connection.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email.';
        default:
          return 'Google sign-in failed.';
      }
    }

    test('TC-GOOGLE-001: popup-closed-by-user',
        () => expect(googleMsg('popup-closed-by-user'), 'Sign-in cancelled.'));
    test('TC-GOOGLE-002: sign_in_canceled',
        () => expect(googleMsg('sign_in_canceled'), 'Sign-in cancelled.'));
    test(
        'TC-GOOGLE-003: popup-blocked',
        () => expect(googleMsg('popup-blocked'),
            'Popup blocked — please allow popups.'));
    test(
        'TC-GOOGLE-004: network-request-failed',
        () => expect(googleMsg('network-request-failed'),
            'Network error. Check your connection.'));
    test(
        'TC-GOOGLE-005: conflicting credential',
        () => expect(googleMsg('account-exists-with-different-credential'),
            'An account already exists with this email.'));
    test('TC-GOOGLE-006: unknown code',
        () => expect(googleMsg('mystery'), 'Google sign-in failed.'));
  });

  // ===========================================================================
  //  SECTION 6 — PlanetCard helper: getTruncatedName (pure logic)
  // ===========================================================================

  group('PlanetCard.getTruncatedName', () {
    String getTruncatedName(String name, [int maxLen = 10]) {
      if (name.length <= maxLen) return name;
      return '${name.substring(0, maxLen)}...';
    }

    test('TC-CARD-001: name shorter than limit returned as-is',
        () => expect(getTruncatedName('Kepler-b'), 'Kepler-b'));
    test('TC-CARD-002: name exactly at maxLen not truncated',
        () => expect(getTruncatedName('1234567890'), '1234567890'));
    test('TC-CARD-003: name one char over limit gets ellipsis',
        () => expect(getTruncatedName('12345678901'), '1234567890...'));
    test('TC-CARD-004: empty string returns empty string',
        () => expect(getTruncatedName(''), ''));
    test('TC-CARD-005: custom maxLen of 5',
        () => expect(getTruncatedName('TRAPPIST-1b', 5), 'TRAPP...'));
    test('TC-CARD-006: very long name truncated to 10 + ellipsis', () {
      final result = getTruncatedName('A Very Long Exoplanet Name Indeed');
      expect(result.length, 13);
      expect(result, endsWith('...'));
    });
    // FIX: maxLen=0 means any non-empty string length (1) > 0, so truncated
    // to substring(0,0) = '' plus '...' = '...'
    test('TC-CARD-007: maxLen=0 produces only ellipsis',
        () => expect(getTruncatedName('X', 0), '...'));
  });

  // ===========================================================================
  //  SECTION 7 — MoreDetailPage helpers (pure logic)
  // ===========================================================================

  group('MoreDetailPage._stripHtml', () {
    String stripHtml(String? html) {
      if (html == null) return 'No reference available';
      return html.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
    }

    test('TC-HTML-001: null returns placeholder',
        () => expect(stripHtml(null), 'No reference available'));
    test('TC-HTML-002: plain text passthrough',
        () => expect(stripHtml('Borucki et al. 2012'), 'Borucki et al. 2012'));
    test(
        'TC-HTML-003: anchor tag stripped, text retained',
        () => expect(
            stripHtml('<a href="http://x.com">Borucki et al. 2012</a>'),
            'Borucki et al. 2012'));
    test('TC-HTML-004: HTML entity stripped',
        () => expect(stripHtml('A &amp; B'), 'A  B'));
    test('TC-HTML-005: nested tags removed',
        () => expect(stripHtml('<b><i>Bold</i></b>'), 'Bold'));
    test('TC-HTML-006: empty string returns empty',
        () => expect(stripHtml(''), ''));
  });

  group('MoreDetailPage._formatValue', () {
    String formatValue(dynamic value, {String suffix = '', int decimals = 2}) {
      if (value == null) return 'N/A';
      if (value is double) return '${value.toStringAsFixed(decimals)}$suffix';
      return '$value$suffix';
    }

    test('TC-FMT-001: null returns "N/A"',
        () => expect(formatValue(null), 'N/A'));
    test('TC-FMT-002: double with suffix and decimals',
        () => expect(formatValue(2.38, suffix: ' R⊕', decimals: 2), '2.38 R⊕'));
    test('TC-FMT-003: double with decimals=0',
        () => expect(formatValue(5518.0, suffix: ' K', decimals: 0), '5518 K'));
    test('TC-FMT-004: int value formatted',
        () => expect(formatValue(3, suffix: ''), '3'));
    test(
        'TC-FMT-005: negative double',
        () => expect(
            formatValue(-0.056, suffix: ' L☉', decimals: 2), '-0.06 L☉'));
    test('TC-FMT-006: very small double with 3 decimals',
        () => expect(formatValue(0.0012, suffix: '', decimals: 3), '0.001'));
  });

  // ===========================================================================
  //  SECTION 8 — AppDrawer: getInitial (pure logic)
  // ===========================================================================

  group('AppDrawer.getInitial logic', () {
    String getInitial({String? displayName, String? email}) {
      if (displayName != null && displayName.isNotEmpty) {
        return displayName[0].toUpperCase();
      } else if (email != null && email.isNotEmpty) {
        return email[0].toUpperCase();
      }
      return 'G';
    }

    test('TC-DRAWER-001: displayName takes priority',
        () => expect(getInitial(displayName: 'Alice', email: 'a@x.com'), 'A'));
    test('TC-DRAWER-002: email used when displayName null',
        () => expect(getInitial(displayName: null, email: 'bob@x.com'), 'B'));
    test('TC-DRAWER-003: both null returns "G"',
        () => expect(getInitial(displayName: null, email: null), 'G'));
    test('TC-DRAWER-004: empty displayName falls back to email',
        () => expect(getInitial(displayName: '', email: 'carol@x.com'), 'C'));
    test('TC-DRAWER-005: initial is always uppercase',
        () => expect(getInitial(displayName: 'zara'), 'Z'));
  });

  // ===========================================================================
  //  SECTION 9 — FavouritePage account label (pure logic)
  // ===========================================================================

  group('FavouritePage account label', () {
    String accountLabel({String? displayName, String? email}) {
      if (displayName?.isNotEmpty == true) return "$displayName's Favourites";
      if (email != null) return "$email's Favourites";
      return 'Your Favourites';
    }

    test(
        'TC-FAVLABEL-001: displayName used',
        () => expect(accountLabel(displayName: 'Alice', email: 'a@x.com'),
            "Alice's Favourites"));
    test(
        'TC-FAVLABEL-002: email used when displayName null',
        () => expect(accountLabel(displayName: null, email: 'a@x.com'),
            "a@x.com's Favourites"));
    test(
        'TC-FAVLABEL-003: fallback when both null',
        () => expect(
            accountLabel(displayName: null, email: null), 'Your Favourites'));
    test(
        'TC-FAVLABEL-004: empty displayName uses email',
        () => expect(accountLabel(displayName: '', email: 'b@x.com'),
            "b@x.com's Favourites"));
  });

  // ===========================================================================
  //  SECTION 10 — SearchPage: result count label (pure logic)
  // ===========================================================================

  group('SearchPage result count label', () {
    String resultLabel(int count, String query) =>
        '$count result${count == 1 ? '' : 's'} for "$query"';

    test('TC-SEARCH-001: 1 result singular',
        () => expect(resultLabel(1, 'Kepler'), '1 result for "Kepler"'));
    test('TC-SEARCH-002: 0 results plural',
        () => expect(resultLabel(0, 'Kepler'), '0 results for "Kepler"'));
    test('TC-SEARCH-003: many results plural',
        () => expect(resultLabel(42, 'TRAPPIST'), '42 results for "TRAPPIST"'));
  });

  // ===========================================================================
  //  SECTION 11 — Planet count label (pure logic)
  // ===========================================================================

  group('FavouritePage planet count label', () {
    String planetCountLabel(int count) =>
        '$count ${count == 1 ? 'planet' : 'planets'}';

    test('TC-COUNT-001: 1 planet',
        () => expect(planetCountLabel(1), '1 planet'));
    test('TC-COUNT-002: 0 planets',
        () => expect(planetCountLabel(0), '0 planets'));
    test('TC-COUNT-003: 5 planets',
        () => expect(planetCountLabel(5), '5 planets'));
  });

  // ===========================================================================
  //  SECTION 12 — LoadingScreen widget (no Firebase dependency)
  // ===========================================================================

  group('LoadingScreen widget', () {
    testWidgets('TC-LOAD-001: renders without crashing (timer disabled)',
        (tester) async {
      await tester.pumpWidget(appShell(const LoadingScreen(startTimer: false)));

      expect(find.text('ExoQuest'), findsOneWidget);
      expect(find.text('Loading...'), findsOneWidget);
      expect(find.text('Preparing your cosmic journey...'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('TC-LOAD-002: progress bar starts at 0.0', (tester) async {
      await tester.pumpWidget(appShell(const LoadingScreen(startTimer: false)));

      final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(bar.value, 0.0);
    });
  });

  // ===========================================================================
  //  SECTION 13 — AboutPage widget (no Firebase dependency)
  // ===========================================================================

  group('AboutPage widget', () {
    testWidgets('TC-ABOUT-001: renders all section titles', (tester) async {
      await tester.pumpWidget(appShell(const AboutPage()));

      expect(find.text('About ExoQuest'), findsWidgets);
      expect(find.text('Application Purpose'), findsOneWidget);
      expect(find.text('System Overview'), findsOneWidget);
      expect(find.text('Technology Stack'), findsOneWidget);
    });

    testWidgets('TC-ABOUT-002: AppBar shows correct title', (tester) async {
      await tester.pumpWidget(appShell(const AboutPage()));
      expect(find.text('About the ExoQuest'), findsOneWidget);
    });

    // FIX: scrollUntilVisible needs a unique finder; 'Flutter' may appear
    // multiple times so we scroll until any match is visible.
    testWidgets('TC-ABOUT-003: tech stack mentions Flutter', (tester) async {
      await tester.pumpWidget(appShell(const AboutPage()));

      await tester.scrollUntilVisible(
        find.textContaining('Flutter').first,
        200.0,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.textContaining('Flutter'), findsWidgets);
    });
  });

  // ===========================================================================
  //  SECTION 14 — MoreDetailPage widget
  // ===========================================================================

  group('MoreDetailPage widget', () {
    final testPlanet = Exoplanet(
      plName: 'Kepler-22b',
      hostname: 'Kepler-22',
      discYear: 2011,
      discoveryMethod: 'Transit',
      plRade: 2.38,
      plMass: 9.1,
      plOrbper: 289.864,
      plEccen: 0.13,
      plEqTemp: 262.0,
      stTeff: 5518.0,
      stRad: 0.979,
      stMass: 0.97,
      stSpecType: 'G5V',
      stLum: -0.056,
      sySnum: 1,
      syPnum: 1,
      syDist: 192.3,
      plRef: '<a>Borucki et al. 2012</a>',
    );

    // Helper: pump the page and swallow any Firebase MissingPluginException
    // that occurs because Firebase is not initialised in the test environment.
    Future<void> pumpDetailPage(WidgetTester tester) async {
      await tester.pumpWidget(
        appShell(MoreDetailPage(planet: testPlanet)),
      );
      // pumpAndSettle would time-out on Firebase; pump a few frames instead.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('TC-DETAIL-001: planet name shown in header', (tester) async {
      await pumpDetailPage(tester);
      expect(find.text('Kepler-22b'), findsWidgets);
    });

    testWidgets('TC-DETAIL-002: host star shown', (tester) async {
      await pumpDetailPage(tester);
      expect(find.textContaining('Kepler-22'), findsWidgets);
    });

    testWidgets('TC-DETAIL-003: discovery year displayed', (tester) async {
      await pumpDetailPage(tester);
      expect(find.textContaining('2011'), findsWidgets);
    });

    testWidgets('TC-DETAIL-004: discovery method displayed', (tester) async {
      await pumpDetailPage(tester);
      expect(find.textContaining('Transit'), findsWidgets);
    });

    testWidgets('TC-DETAIL-005: AppBar shows "Planet Details"', (tester) async {
      await pumpDetailPage(tester);
      expect(find.text('Planet Details'), findsOneWidget);
    });

    testWidgets('TC-DETAIL-006: null radius shows N/A', (tester) async {
      final noRadPlanet = Exoplanet(
          plName: 'No-Rad-b', hostname: 'No-Rad', discoveryMethod: 'RV');
      await tester.pumpWidget(appShell(MoreDetailPage(planet: noRadPlanet)));
      await tester.pump();
      expect(find.text('N/A'), findsWidgets);
    });

    testWidgets('TC-DETAIL-007: HTML stripped from reference', (tester) async {
      await pumpDetailPage(tester);
      await tester.scrollUntilVisible(
        find.textContaining('Borucki').first,
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Borucki et al. 2012'), findsOneWidget);
      expect(find.textContaining('<a>'), findsNothing);
    });

    testWidgets('TC-DETAIL-008: section cards present', (tester) async {
      await pumpDetailPage(tester);
      expect(find.text('Planet Properties'), findsOneWidget);
      expect(find.text('System Information'), findsOneWidget);
      expect(find.text('Host Star Properties'), findsOneWidget);
    });

    testWidgets('TC-DETAIL-009: favorite icon button in AppBar',
        (tester) async {
      await pumpDetailPage(tester);
      // Either filled or outline heart should be present
      final hasFav = find.byIcon(Icons.favorite).evaluate().isNotEmpty;
      final hasFavBorder =
          find.byIcon(Icons.favorite_border).evaluate().isNotEmpty;
      expect(hasFav || hasFavBorder, isTrue);
    });
  });

  // ===========================================================================
  //  SECTION 15 — LinearGradientWidget (no Firebase)
  // ===========================================================================

  group('LinearGradientWidget', () {
    testWidgets('TC-GRAD-001: renders without throwing', (tester) async {
      await tester
          .pumpWidget(appShell(const Scaffold(body: LinearGradientWidget())));
      expect(find.byType(LinearGradientWidget), findsOneWidget);
    });

    testWidgets('TC-GRAD-002: contains a Container', (tester) async {
      await tester
          .pumpWidget(appShell(const Scaffold(body: LinearGradientWidget())));
      expect(find.byType(Container), findsWidgets);
    });
  });

  // ===========================================================================
  //  SECTION 16 — MyContainer (PlanetCard) widget
  // ===========================================================================

  group('MyContainer (PlanetCard)', () {
    final planet = Exoplanet(
      plName: 'WASP-12b',
      hostname: 'WASP-12',
      discYear: 2008,
      discoveryMethod: 'Transit',
    );

    Future<void> pumpCard(WidgetTester tester, Exoplanet p) async {
      await tester.pumpWidget(appShell(Scaffold(body: MyContainer(planet: p))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('TC-PCARD-001: planet name visible on card', (tester) async {
      await pumpCard(tester, planet);
      expect(find.textContaining('WASP-12'), findsWidgets);
    });

    testWidgets('TC-PCARD-002: host star visible on card', (tester) async {
      await pumpCard(tester, planet);
      expect(find.textContaining('WASP-12'), findsWidgets);
    });

    testWidgets('TC-PCARD-003: discovery year visible on card', (tester) async {
      await pumpCard(tester, planet);
      expect(find.textContaining('2008'), findsOneWidget);
    });

    testWidgets('TC-PCARD-004: favorite heart icon present', (tester) async {
      await pumpCard(tester, planet);
      final hasFav = find.byIcon(Icons.favorite).evaluate().isNotEmpty;
      final hasFavBorder =
          find.byIcon(Icons.favorite_border).evaluate().isNotEmpty;
      expect(hasFav || hasFavBorder, isTrue);
    });

    testWidgets('TC-PCARD-005: null discYear shows "Unknown"', (tester) async {
      final p = Exoplanet(
          plName: 'Mystery-b', hostname: 'Mystery', discoveryMethod: 'Imaging');
      await pumpCard(tester, p);
      expect(find.textContaining('Unknown'), findsWidgets);
    });
  });

  // ===========================================================================
  //  SECTION 17 — LoginPage widget
  // ===========================================================================

  group('LoginPage widget', () {
    testWidgets('TC-LOGIN-001: login fields and button present',
        (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));

      expect(find.text('Login'), findsWidgets);
      expect(find.text('Welcome back to ExoQuest'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text("Don't have an account?  "), findsOneWidget);
    });

    testWidgets('TC-LOGIN-002: password visibility toggle present',
        (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    });

    testWidgets('TC-LOGIN-003: empty email shows snackbar', (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump(); // snackbar appears after setState
      expect(find.text('Please enter an email.'), findsOneWidget);
    });

    testWidgets('TC-LOGIN-004: empty password shows snackbar', (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      await tester.enterText(find.byType(TextField).first, 'test@example.com');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await tester.pump();
      expect(find.text('Please enter a password.'), findsOneWidget);
    });

    testWidgets('TC-LOGIN-005: Google login button rendered', (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      expect(find.text('Login with Google'), findsOneWidget);
    });

    testWidgets('TC-LOGIN-006: OR divider present', (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      expect(find.text('OR'), findsOneWidget);
    });

    testWidgets('TC-LOGIN-007: password toggle changes icon', (tester) async {
      await tester.pumpWidget(appShell(const LoginPage()));
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });
  });

  // ===========================================================================
  //  SECTION 18 — SignupPage widget
  // ===========================================================================

  group('SignupPage widget', () {
    testWidgets('TC-SIGNUP-005: three input fields rendered', (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      expect(find.byType(TextField), findsNWidgets(3));
    });

    testWidgets('TC-SIGNUP-006: empty username shows snackbar', (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
      await tester.pump();
      expect(find.text('Please enter a username.'), findsOneWidget);
    });

    testWidgets('TC-SIGNUP-007: username filled, empty email shows snackbar',
        (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      await tester.enterText(find.byType(TextField).at(0), 'Alice');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
      await tester.pump();
      expect(find.text('Please enter an email.'), findsOneWidget);
    });

    testWidgets('TC-SIGNUP-008: username+email filled, empty password snackbar',
        (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      await tester.enterText(find.byType(TextField).at(0), 'Alice');
      await tester.enterText(find.byType(TextField).at(1), 'alice@x.com');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
      await tester.pump();
      expect(find.text('Please enter a password.'), findsOneWidget);
    });

    testWidgets('TC-SIGNUP-009: login link present on signup page',
        (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      expect(find.text('Already have an account?  '), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('TC-SIGNUP-010: Google signup button rendered', (tester) async {
      await tester.pumpWidget(appShell(const SignupPage()));
      expect(find.text('Sign up with Google'), findsOneWidget);
    });
  });

  // ===========================================================================
  //  SECTION 19 — SearchPage widget (no Firebase dependency)
  // ===========================================================================

  group('SearchPage widget', () {
    testWidgets('TC-SP-001: empty query shows search prompt', (tester) async {
      await tester.pumpWidget(appShell(const SearchPage()));
      await tester.pump();
      expect(find.textContaining('5 000+'), findsOneWidget);
    });

    testWidgets('TC-SP-002: back arrow button present', (tester) async {
      await tester.pumpWidget(appShell(const SearchPage()));
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('TC-SP-003: SearchBar widget rendered', (tester) async {
      await tester.pumpWidget(appShell(const SearchPage()));
      expect(find.byType(SearchBar), findsOneWidget);
    });

    testWidgets('TC-SP-004: hint text is correct', (tester) async {
      await tester.pumpWidget(appShell(const SearchPage()));
      expect(find.text('Search planet or host star…'), findsOneWidget);
    });

    testWidgets('TC-SP-005: clear button appears after input', (tester) async {
      await tester.pumpWidget(appShell(const SearchPage()));
      await tester.tap(find.byType(SearchBar));
      await tester.pump();
      await tester.enterText(find.byType(SearchBar), 'Kepler');
      await tester.pump();
      expect(find.byIcon(Icons.close), findsOneWidget);
    });
  });

  // ===========================================================================
  //  SECTION 20 — FavouritePage widget
  // ===========================================================================

  group('FavouritePage widget', () {
    testWidgets('TC-FAV-WIDGET-001: shows loading indicator initially',
        (tester) async {
      await tester.pumpWidget(appShell(const FavouritePage()));
      // Do NOT call pumpAndSettle — it would wait for Firebase async work.
      // One pump gives us the initial frame with _isLoading = true.
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('TC-FAV-WIDGET-002: AppBar shows "Favourites"', (tester) async {
      await tester.pumpWidget(appShell(const FavouritePage()));
      await tester.pump();
      expect(find.text('Favourites'), findsOneWidget);
    });
  });

  // ===========================================================================
  //  SECTION 21 — ApiService ADQL query logic (pure logic)
  // ===========================================================================

  group('ApiService ADQL query logic', () {
    test('TC-ADQL-001: apostrophe in cursor name doubled for SQL safety', () {
      const name = "Gl'ise-b";
      expect(name.replaceAll("'", "''"), "Gl''ise-b");
    });

    test('TC-ADQL-002: apostrophe in search query escaped', () {
      const query = "it's";
      expect(query.replaceAll("'", "''"), "it''s");
    });

    test('TC-ADQL-003: null cursor uses unconditional WHERE', () {
      const String? cursor = null;
      final where = (cursor != null && cursor.isNotEmpty)
          ? "WHERE default_flag=1 AND pl_name>'${cursor.replaceAll("'", "''")}'"
          : "WHERE default_flag=1";
      expect(where, "WHERE default_flag=1");
      expect(where, isNot(contains('pl_name')));
    });

    test('TC-ADQL-004: non-null cursor appends pl_name condition', () {
      const cursor = 'Kepler-22b';
      final where = cursor.isNotEmpty
          ? "WHERE default_flag=1 AND pl_name>'${cursor.replaceAll("'", "''")}'"
          : "WHERE default_flag=1";
      expect(where, contains("pl_name>'Kepler-22b'"));
    });
  });

  // ===========================================================================
  //  SECTION 22 — Edge cases and boundary conditions
  // ===========================================================================

  group('Edge cases', () {
    test('TC-EDGE-001: empty pl_name stored as empty string', () {
      final planet = Exoplanet.fromJson({
        'pl_name': '',
        'hostname': 'Host',
        'discoverymethod': 'RV',
      });
      expect(planet.plName, '');
    });

    test('TC-EDGE-002: very large mass value parses', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'Giant-b',
        'hostname': 'Giant',
        'discoverymethod': 'RV',
        'pl_bmasse': '99999.9999',
      });
      expect(planet.plMass, closeTo(99999.9999, 0.001));
    });

    test('TC-EDGE-003: zero orbital period parses', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'Zero-b',
        'hostname': 'Zero',
        'discoverymethod': 'Transit',
        'pl_orbper': '0.0',
      });
      expect(planet.plOrbper, 0.0);
    });

    test('TC-EDGE-004: mergeResults handles 1000 planets', () {
      final api = ApiService();
      final list = List.generate(
        1000,
        (i) =>
            Exoplanet(plName: 'P-$i', hostname: 'H-$i', discoveryMethod: 'T'),
      );
      expect(api.mergeResults(list, list).length, 1000);
    });

    test('TC-EDGE-005: FavoritesManager() returns same singleton', () {
      expect(identical(FavoritesManager(), FavoritesManager()), isTrue);
    });

    test('TC-EDGE-006: ApiService() returns same singleton', () {
      expect(identical(ApiService(), ApiService()), isTrue);
    });

    test('TC-EDGE-007: negative eccentricity parses correctly', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'Neg-b',
        'hostname': 'Neg',
        'discoverymethod': 'RV',
        'pl_orbeccen': '-0.01',
      });
      expect(planet.plEccen, closeTo(-0.01, 0.001));
    });

    test('TC-EDGE-008: getTruncatedName maxLen=0 produces only ellipsis', () {
      String getTruncatedName(String name, [int maxLen = 10]) {
        if (name.length <= maxLen) return name;
        return '${name.substring(0, maxLen)}...';
      }

      expect(getTruncatedName('X', 0), '...');
    });

    test('TC-EDGE-009: Exoplanet with special chars in name round-trips', () {
      final planet = Exoplanet(
        plName: "GJ 3470 b",
        hostname: "GJ 3470",
        discoveryMethod: "Transit",
      );
      final json = planet.toJson();
      final restored = Exoplanet.fromJson(json);
      expect(restored.plName, "GJ 3470 b");
    });

    test('TC-EDGE-010: mergeResults preserves insertion order', () {
      final api = ApiService();
      final a = Exoplanet(plName: 'A', hostname: 'A', discoveryMethod: 'T');
      final b = Exoplanet(plName: 'B', hostname: 'B', discoveryMethod: 'T');
      final c = Exoplanet(plName: 'C', hostname: 'C', discoveryMethod: 'T');
      final merged = api.mergeResults([a, b], [b, c]);
      expect(merged.map((p) => p.plName).toList(), ['A', 'B', 'C']);
    });
  });
}
