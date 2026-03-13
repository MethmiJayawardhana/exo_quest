import 'dart:convert';
import 'package:http/http.dart' as http;

// ─────────────────────────── MODEL ────────────────────────────────────────────

class Exoplanet {
  final String plName;
  final String hostname;
  final int? discYear;
  final String discoveryMethod;

  final int? sySnum;
  final int? syPnum;
  final double? syDist;

  final double? plOrbper;
  final double? plEccen;
  final double? plRade;
  final double? plMass;
  final double? plEqTemp;

  final double? stTeff;
  final double? stRad;
  final double? stMass;
  final String? stSpecType;
  final double? stLum;

  final String? plRef;

  Exoplanet({
    required this.plName,
    required this.hostname,
    this.discYear,
    required this.discoveryMethod,
    this.sySnum,
    this.syPnum,
    this.syDist,
    this.plOrbper,
    this.plEccen,
    this.plRade,
    this.plMass,
    this.plEqTemp,
    this.stTeff,
    this.stRad,
    this.stMass,
    this.stSpecType,
    this.stLum,
    this.plRef,
  });

  factory Exoplanet.fromJson(Map<String, dynamic> json) {
    double? d(dynamic v) => v == null ? null : double.tryParse(v.toString());
    int? i(dynamic v) => v == null ? null : int.tryParse(v.toString());

    return Exoplanet(
      plName: json['pl_name'] ?? 'Unknown',
      hostname: json['hostname'] ?? 'Unknown',
      discYear: i(json['disc_year']),
      discoveryMethod: json['discoverymethod'] ?? 'Unknown',
      sySnum: i(json['sy_snum']),
      syPnum: i(json['sy_pnum']),
      syDist: d(json['sy_dist']),
      plOrbper: d(json['pl_orbper']),
      plEccen: d(json['pl_orbeccen']),
      plRade: d(json['pl_rade']),
      plMass: d(json['pl_bmasse']),
      plEqTemp: d(json['pl_eqt']),
      stTeff: d(json['st_teff']),
      stRad: d(json['st_rad']),
      stMass: d(json['st_mass']),
      stSpecType: json['st_spectype'],
      stLum: d(json['st_lum']),
      plRef: json['pl_refname'],
    );
  }

  Map<String, dynamic> toJson() => {
        'pl_name': plName,
        'hostname': hostname,
        'disc_year': discYear,
        'discoverymethod': discoveryMethod,
        'sy_snum': sySnum,
        'sy_pnum': syPnum,
        'sy_dist': syDist,
        'pl_orbper': plOrbper,
        'pl_orbeccen': plEccen,
        'pl_rade': plRade,
        'pl_bmasse': plMass,
        'pl_eqt': plEqTemp,
        'st_teff': stTeff,
        'st_rad': stRad,
        'st_mass': stMass,
        'st_spectype': stSpecType,
        'st_lum': stLum,
        'pl_refname': plRef,
      };
}

// ─────────────────────── PAGINATED RESPONSE ───────────────────────────────────

class PaginatedExoplanetResponse {
  final List<Exoplanet> planets;
  final bool hasMore;
  final String? lastPlanetName;

  PaginatedExoplanetResponse({
    required this.planets,
    required this.hasMore,
    this.lastPlanetName,
  });
}


class ApiService {
  // ── Singleton boilerplate ──────────────────────────────────────────────────
  ApiService._internal();
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  // ── Shared planet cache (grows as HomePage pages through the list) ─────────
  final List<Exoplanet> _cache = [];
  final Set<String> _cachedNames = {}; // O(1) duplicate guard

  /// Read-only view of the cache for SearchPage local filtering.
  List<Exoplanet> get cachedPlanets => List.unmodifiable(_cache);

  // ── Internal helpers ──────────────────────────────────────────────────────

  static const String _base =
      'https://exoplanetarchive.ipac.caltech.edu/TAP/sync';

  static const String _cols = 'pl_name,hostname,disc_year,discoverymethod,'
      'sy_snum,sy_pnum,sy_dist,'
      'pl_orbper,pl_orbeccen,pl_rade,pl_bmasse,pl_eqt,'
      'st_teff,st_rad,st_mass,st_spectype,st_lum,pl_refname';

  Future<List<Exoplanet>> _fetch(String adql, int limit) async {
    final url =
        '$_base?query=${Uri.encodeComponent(adql)}&format=json&MAXREC=$limit';
    final response =
        await http.get(Uri.parse(url)).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('API ${response.statusCode}: ${response.body}');
    }

    final List<dynamic> raw = jsonDecode(response.body) as List<dynamic>;
    return raw
        .map((e) => Exoplanet.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _addToCache(List<Exoplanet> planets) {
    for (final p in planets) {
      if (_cachedNames.add(p.plName)) {
        _cache.add(p);
      }
    }
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Cursor-based page for the HomePage list.
  /// Each returned page is automatically merged into the shared cache.
  Future<PaginatedExoplanetResponse> fetchExoplanets({
    String? afterPlanetName,
    int limit = 50,
  }) async {
    final String where;
    if (afterPlanetName != null && afterPlanetName.isNotEmpty) {
      final escaped = afterPlanetName.replaceAll("'", "''");
      where = "WHERE default_flag=1 AND pl_name>'$escaped'";
    } else {
      where = "WHERE default_flag=1";
    }

    final adql = 'SELECT $_cols FROM ps $where ORDER BY pl_name ASC';
    final planets = await _fetch(adql, limit);

    // Populate the shared cache so SearchPage can reuse this data for free.
    _addToCache(planets);

    return PaginatedExoplanetResponse(
      planets: planets,
      hasMore: planets.length == limit,
      lastPlanetName: planets.isNotEmpty ? planets.last.plName : null,
    );
  }

  List<Exoplanet> searchLocal(String query) {
    if (query.isEmpty) return [];
    final q = query.toLowerCase();
    return _cache.where((p) {
      return p.plName.toLowerCase().contains(q) ||
          p.hostname.toLowerCase().contains(q);
    }).toList();
  }

  /// Server-side ILIKE search — surfaces planets not yet in the local cache.
  Future<List<Exoplanet>> searchRemote(String query, {int limit = 100}) async {
    if (query.isEmpty) return [];

    // Escape for SQL and build a dual-column ILIKE filter.
    final escaped = query.replaceAll("'", "''");
    final adql = "SELECT $_cols FROM ps "
        "WHERE default_flag=1 "
        "AND (pl_name LIKE '%$escaped%' OR hostname LIKE '%$escaped%') "
        "ORDER BY pl_name ASC";

    final planets = await _fetch(adql, limit);

    // Merge server results into the cache (they may include planets the
    // user hasn't scrolled to yet on the home page).
    _addToCache(planets);

    return planets;
  }

  /// Merges local + remote results, deduplicating by planet name.
  /// Local results come first so the UI feels instant.
  List<Exoplanet> mergeResults(List<Exoplanet> local, List<Exoplanet> remote) {
    final seen = <String>{};
    final merged = <Exoplanet>[];
    for (final p in [...local, ...remote]) {
      if (seen.add(p.plName)) merged.add(p);
    }
    return merged;
  }
}
