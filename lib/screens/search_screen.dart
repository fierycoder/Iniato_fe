import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/design_system.dart';
import '../services/places_storage.dart';
import '../widgets/iniato_components.dart';
import 'route_match_screen.dart';

/// Destination search with Mapbox Geocoding autocomplete & saved places.
class SearchScreen extends StatefulWidget {
  final double? currentLat;
  final double? currentLng;
  final String? initialDestQuery;
  final String? saveAsSlot;

  const SearchScreen({
    super.key,
    this.currentLat,
    this.currentLng,
    this.initialDestQuery,
    this.saveAsSlot,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _pickupController = TextEditingController();
  final _destController = TextEditingController();
  bool _isSearching = false;
  List<_GeoResult> _searchResults = [];
  List<SavedPlace> _recentPlaces = [];
  bool _editingPickup = false;
  Timer? _debounceTimer;
  int _searchSeq = 0;
  final Map<String, List<_GeoResult>> _queryCache = {};

  double? _pickupLat, _pickupLng;
  double? _destLat, _destLng;
  String _pickupName = 'Current location';
  String _destName = '';

  @override
  void initState() {
    super.initState();
    _pickupLat = widget.currentLat;
    _pickupLng = widget.currentLng;
    _pickupController.text = 'Current location';
    if (widget.initialDestQuery != null &&
        widget.initialDestQuery!.isNotEmpty) {
      _destController.text = widget.initialDestQuery!;
      _searchPlaces(widget.initialDestQuery!);
    }
    _loadRecent();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _pickupController.dispose();
    _destController.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final recent = await PlacesStorage.getRecentPlaces();
    if (mounted) {
      setState(() => _recentPlaces = recent);
    }
  }

  void _searchPlaces(String query) {
    _debounceTimer?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    final cacheKey = trimmed.toLowerCase();
    final cached = _queryCache[cacheKey];
    if (cached != null) {
      setState(() {
        _searchResults = cached;
        _isSearching = false;
      });
      return;
    }

    final seq = ++_searchSeq;
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _executeSearchPlaces(trimmed, cacheKey, seq);
    });
  }

