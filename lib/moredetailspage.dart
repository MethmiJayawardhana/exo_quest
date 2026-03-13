import 'package:flutter/material.dart';
import 'exoplanetapi.dart';
import 'favoritesmanager.dart';

class MoreDetailPage extends StatefulWidget {
  final Exoplanet planet;
  const MoreDetailPage({super.key, required this.planet});

  @override
  State<MoreDetailPage> createState() => _MoreDetailPageState();
}

class _MoreDetailPageState extends State<MoreDetailPage> {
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
    } catch (e) {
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

  // Helper to strip HTML tags from the reference string
  String _stripHtml(String? htmlString) {
    if (htmlString == null) return "No reference available";
    return htmlString.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '');
  }

  // Helper to format values with N/A for nulls
  String _formatValue(dynamic value, {String suffix = '', int decimals = 2}) {
    if (value == null) return "N/A";
    if (value is double) {
      return "${value.toStringAsFixed(decimals)}$suffix";
    }
    return "$value$suffix";
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = _favoritesManager.isFavorite(widget.planet.plName);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title:
            const Text("Planet Details", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          // Favorite button in app bar
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _isProcessing
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.purple,
                      ),
                    ),
                  )
                : IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.grey[700],
                      size: 28,
                    ),
                    onPressed: _toggleFavorite,
                    tooltip: isFavorite
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // --- TOP GRADIENT CARD ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: const LinearGradient(
                  colors: [
                    Color.fromARGB(255, 155, 147, 228),
                    Color.fromARGB(255, 74, 67, 196)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(widget.planet.plName,
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("Host Star: ${widget.planet.hostname}",
                      style:
                          const TextStyle(fontSize: 18, color: Colors.white70)),
                  const SizedBox(height: 4),
                  Text(
                      "Discovered: ${_formatValue(widget.planet.discYear, suffix: '')}",
                      style: const TextStyle(color: Colors.white)),
                  Text("Method: ${widget.planet.discoveryMethod}",
                      style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // --- PLANET PROPERTIES ---
            _buildInfoCard("Planet Properties", {
              "Radius": _formatValue(widget.planet.plRade,
                  suffix: " R⊕", decimals: 2),
              "Mass": _formatValue(widget.planet.plMass,
                  suffix: " M⊕", decimals: 2),
              "Orbital Period": _formatValue(widget.planet.plOrbper,
                  suffix: " days", decimals: 2),
              "Eccentricity":
                  _formatValue(widget.planet.plEccen, suffix: "", decimals: 3),
              "Eq. Temperature": _formatValue(widget.planet.plEqTemp,
                  suffix: " K", decimals: 1),
            }),
            const SizedBox(height: 20),

            // --- SYSTEM INFO ---
            _buildInfoCard("System Information", {
              "Number of Stars":
                  _formatValue(widget.planet.sySnum, suffix: "", decimals: 0),
              "Number of Planets":
                  _formatValue(widget.planet.syPnum, suffix: "", decimals: 0),
              "Distance from Earth": _formatValue(widget.planet.syDist,
                  suffix: " parsecs", decimals: 2),
            }),
            const SizedBox(height: 20),

            // --- STELLAR PROPERTIES ---
            _buildInfoCard("Host Star Properties", {
              "Temperature":
                  _formatValue(widget.planet.stTeff, suffix: " K", decimals: 0),
              "Radius":
                  _formatValue(widget.planet.stRad, suffix: " R☉", decimals: 2),
              "Mass": _formatValue(widget.planet.stMass,
                  suffix: " M☉", decimals: 2),
              "Spectral Type": widget.planet.stSpecType ?? "N/A",
              "Luminosity":
                  _formatValue(widget.planet.stLum, suffix: " L☉", decimals: 2),
            }),
            const SizedBox(height: 25),

            // --- REFERENCES CARD ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: const Color(0xFFF1F0FF),
                border:
                    Border.all(color: const Color(0xFF6B63FF).withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.article, size: 20, color: Color(0xFF6B63FF)),
                      SizedBox(width: 8),
                      Text("Reference Source",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const Divider(),
                  Text(_stripHtml(widget.planet.plRef),
                      style: const TextStyle(
                          fontSize: 14, fontStyle: FontStyle.italic)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // --- LEGEND ---
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Colors.grey[100],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Legend:",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey[700])),
                  const SizedBox(height: 4),
                  Text("R⊕ = Earth Radii  •  M⊕ = Earth Masses",
                      style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                  Text(
                      "R☉ = Solar Radii  •  M☉ = Solar Masses  •  L☉ = Solar Luminosity",
                      style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, Map<String, String> properties) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: const Color(0xFFF8F7FF),
        border: Border.all(color: const Color(0xFF6B63FF).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Divider(),
          ...properties.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      entry.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}
