import 'package:flutter/foundation.dart';
import '../../../data/repositories/exoplanet_repository.dart';
import '../../../data/services/favorites_manager.dart';

/// Manages pagination state and data fetching for [HomePage].
class HomeController extends ChangeNotifier {
  final ExoplanetRepository _repo;
  final FavoritesManager _favMgr;

  HomeController({
    ExoplanetRepository? repo,
    FavoritesManager? favMgr,
  })  : _repo   = repo   ?? ExoplanetRepository(),
        _favMgr = favMgr ?? FavoritesManager();

  List<Exoplanet> planets      = [];
  bool isLoading               = false;
  bool isLoadingMore           = false;
  bool hasMore                 = true;
  String? error;
  String? _lastPlanetName;

  static const int _pageSize = 50;

  FavoritesManager get favMgr => _favMgr;

  Future<void> bootstrap() async {
    await _favMgr.loadFavorites();
    await loadInitial();
  }

  Future<void> loadInitial() async {
    isLoading       = true;
    error           = null;
    planets         = [];
    hasMore         = true;
    _lastPlanetName = null;
    notifyListeners();

    try {
      final resp = await _repo.fetchPage(afterPlanetName: null, limit: _pageSize);
      planets         = resp.planets;
      hasMore         = resp.hasMore;
      _lastPlanetName = resp.lastPlanetName;
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore || !hasMore) return;
    isLoadingMore = true;
    notifyListeners();

    try {
      final resp = await _repo.fetchPage(afterPlanetName: _lastPlanetName, limit: _pageSize);
      planets.addAll(resp.planets);
      hasMore         = resp.hasMore;
      _lastPlanetName = resp.lastPlanetName;
    } finally {
      isLoadingMore = false;
      notifyListeners();
    }
  }
}
