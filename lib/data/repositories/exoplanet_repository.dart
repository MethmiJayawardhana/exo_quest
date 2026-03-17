import '../../../shared/models/exoplanet_api.dart';

export '../../../shared/models/exoplanet_api.dart' show Exoplanet, PaginatedExoplanetResponse;

/// Thin repository wrapper around [ApiService].
/// Controllers depend on this class, not on ApiService directly,
/// making it easy to swap the data source later (e.g. for tests).
class ExoplanetRepository {
  final ApiService _api = ApiService();

  List<Exoplanet> get cachedPlanets => _api.cachedPlanets;

  Future<PaginatedExoplanetResponse> fetchPage({
    String? afterPlanetName,
    int limit = 50,
  }) =>
      _api.fetchExoplanets(afterPlanetName: afterPlanetName, limit: limit);

  List<Exoplanet> searchLocal(String query) => _api.searchLocal(query);

  Future<List<Exoplanet>> searchRemote(String query, {int limit = 100}) =>
      _api.searchRemote(query, limit: limit);

  List<Exoplanet> mergeResults(List<Exoplanet> local, List<Exoplanet> remote) =>
      _api.mergeResults(local, remote);
}