  Future<void> _executeSearchPlaces(
    String query,
    String cacheKey,
    int seq,
  ) async {
    if (!mounted) return;
    setState(() => _isSearching = true);

    try {
      final locationBias = (widget.currentLng != null &&
              widget.currentLat != null)
          ? '&location=${widget.currentLat},${widget.currentLng}&radius=50000'
          : '';
      final placesUrl =
          '${ApiConfig.googlePlacesAutocompleteBase}?input=${Uri.encodeComponent(query)}'
          '&components=country:in$locationBias&key=${ApiConfig.googleMapsApiKey}';
      final response = await http.get(Uri.parse(placesUrl));
      List<_GeoResult> results = [];

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final predictions = data['predictions'] as List<dynamic>? ?? [];
        results = predictions.map((p) {
          final sf = p['structured_formatting'] as Map<String, dynamic>?;
          return _GeoResult(
            name: (sf?['main_text'] as String?) ??
                (p['description'] as String? ?? ''),
            fullAddress: p['description'] as String? ?? '',
            placeId: p['place_id'] as String?,
          );
        }).toList();
      }

      // Fallback to Google Geocoding API if Places Autocomplete returns nothing
      if (results.isEmpty) {
        final geoUrl =
            '${ApiConfig.googleGeocodingBase}?address=${Uri.encodeComponent(query)}'
            '&components=country:IN&key=${ApiConfig.googleMapsApiKey}';
        final geoResp = await http.get(Uri.parse(geoUrl));
        if (geoResp.statusCode == 200) {
          final geoData = jsonDecode(geoResp.body) as Map<String, dynamic>;
          final geoList = geoData['results'] as List<dynamic>? ?? [];
          results = geoList.take(6).map((r) {
            final loc = r['geometry']['location'] as Map<String, dynamic>;
            final addr = r['formatted_address'] as String? ?? '';
            return _GeoResult(
              name: addr.split(',').first.trim(),
              fullAddress: addr,
              lat: (loc['lat'] as num).toDouble(),
              lng: (loc['lng'] as num).toDouble(),
            );
          }).toList();
        }
      }

      if (!mounted || seq != _searchSeq) return;
      if (_queryCache.length > 30) _queryCache.clear();
      _queryCache[cacheKey] = results;
      setState(() => _searchResults = results);
    } catch (_) {}
    if (mounted && seq == _searchSeq) setState(() => _isSearching = false);
  }

  Future<void> _selectResult(_GeoResult result) async {
    double? lat = result.lat;
    double? lng = result.lng;

    // Resolve coordinates from Place Details if selected from Autocomplete
    if ((lat == null || lng == null) && result.placeId != null) {
      setState(() => _isSearching = true);
      try {
        final detailsUrl =
            '${ApiConfig.googlePlaceDetailsBase}?place_id=${result.placeId}'
            '&fields=geometry&key=${ApiConfig.googleMapsApiKey}';
        final resp = await http.get(Uri.parse(detailsUrl));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final loc =
              data['result']?['geometry']?['location'] as Map<String, dynamic>?;
          if (loc != null) {
            lat = (loc['lat'] as num).toDouble();
            lng = (loc['lng'] as num).toDouble();
          }
        }
      } catch (_) {}
      if (mounted) setState(() => _isSearching = false);
    }

    if (lat == null || lng == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get coordinates for place')),
        );
      }
      return;
    }

    if (widget.saveAsSlot != null) {
      await PlacesStorage.setSavedPlace(
        widget.saveAsSlot!,
        SavedPlace(
          name: result.name,
          address: result.fullAddress,
          lat: lat,
          lng: lng,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "${result.name}" as ${widget.saveAsSlot}'),
        ),
      );
      Navigator.pop(context);
      return;
    }

    if (_editingPickup) {
      setState(() {
        _pickupLat = lat;
        _pickupLng = lng;
        _pickupName = result.name;
        _pickupController.text = result.name;
      });
    } else {
      setState(() {
        _destLat = lat;
        _destLng = lng;
        _destName = result.name;
        _destController.text = result.name;
      });
      await PlacesStorage.addRecentPlace(
        SavedPlace(
          name: result.name,
          address: result.fullAddress,
          lat: lat,
          lng: lng,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _searchResults = []);
    FocusScope.of(context).unfocus();

    if (_pickupLat != null &&
        _pickupLng != null &&
        _destLat != null &&
        _destLng != null &&
        _destName.isNotEmpty) {
      _navigateToMatching();
    }
  }

  void _navigateToMatching() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouteMatchScreen(
          pickupLat: _pickupLat!,
          pickupLng: _pickupLng!,
          destLat: _destLat!,
          destLng: _destLng!,
          pickupName: _pickupName,
          destName: _destName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.saveAsSlot != null
        ? 'Set ${widget.saveAsSlot} address'
        : 'Set your route';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header + route input card
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  bottom: BorderSide(color: IniatoColors.border, width: 1),
                ),
                boxShadow: IniatoShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: IniatoColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(title, style: IniatoTypography.sectionHeading),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: IniatoColors.lightMint,
                      borderRadius: BorderRadius.circular(IniatoRadius.card),
                    ),
                    child: Row(
                      children: [
                        if (widget.saveAsSlot == null) ...[
                          const IniatoRouteIndicator(
                              lineHeight: 34, nodeSize: 13),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            children: [
                              if (widget.saveAsSlot == null) ...[
                                _buildInputField(
                                  controller: _pickupController,
                                  hint: 'Pickup location',
                                  onTap: () =>
                                      setState(() => _editingPickup = true),
                                  onChanged: (v) {
                                    _editingPickup = true;
                                    _searchPlaces(v);
                                  },
                                  onClear: () {
                                    _pickupController.clear();
                                    setState(() => _searchResults = []);
                                  },
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(
                                    height: 1,
                                    color: IniatoColors.border,
                                  ),
                                ),
                              ],
                              _buildInputField(
                                controller: _destController,
                                hint: widget.saveAsSlot != null
                                    ? 'Search address to save'
                                    : 'Where are you going?',
                                autofocus: true,
                                onTap: () =>
                                    setState(() => _editingPickup = false),
                                onChanged: (v) {
                                  _editingPickup = false;
                                  _searchPlaces(v);
                                },
                                onClear: () {
                                  _destController.clear();
                                  setState(() => _searchResults = []);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Results or Recent
            Expanded(
              child: _isSearching
                  ? const Center(
                      child: IniatoLoadingIndicator(
                        message: 'Searching places...',
                      ),
                    )
                  : _searchResults.isNotEmpty
                      ? _buildSearchResults()
                      : _buildRecentSearches(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hint,
    required VoidCallback onTap,
    required ValueChanged<String> onChanged,
    required VoidCallback onClear,
    bool autofocus = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            onTap: onTap,
            onChanged: onChanged,
            style: IniatoTypography.body,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: IniatoTypography.secondary,
              isDense: true,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          GestureDetector(
            onTap: onClear,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: IniatoColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: _searchResults.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: IniatoColors.border),
      itemBuilder: (context, index) {
        final r = _searchResults[index];
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          leading: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: IniatoColors.softMint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_outlined,
              color: IniatoColors.primaryGreen,
              size: 20,
            ),
          ),
          title: Text(
            r.name,
            style: IniatoTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            r.fullAddress,
            style: IniatoTypography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(
            Icons.north_west_rounded,
            size: 18,
            color: IniatoColors.textSecondary,
          ),
          onTap: () => _selectResult(r),
        );
      },
    );
  }

  Widget _buildRecentSearches() {
    if (_recentPlaces.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_rounded,
                size: 48,
                color: IniatoColors.border,
              ),
              SizedBox(height: 12),
              Text(
                'Type at least 3 letters to search',
                style: IniatoTypography.secondary,
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Recent destinations',
          style: IniatoTypography.sectionHeading,
        ),
        const SizedBox(height: 8),
        ..._recentPlaces.map(
          (p) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(
              Icons.history_rounded,
              color: IniatoColors.brandOrange,
            ),
            title: Text(p.name, style: IniatoTypography.body),
            trailing: const Icon(
              Icons.chevron_right_rounded,
              color: IniatoColors.textSecondary,
            ),
            onTap: () {
              if (p.lat != 0.0 && p.lng != 0.0 && widget.saveAsSlot == null) {
                _selectResult(
                  _GeoResult(
                    name: p.name,
                    fullAddress: p.address,
                    lat: p.lat,
                    lng: p.lng,
                  ),
                );
              } else {
                _destController.text = p.name;
                _searchPlaces(p.name);
              }
            },
          ),
        ),
      ],
    );
  }
}

class _GeoResult {
  final String name;
  final String fullAddress;
  final double? lat;
  final double? lng;
  final String? placeId;

  _GeoResult({
    required this.name,
    required this.fullAddress,
    this.lat,
    this.lng,
    this.placeId,
  });
}
