import 'package:flutter_test/flutter_test.dart';
import 'package:exo_quest/shared/models/exoplanet_api.dart';

void main() {
  // ──────────────────────────────────────────────────────────────────────────
  // Exoplanet.fromJson
  // ──────────────────────────────────────────────────────────────────────────
  group('Exoplanet.fromJson', () {
    test('parses a fully-populated JSON record', () {
      final json = {
        'pl_name': 'Kepler-22 b',
        'hostname': 'Kepler-22',
        'disc_year': '2011',
        'discoverymethod': 'Transit',
        'sy_snum': '1',
        'sy_pnum': '1',
        'sy_dist': '188.6',
        'pl_orbper': '289.8623',
        'pl_orbeccen': '0.0',
        'pl_rade': '2.38',
        'pl_bmasse': null,
        'pl_eqt': '262.0',
        'st_teff': '5518.0',
        'st_rad': '0.979',
        'st_mass': '0.97',
        'st_spectype': 'G5V',
        'st_lum': '-0.015',
        'pl_refname': 'Borucki et al. 2012',
      };

      final planet = Exoplanet.fromJson(json);

      expect(planet.plName, 'Kepler-22 b');
      expect(planet.hostname, 'Kepler-22');
      expect(planet.discYear, 2011);
      expect(planet.discoveryMethod, 'Transit');
      expect(planet.sySnum, 1);
      expect(planet.syPnum, 1);
      expect(planet.syDist, closeTo(188.6, 0.01));
      expect(planet.plOrbper, closeTo(289.8623, 0.001));
      expect(planet.plEccen, 0.0);
      expect(planet.plRade, closeTo(2.38, 0.001));
      expect(planet.plMass, isNull);
      expect(planet.plEqTemp, 262.0);
      expect(planet.stTeff, 5518.0);
      expect(planet.stRad, 0.979);
      expect(planet.stMass, 0.97);
      expect(planet.stSpecType, 'G5V');
      expect(planet.stLum, closeTo(-0.015, 0.001));
      expect(planet.plRef, 'Borucki et al. 2012');
    });

    test('uses "Unknown" for missing pl_name / hostname / discoverymethod', () {
      final planet = Exoplanet.fromJson({});
      expect(planet.plName, 'Unknown');
      expect(planet.hostname, 'Unknown');
      expect(planet.discoveryMethod, 'Unknown');
    });

    test('all numeric fields are null when JSON values are null', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'Test b',
        'hostname': 'Test',
        'discoverymethod': 'Imaging',
      });

      expect(planet.discYear, isNull);
      expect(planet.sySnum, isNull);
      expect(planet.syPnum, isNull);
      expect(planet.syDist, isNull);
      expect(planet.plOrbper, isNull);
      expect(planet.plEccen, isNull);
      expect(planet.plRade, isNull);
      expect(planet.plMass, isNull);
      expect(planet.plEqTemp, isNull);
      expect(planet.stTeff, isNull);
      expect(planet.stRad, isNull);
      expect(planet.stMass, isNull);
      expect(planet.stSpecType, isNull);
      expect(planet.stLum, isNull);
      expect(planet.plRef, isNull);
    });

    test('parses numeric values supplied as strings (API quirk)', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'X b',
        'hostname': 'X',
        'discoverymethod': 'RV',
        'disc_year': '2003',
        'pl_rade': '1.5',
        'pl_bmasse': '3.2',
      });

      expect(planet.discYear, 2003);
      expect(planet.plRade, 1.5);
      expect(planet.plMass, 3.2);
    });

    test('returns null for numeric fields that cannot be parsed', () {
      final planet = Exoplanet.fromJson({
        'pl_name': 'Y b',
        'hostname': 'Y',
        'discoverymethod': 'RV',
        'disc_year': 'N/A',
        'pl_rade': 'unknown',
      });

      expect(planet.discYear, isNull);
      expect(planet.plRade, isNull);
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // Exoplanet.toJson  (round-trip)
  // ──────────────────────────────────────────────────────────────────────────
  group('Exoplanet.toJson', () {
    test('round-trips a fully-populated planet', () {
      final original = Exoplanet(
        plName: 'HD 209458 b',
        hostname: 'HD 209458',
        discYear: 1999,
        discoveryMethod: 'Transit',
        sySnum: 1,
        syPnum: 1,
        syDist: 47.0,
        plOrbper: 3.52474,
        plEccen: 0.0,
        plRade: 15.12,
        plMass: 219.0,
        plEqTemp: 1459.0,
        stTeff: 6065.0,
        stRad: 1.155,
        stMass: 1.119,
        stSpecType: 'G0V',
        stLum: 0.2,
        plRef: 'Charbonneau et al. 2000',
      );

      final json = original.toJson();
      final restored = Exoplanet.fromJson(json);

      expect(restored.plName, original.plName);
      expect(restored.hostname, original.hostname);
      expect(restored.discYear, original.discYear);
      expect(restored.discoveryMethod, original.discoveryMethod);
      expect(restored.plRade, original.plRade);
      expect(restored.plMass, original.plMass);
      expect(restored.stSpecType, original.stSpecType);
    });

    test('toJson preserves null values', () {
      final planet = Exoplanet(
        plName: 'Z b',
        hostname: 'Z',
        discoveryMethod: 'RV',
      );
      final json = planet.toJson();
      expect(json['disc_year'], isNull);
      expect(json['pl_rade'], isNull);
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // PaginatedExoplanetResponse
  // ──────────────────────────────────────────────────────────────────────────
  group('PaginatedExoplanetResponse', () {
    test('stores planets, hasMore, and lastPlanetName correctly', () {
      final p =
          Exoplanet(plName: 'A b', hostname: 'A', discoveryMethod: 'Transit');
      final response = PaginatedExoplanetResponse(
        planets: [p],
        hasMore: true,
        lastPlanetName: 'A b',
      );

      expect(response.planets, hasLength(1));
      expect(response.hasMore, isTrue);
      expect(response.lastPlanetName, 'A b');
    });

    test('accepts empty list with hasMore=false', () {
      final response = PaginatedExoplanetResponse(
        planets: [],
        hasMore: false,
        lastPlanetName: null,
      );

      expect(response.planets, isEmpty);
      expect(response.hasMore, isFalse);
      expect(response.lastPlanetName, isNull);
    });
  });

  // ──────────────────────────────────────────────────────────────────────────
  // ApiService — cache & search helpers (no network needed)
  // ──────────────────────────────────────────────────────────────────────────
  group('ApiService cache', () {
    // The singleton accumulates state between tests — we test behaviours
    // that don't depend on a clean slate, using unique planet names.

    test('mergeResults deduplicates by plName', () {
      final api = ApiService();

      final p1 = Exoplanet(
          plName: 'Merge-1 b', hostname: 'M1', discoveryMethod: 'Transit');
      final p2 =
          Exoplanet(plName: 'Merge-2 b', hostname: 'M2', discoveryMethod: 'RV');
      final duplicate = Exoplanet(
          plName: 'Merge-1 b', hostname: 'M1', discoveryMethod: 'Transit');

      final merged = api.mergeResults([p1, p2], [duplicate, p2]);

      // Merge-1 b and Merge-2 b appear only once each.
      expect(merged, hasLength(2));
      expect(
          merged.map((e) => e.plName), containsAll(['Merge-1 b', 'Merge-2 b']));
    });

    test('mergeResults returns local results first', () {
      final api = ApiService();

      final local = Exoplanet(
          plName: 'Local-A b', hostname: 'LA', discoveryMethod: 'Transit');
      final remote = Exoplanet(
          plName: 'Remote-B b', hostname: 'RB', discoveryMethod: 'Transit');

      final merged = api.mergeResults([local], [remote]);

      expect(merged.first.plName, 'Local-A b');
      expect(merged.last.plName, 'Remote-B b');
    });

    test('searchLocal returns empty list for empty query', () {
      final api = ApiService();
      expect(api.searchLocal(''), isEmpty);
    });

    test('cachedPlanets returns an unmodifiable list', () {
      final api = ApiService();
      expect(
        () => (api.cachedPlanets as dynamic).add(null),
        throwsA(anything),
      );
    });
  });
}
