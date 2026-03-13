import 'dart:async';
import 'package:flutter/material.dart';
import 'exoplanetapi.dart';
import 'moredetailspage.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  // Singleton — the same instance HomePage uses, so we share the cache.
  final ApiService _api = ApiService();
  final TextEditingController _controller = TextEditingController();

  List<Exoplanet> _results = [];
  bool _isSearching = false; // true while remote call is in flight
  String? _error;
  String _lastQuery = '';
  Timer? _debounce;

  // ── Input handling ─────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final query = _controller.text.trim();

    if (query.isEmpty) {
      _debounce?.cancel();
      if (mounted) {
        setState(() {
          _results = [];
          _isSearching = false;
          _error = null;
          _lastQuery = '';
        });
      }
      return;
    }

    if (query == _lastQuery) return;

    // ── Phase 1: Local filter — instant, no network ────────────────────────
    // Show whatever is already in the cache before we even start the timer.
    final localHits = _api.searchLocal(query);
    if (mounted) {
      setState(() {
        _results = localHits;
        _isSearching = true; // still waiting for server to confirm/expand
        _error = null;
        _lastQuery = query;
      });
    }

    // ── Phase 2: Remote search — debounced 400 ms ─────────────────────────
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _runRemoteSearch(query),
    );
  }

  Future<void> _runRemoteSearch(String query) async {
    if (!mounted) return;

    try {
      final remote = await _api.searchRemote(query, limit: 100);
      if (!mounted) return;

      // Discard stale results if user typed again while the request was flying.
      if (_controller.text.trim() != query) return;

      // Merge remote results with any local hits already shown.
      final local = _api.searchLocal(query); // re-run to get freshest cache
      final merged = _api.mergeResults(local, remote);

      setState(() {
        _results = merged;
        _isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;
      // If the remote call fails we still have local results — don't wipe them.
      setState(() {
        _error = e.toString();
        _isSearching = false;
      });
    }
  }

  void _clearSearch() {
    _debounce?.cancel();
    _controller.clear();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Search bar ─────────────────────────────────────────────────
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: SearchBar(
                controller: _controller,
                hintText: 'Search planet or host star…',
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                trailing: [
                  if (_controller.text.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(Icons.search),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _clearSearch,
                    ),
                ],
                elevation: WidgetStateProperty.all(0),
                backgroundColor:
                    WidgetStateProperty.all(const Color(0xFFF1F3F8)),
                shape: WidgetStateProperty.all(
                  RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 12)),
              ),
            ),

            // ── Thin progress line — only shown while remote is in flight ──
            if (_isSearching)
              const LinearProgressIndicator(
                minHeight: 2,
                color: Color(0xFF6C63FF),
                backgroundColor: Colors.transparent,
              ),

            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final query = _controller.text.trim();

    // Empty box → prompt
    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.travel_explore, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Search across 5 000+ exoplanets',
              style: TextStyle(fontSize: 16, color: Colors.grey[500]),
            ),
            const SizedBox(height: 6),
            Text(
              "Try 'Kepler', 'UMI' or a host star name",
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
            ),
          ],
        ),
      );
    }

    // Still loading remote AND nothing in cache yet → full-screen spinner.
    if (_isSearching && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Error state — but show whatever local results we have underneath.
    if (_error != null && _results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Search failed',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(
                'Could not reach the NASA database.\n'
                'Showing cached results only.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _runRemoteSearch(query),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // No results at all
    if (_results.isEmpty && !_isSearching) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No planets found for "$query"',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(
              'Try a different name or host star',
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
            ),
          ],
        ),
      );
    }

    // ── Results list ────────────────────────────────────────────────────────
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Text(
                '${_results.length} result${_results.length == 1 ? '' : 's'} for "$query"',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
              // Small "loading more" chip while remote is still running
              if (_isSearching) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                      strokeWidth: 1.5, color: Color(0xFF6C63FF)),
                ),
                const SizedBox(width: 4),
                Text('searching…',
                    style: TextStyle(fontSize: 12, color: Colors.grey[400])),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _results.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 16, endIndent: 16),
            itemBuilder: (context, index) {
              final planet = _results[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF6C63FF).withOpacity(0.1),
                  child: const Icon(Icons.public,
                      color: Color(0xFF6C63FF), size: 20),
                ),
                title: Text(
                  planet.plName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Host: ${planet.hostname}  •  '
                  '${planet.discYear != null ? "Disc. ${planet.discYear}" : "Year unknown"}  •  '
                  '${planet.discoveryMethod}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                trailing: planet.plRade != null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${planet.plRade!.toStringAsFixed(2)} R⊕',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6C63FF),
                            ),
                          ),
                          Text(
                            'radius',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[400]),
                          ),
                        ],
                      )
                    : null,
                // ← Same MoreDetailPage as HomePage — no duplication
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MoreDetailPage(planet: planet),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
