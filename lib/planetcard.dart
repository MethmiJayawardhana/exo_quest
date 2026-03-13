import 'package:flutter/material.dart';
import 'exoplanetapi.dart';
import 'moredetailspage.dart';
import 'favoritesmanager.dart';

// ---------------- PLANET CARD ----------------
class MyContainer extends StatefulWidget {
  final Exoplanet planet;
  final VoidCallback? onFavoriteChanged;

  const MyContainer({
    super.key,
    required this.planet,
    this.onFavoriteChanged,
  });

  @override
  State<MyContainer> createState() => _MyContainerState();
}

class _MyContainerState extends State<MyContainer> {
  final FavoritesManager _favoritesManager = FavoritesManager();
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Listen to global favorites changes
    _favoritesManager.addListener(_onFavoritesChanged);
  }

  @override
  void dispose() {
    _favoritesManager.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    // Rebuild when favorites change globally
    if (mounted) {
      setState(() {});
    }
  }

  // Toggle favorite status
  Future<void> _toggleFavorite() async {
    if (_isProcessing || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final newStatus = await _favoritesManager.toggleFavorite(widget.planet);

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      // Show a snackbar
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus
                  ? '${widget.planet.plName} added to favorites'
                  : '${widget.planet.plName} removed from favorites',
            ),
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'UNDO',
              onPressed: () {
                // Undo the action
                _toggleFavorite();
              },
            ),
          ),
        );
      }

      // Notify parent widget (favorites page) to refresh
      widget.onFavoriteChanged?.call();
    } catch (e) {
      // Handle error gracefully
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error updating favorites. Please try again.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      debugPrint('Error toggling favorite: $e');
    }
  }

  // Truncate long names for display
  String getTruncatedName(String name, [int maxLen = 10]) {
    if (name.length <= maxLen) return name;
    return '${name.substring(0, maxLen)}...';
  }

  @override
  Widget build(BuildContext context) {
    // Get current favorite status from manager
    final isFavorite = _favoritesManager.isFavorite(widget.planet.plName);

    return SafeArea(
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MoreDetailPage(planet: widget.planet),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.all(10.0),
          height: 100.0,
          child: Stack(
            children: [
              const Positioned.fill(child: LinearGradientWidget()),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15.0,
                  vertical: 5.0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: widget.planet.plName,
                      child: Text(
                        'Planet Name : ${getTruncatedName(widget.planet.plName)}',
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: widget.planet.hostname,
                      child: Text(
                        'Host star : ${getTruncatedName(widget.planet.hostname)}',
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 16,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        'Year : ${widget.planet.discYear ?? "Unknown"}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 20.0, top: 10.0),
                  child: _isProcessing
                      ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : IconButton(
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.white,
                            size: 28,
                          ),
                          onPressed: _toggleFavorite,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- GRADIENT ----------------
class LinearGradientWidget extends StatelessWidget {
  const LinearGradientWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 79,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(10.0)),
        gradient: LinearGradient(
          colors: [Color.fromARGB(85, 107, 99, 255), Color(0xFF5c50e6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
