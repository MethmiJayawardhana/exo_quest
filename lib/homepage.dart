import 'package:flutter/material.dart';
import 'exoplanetapi.dart';
import 'searchapp.dart';
import 'drawer.dart';
import 'planetcard.dart';
import 'favoritesmanager.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _api = ApiService();
  final FavoritesManager _favMgr = FavoritesManager();
  final ScrollController _scroll = ScrollController();

  List<Exoplanet> _planets = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;

  /// Cursor for pagination — the pl_name of the last planet we received.
  /// Passed to the next API call so it returns the next page, never repeating.
  String? _lastPlanetName;

  static const int _pageSize = 50;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _favMgr.addListener(_onFavsChanged);

    // Load favourites for this user then fetch first page of planets.
    _bootstrap();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _favMgr.removeListener(_onFavsChanged);
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _onFavsChanged() {
    if (mounted) setState(() {});
  }

  /// Ensure favourites are loaded before we show the list (so heart icons
  /// reflect the correct state immediately).
  Future<void> _bootstrap() async {
    await _favMgr.loadFavorites();
    await _loadInitial();
  }

  // ── Scroll listener — triggers load-more ─────────────────────────────────

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final remaining =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    if (remaining < 300 && !_isLoadingMore && _hasMore && !_isLoading) {
      _loadMore();
    }
  }

  // ── Data loading ──────────────────────────────────────────────────────────

  Future<void> _loadInitial() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _planets = [];
      _hasMore = true;
      _lastPlanetName = null; // reset cursor
    });

    try {
      final resp = await _api.fetchExoplanets(
        afterPlanetName: null, // first page
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _planets = resp.planets;
        _hasMore = resp.hasMore;
        _lastPlanetName = resp.lastPlanetName; // save cursor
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
      final resp = await _api.fetchExoplanets(
        afterPlanetName: _lastPlanetName, // ← cursor advances the page
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _planets.addAll(resp.planets);
        _hasMore = resp.hasMore;
        _lastPlanetName = resp.lastPlanetName; // advance cursor
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load more planets: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      // ── No floatingActionButton ──────────────────────────────────────────
      appBar: AppBar(
        title: const Center(child: Text('ExoQuest')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchPage()),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    // ── Initial loading ────────────────────────────────────────────────────
    if (_isLoading && _planets.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading exoplanets…'),
          ],
        ),
      );
    }

    // ── Error state ────────────────────────────────────────────────────────
    if (_error != null && _planets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Error loading data\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadInitial,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    // ── Empty state ────────────────────────────────────────────────────────
    if (_planets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.public_off, color: Colors.grey, size: 60),
            const SizedBox(height: 16),
            const Text('No planets found', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadInitial,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    // ── Planet list with lazy loading ──────────────────────────────────────
    //
    // itemCount = planets + 1 footer slot (spinner or "all loaded").
    // ListView.builder only constructs widgets that are on-screen, so
    // this IS true lazy loading — no off-screen widgets are built.
    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.builder(
        controller: _scroll,
        itemCount: _planets.length + 1,
        itemBuilder: (ctx, idx) {
          // Footer
          if (idx == _planets.length) {
            if (_isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (!_hasMore) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'All ${_planets.length} planets loaded ✓',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              );
            }
            // Still has more but scroll hasn't triggered yet — spacer.
            return const SizedBox(height: 60);
          }

          // Planet card — built lazily as it scrolls into view.
          return MyContainer(planet: _planets[idx]);
        },
      ),
    );
  }
}
