/// Place Search Bottom Sheet
/// 
/// A modal bottom sheet for searching places using Google Places API.
/// Displays autocomplete results and allows selection.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/google_places_service.dart';
import '../../domain/entities/location.dart';
import '../providers/location_provider.dart';

/// Provider for GooglePlacesService
final googlePlacesServiceProvider = Provider<GooglePlacesService>((ref) {
  return GooglePlacesService();
});

/// Result from place search
class PlaceSearchResult {
  final Location location;
  final String address;
  final String name;

  const PlaceSearchResult({
    required this.location,
    required this.address,
    required this.name,
  });
}

/// Shows a place search bottom sheet and returns the selected place
Future<PlaceSearchResult?> showPlaceSearchSheet({
  required BuildContext context,
  String? initialQuery,
  String title = 'Buscar dirección',
  String hint = 'Ingresa una dirección...',
}) async {
  return showModalBottomSheet<PlaceSearchResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PlaceSearchSheet(
      initialQuery: initialQuery,
      title: title,
      hint: hint,
    ),
  );
}

class _PlaceSearchSheet extends ConsumerStatefulWidget {
  final String? initialQuery;
  final String title;
  final String hint;

  const _PlaceSearchSheet({
    this.initialQuery,
    required this.title,
    required this.hint,
  });

  @override
  ConsumerState<_PlaceSearchSheet> createState() => _PlaceSearchSheetState();
}

class _PlaceSearchSheetState extends ConsumerState<_PlaceSearchSheet> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  
  List<PlacePrediction> _predictions = [];
  bool _isLoading = false;
  Timer? _debounceTimer;
  
  // Debounce duration for search
  static const _debounceDuration = Duration(milliseconds: 400);

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _searchController.text = widget.initialQuery!;
    }
    
    // Auto focus
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    
    if (query.trim().isEmpty) {
      setState(() {
        _predictions = [];
        _isLoading = false;
      });
      return;
    }
    
    setState(() => _isLoading = true);
    
    _debounceTimer = Timer(_debounceDuration, () {
      _searchPlaces(query);
    });
  }

  Future<void> _searchPlaces(String query) async {
    final placesService = ref.read(googlePlacesServiceProvider);
    final locationState = ref.read(locationProvider);
    
    final predictions = await placesService.autocomplete(
      query: query,
      location: locationState.currentLocation,
    );
    
    if (mounted) {
      setState(() {
        _predictions = predictions;
        _isLoading = false;
      });
    }
  }

  Future<void> _selectPrediction(PlacePrediction prediction) async {
    setState(() => _isLoading = true);
    
    final placesService = ref.read(googlePlacesServiceProvider);
    final details = await placesService.getPlaceDetails(prediction.placeId);
    
    if (mounted && details != null) {
      Navigator.of(context).pop(PlaceSearchResult(
        location: details.location,
        address: details.formattedAddress,
        name: prediction.mainText,
      ));
    } else {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withAlpha(60),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 8),
                Text(
                  widget.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          
          // Search input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withAlpha(100),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _searchController,
                focusNode: _focusNode,
                onChanged: _onSearchChanged,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Results
          Expanded(
            child: _buildResults(theme),
          ),
          
          // Keyboard spacer
          SizedBox(height: bottomInset),
        ],
      ),
    );
  }

  Widget _buildResults(ThemeData theme) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (_searchController.text.isEmpty) {
      return _buildEmptyState(theme);
    }
    
    if (_predictions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: theme.colorScheme.onSurface.withAlpha(100),
            ),
            const SizedBox(height: 16),
            Text(
              'No se encontraron resultados',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withAlpha(150),
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _predictions.length,
      itemBuilder: (context, index) {
        final prediction = _predictions[index];
        return _PredictionTile(
          prediction: prediction,
          onTap: () => _selectPrediction(prediction),
        );
      },
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sugerencias',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          
          // Quick suggestions
          _SuggestionChip(
            icon: Icons.location_on_rounded,
            label: 'Seleccionar en el mapa',
            onTap: () {
              Navigator.of(context).pop(); // Return null to trigger map selection
            },
          ),
        ],
      ),
    );
  }
}

class _PredictionTile extends StatelessWidget {
  final PlacePrediction prediction;
  final VoidCallback onTap;

  const _PredictionTile({
    required this.prediction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withAlpha(100),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIcon(),
                size: 20,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prediction.mainText,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (prediction.secondaryText.isNotEmpty)
                    Text(
                      prediction.secondaryText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(150),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: theme.colorScheme.onSurface.withAlpha(100),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon() {
    final types = prediction.types ?? [];
    
    if (types.contains('restaurant') || types.contains('food')) {
      return Icons.restaurant_rounded;
    }
    if (types.contains('lodging') || types.contains('hotel')) {
      return Icons.hotel_rounded;
    }
    if (types.contains('shopping_mall') || types.contains('store')) {
      return Icons.shopping_bag_rounded;
    }
    if (types.contains('hospital') || types.contains('health')) {
      return Icons.local_hospital_rounded;
    }
    if (types.contains('airport')) {
      return Icons.flight_rounded;
    }
    if (types.contains('transit_station') || types.contains('bus_station')) {
      return Icons.directions_bus_rounded;
    }
    
    return Icons.location_on_rounded;
  }
}

class _SuggestionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SuggestionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline.withAlpha(50)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
