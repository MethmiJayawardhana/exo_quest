import 'package:flutter/material.dart';
import '../../../data/repositories/exoplanet_repository.dart';
import '../../../data/services/favorites_manager.dart';
import '../../../shared/models/exoplanet_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/planet_card.dart';
import '../../search/views/search_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ExoplanetRepository _repo = ExoplanetRepository();
  final FavoritesManager _favMgr = FavoritesManager();
  final ScrollController _scroll = ScrollController();

  List<Exoplanet> _planets = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;
  String? _lastPlanetName;

  static const int _pageSize = 50;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _favMgr.addListener(_onFavsChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _favMgr.removeListener(_onFavsChanged);
    super.dispose();
  }

  void _onFavsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    await _favMgr.loadFavorites();
    await _loadInitial();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    if (remaining < 300 && !_isLoadingMore && _hasMore && !_isLoading)
      _loadMore();
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _planets = [];
      _hasMore = true;
      _lastPlanetName = null;
    });
    try {
      final resp =
          await _repo.fetchPage(afterPlanetName: null, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _planets = resp.planets;
        _hasMore = resp.hasMore;
        _lastPlanetName = resp.lastPlanetName;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (!mounted || _isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final resp = await _repo.fetchPage(
          afterPlanetName: _lastPlanetName, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _planets.addAll(resp.planets);
        _hasMore = resp.hasMore;
        _lastPlanetName = resp.lastPlanetName;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not load more planets: $e'),
          duration: const Duration(seconds: 3)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Center(child: Text('ExoQuest')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchPage())),
            ),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _planets.isEmpty) {
      return const Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Loading exoplanets…')
      ]));
    }
    if (_error != null && _planets.isEmpty) {
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, color: Colors.red, size: 60),
        const SizedBox(height: 16),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Error loading data\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16))),
        const SizedBox(height: 16),
        ElevatedButton.icon(
            onPressed: _loadInitial,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again')),
      ]));
    }
    if (_planets.isEmpty) {
      return Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.public_off, color: Colors.grey, size: 60),
        const SizedBox(height: 16),
        const Text('No planets found', style: TextStyle(fontSize: 18)),
        const SizedBox(height: 16),
        ElevatedButton.icon(
            onPressed: _loadInitial,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh')),
      ]));
    }
    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.builder(
        controller: _scroll,
        itemCount: _planets.length + 1,
        itemBuilder: (ctx, idx) {
          if (idx == _planets.length) {
            if (_isLoadingMore)
              return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()));
            if (!_hasMore)
              return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                      child: Text('All ${_planets.length} planets loaded ✓',
                          style: TextStyle(color: Colors.grey[600]))));
            return const SizedBox(height: 60);
          }
          return PlanetCard(planet: _planets[idx]);
        },
      ),
    );
  }
}
