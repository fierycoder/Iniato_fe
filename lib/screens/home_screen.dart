import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../config/design_system.dart';
import '../config/map_style.dart';
import '../models/ride.dart';
import '../models/route_model.dart';
import '../services/location_service.dart';
import '../services/places_storage.dart';
import '../services/ride_service.dart';
import '../widgets/iniato_components.dart';
import 'active_ride_screen.dart';
import 'route_match_screen.dart';
import 'search_screen.dart';

/// Passenger Home Screen — Concept C map-first layout with organic bottom sheet.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GoogleMapController? _mapController;
  final LocationService _locationService = LocationService();
  List<RouteModel> _nearbyRoutes = [];
  List<SavedPlace> _recentPlaces = [];
  SavedPlace? _homePlace;
  SavedPlace? _workPlace;
  SavedPlace? _savedPlace;
  gl.Position? _currentPosition;
  Ride? _activeRide;
  bool _hasCentered = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
    _checkActiveRide();
    _loadLocalPlaces();
  }

  Future<void> _loadLocalPlaces() async {
    final recent = await PlacesStorage.getRecentPlaces();
    final home = await PlacesStorage.getSavedPlace('home');
    final work = await PlacesStorage.getSavedPlace('work');
    final saved = await PlacesStorage.getSavedPlace('saved');
    if (mounted) {
      setState(() {
        _recentPlaces = recent;
        _homePlace = home;
        _workPlace = work;
        _savedPlace = saved;
      });
    }
  }

  Future<void> _initLocation() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null && mounted) {
      setState(() => _currentPosition = position);
      _centerOnUser();
      _loadNearbyRoutes(position.latitude, position.longitude);
    }
    _locationService.startTracking(
      onPosition: (pos) {
        if (mounted) setState(() => _currentPosition = pos);
      },
    );
  }

  Future<void> _checkActiveRide() async {
    try {
      final rides = await RideService.getMyRides();
      final active = rides.where((r) => r.isActive).toList();
      if (mounted) {
        setState(() => _activeRide = active.isNotEmpty ? active.first : null);
      }
    } catch (_) {}
  }

  Future<void> _loadNearbyRoutes(double lat, double lng) async {
    try {
      final routes = await RideService.getNearbyRoutes(lat, lng);
      if (mounted) setState(() => _nearbyRoutes = routes);
    } catch (_) {}
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_currentPosition != null && !_hasCentered) {
      _centerOnUser();
    }
  }

  void _centerOnUser() {
    if (_currentPosition != null && _mapController != null) {
      _hasCentered = true;
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          15.0,
        ),
      );
    }
  }

  Future<void> _openSearch({String? initialQuery, String? saveAsSlot}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(
          currentLat: _currentPosition?.latitude,
          currentLng: _currentPosition?.longitude,
          initialDestQuery: initialQuery,
          saveAsSlot: saveAsSlot,
        ),
      ),
    );
    _loadLocalPlaces();
  }

  void _handleSavedPlaceTap(String slot, SavedPlace? place) {
    if (place != null && place.lat != 0.0 && _currentPosition != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RouteMatchScreen(
            pickupLat: _currentPosition!.latitude,
            pickupLng: _currentPosition!.longitude,
            destLat: place.lat,
            destLng: place.lng,
            pickupName: 'Current location',
            destName: place.name,
          ),
        ),
      );
    } else {
      _openSearch(saveAsSlot: slot);
    }
  }

  void _handleRecentTap(SavedPlace place) {
    if (place.lat != 0.0 && place.lng != 0.0 && _currentPosition != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RouteMatchScreen(
            pickupLat: _currentPosition!.latitude,
            pickupLng: _currentPosition!.longitude,
            destLat: place.lat,
            destLng: place.lng,
            pickupName: 'Current location',
            destName: place.name,
          ),
        ),
      );
    } else {
      _openSearch(initialQuery: place.name);
    }
  }

  @override
  void dispose() {
    _locationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: IniatoColors.background,
      body: Stack(
        children: [
          // ─── Map Layer (top 50% visible above initial sheet) ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: screenHeight * 0.56,
            child: kIsWeb
                ? IniatoOrganicMapFallback(
                    showUserMarker: true,
                    autoCount: _nearbyRoutes.isEmpty
                        ? 3
                        : _nearbyRoutes.length.clamp(1, 3),
                  )
                : GoogleMap(
                    style: iniatoGoogleMapStyle,
                    initialCameraPosition: CameraPosition(
                      target: _currentPosition != null
                          ? LatLng(
                              _currentPosition!.latitude,
                              _currentPosition!.longitude,
                            )
                          : const LatLng(12.3051, 76.6551),
                      zoom: 14.5,
                    ),
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    markers: _nearbyRoutes
                        .where((r) => r.originLat != 0.0 && r.originLng != 0.0)
                        .map(
                          (r) => Marker(
                            markerId: MarkerId('route_${r.routeId}'),
                            position: LatLng(r.originLat, r.originLng),
                            infoWindow: InfoWindow(
                              title: 'Shared Auto · ${r.availableSeats} seats',
                            ),
                            icon: BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueAzure,
                            ),
                          ),
                        )
                        .toSet(),
                    onMapCreated: _onMapCreated,
                  ),
          ),

          // ─── Floating Official Logo (Top-Left) ───
          Positioned(
            top: topPad + 12,
            left: 16,
            child: const IniatoLogo(height: 44, floatingCard: true),
          ),

          // ─── Active Ride Resume Pill ───
          if (_activeRide != null)
            Positioned(
              top: topPad + 14,
              right: 16,
              left: 112,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActiveRideScreen(
                        ride: _activeRide!,
                        pickupName: _activeRide!.passengerPickup.isNotEmpty
                            ? _activeRide!.passengerPickup
                            : _activeRide!.pickupLocation,
                        destName: _activeRide!.passengerDest.isNotEmpty
                            ? _activeRide!.passengerDest
                            : _activeRide!.destination,
                      ),
                    ),
                  ).then((_) => _checkActiveRide());
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: IniatoColors.primaryGreen,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: IniatoShadows.floating,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.electric_rickshaw_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ride in progress • Tap to open',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: IniatoTypography.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ─── Recenter Button ───
          Positioned(
            right: 16,
            bottom: screenHeight * 0.48 + 16,
            child: IniatoMapRecenterButton(onPressed: _centerOnUser),
          ),

          // ─── Draggable White Organic Bottom Sheet ───
          DraggableScrollableSheet(
            initialChildSize: 0.52,
            minChildSize: 0.44,
            maxChildSize: 0.80,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(IniatoRadius.sheet),
                  ),
                  boxShadow: IniatoShadows.sheet,
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: IniatoColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    const Text(
                      'Where are you going?',
                      style: IniatoTypography.screenHeading,
                    ),
                    const SizedBox(height: 16),

                    // Mint search panel with green/orange route nodes
                    IniatoLocationInput(
                      pickupLabel: 'Current location',
                      destinationHint: 'Enter destination',
                      onPickupTap: () => _openSearch(),
                      onDestinationTap: () => _openSearch(),
                      onSubmitTap: () => _openSearch(),
                    ),

                    const SizedBox(height: 16),

                    // Quick Actions: Home, Work, Saved
                    Row(
                      children: [
                        Expanded(
                          child: _QuickActionChip(
                            icon: Icons.home_outlined,
                            label: 'Home',
                            isSaved: _homePlace != null,
                            onTap: () =>
                                _handleSavedPlaceTap('home', _homePlace),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickActionChip(
                            icon: Icons.work_outline_rounded,
                            label: 'Work',
                            isSaved: _workPlace != null,
                            onTap: () =>
                                _handleSavedPlaceTap('work', _workPlace),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuickActionChip(
                            icon: Icons.bookmark_border_rounded,
                            label: 'Saved',
                            isSaved: _savedPlace != null,
                            onTap: () =>
                                _handleSavedPlaceTap('saved', _savedPlace),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Recent Destinations
                    const Text(
                      'Recent destinations',
                      style: IniatoTypography.sectionHeading,
                    ),
                    const SizedBox(height: 8),

                    if (_recentPlaces.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: IniatoColors.softOrange,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history_rounded,
                                color: IniatoColors.brandOrange,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Search a destination to see your recent trips here.',
                                style: IniatoTypography.secondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...List.generate(_recentPlaces.length, (i) {
                        final place = _recentPlaces[i];
                        return Column(
                          children: [
                            InkWell(
                              onTap: () => _handleRecentTap(place),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                  horizontal: 4,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.history_rounded,
                                      color: IniatoColors.brandOrange,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        place.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: IniatoTypography.body,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: IniatoColors.textSecondary,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (i < _recentPlaces.length - 1)
                              const Divider(
                                  height: 1, color: IniatoColors.border),
                          ],
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSaved;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.isSaved,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSaved ? IniatoColors.lightMint : Colors.white,
      borderRadius: BorderRadius.circular(IniatoRadius.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(IniatoRadius.button),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(IniatoRadius.button),
            border: Border.all(
              color: isSaved ? IniatoColors.primaryGreen : IniatoColors.border,
              width: 1.3,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: IniatoColors.primaryGreen),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IniatoTypography.secondary.copyWith(
                    color: IniatoColors.textPrimary,
                    fontWeight: FontWeight.w600,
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
