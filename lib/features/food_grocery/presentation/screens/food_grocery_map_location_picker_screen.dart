import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../data/models/food_grocery_delivery_address.dart';

class FoodGroceryMapLocationPickerScreen extends StatefulWidget {
  const FoodGroceryMapLocationPickerScreen({
    this.initialLatitude,
    this.initialLongitude,
    super.key,
  });

  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<FoodGroceryMapLocationPickerScreen> createState() =>
      _FoodGroceryMapLocationPickerScreenState();
}

class _FoodGroceryMapLocationPickerScreenState
    extends State<FoodGroceryMapLocationPickerScreen> {
  final Completer<GoogleMapController> _mapController = Completer();
  final TextEditingController _searchController = TextEditingController();

  late LatLng _center;
  String _addressTitle = 'Move pin to select delivery location';
  String _addressSubtitle = 'Selected location';
  String _street = '';
  String _locality = '';
  String _city = 'Malta';
  String _postalCode = '';
  bool _isMoving = false;
  bool _isSearching = false;
  bool _isMapReady = false;

  @override
  void initState() {
    super.initState();
    _center = LatLng(
      widget.initialLatitude ?? AppConstants.defaultLat,
      widget.initialLongitude ?? AppConstants.defaultLng,
    );
    if (widget.initialLatitude == null || widget.initialLongitude == null) {
      _getCurrentLocation();
    } else {
      _reverseGeocode(_center);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
      final newCenter = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _center = newCenter);
      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(newCenter, 15.5),
      );
      await _reverseGeocode(newCenter);
    } catch (_) {
      // Fallback to default center
    }
  }

  Future<void> _searchDestination(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSearching = true);

    try {
      final locations = await geocoding.locationFromAddress(trimmed);
      if (!mounted) return;

      if (locations.isEmpty) {
        _showMessage('Location not found. Try another search or move the pin.');
        return;
      }

      final loc = locations.first;
      final target = LatLng(loc.latitude, loc.longitude);
      setState(() => _center = target);
      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(target, 15.5),
      );
      await _reverseGeocode(target);
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to find that location. Please move the pin.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSearching = false);
      }
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _onCameraMove(CameraPosition position) {
    _center = position.target;
    if (!_isMoving) {
      setState(() => _isMoving = true);
    }
  }

  void _onCameraIdle() {
    if (!mounted) return;
    setState(() => _isMoving = false);
    _reverseGeocode(_center);
  }

  Future<void> _reverseGeocode(LatLng target) async {
    try {
      final placemarks = await geocoding.placemarkFromCoordinates(
        target.latitude,
        target.longitude,
      );
      if (placemarks.isNotEmpty && mounted) {
        final p = placemarks.first;
        final street = (p.street ?? '').trim();
        final subLocality = (p.subLocality ?? '').trim();
        final locality = (p.locality ?? '').trim();
        final adminArea = (p.administrativeArea ?? '').trim();
        final postalCode = (p.postalCode ?? '').trim();
        final name = (p.name ?? '').trim();

        final resolvedStreet = street.isNotEmpty
            ? street
            : (name.isNotEmpty
                ? name
                : (subLocality.isNotEmpty ? subLocality : locality));
        final resolvedLocality = locality.isNotEmpty
            ? locality
            : (subLocality.isNotEmpty ? subLocality : adminArea);
        final resolvedCity =
            locality.isNotEmpty ? locality : (adminArea.isNotEmpty ? adminArea : 'Malta');

        final titleParts = <String>[
          if (resolvedStreet.isNotEmpty) resolvedStreet,
          if (resolvedLocality.isNotEmpty && resolvedLocality != resolvedStreet)
            resolvedLocality,
        ];
        final subtitleParts = <String>[
          if (resolvedCity.isNotEmpty) resolvedCity,
          if (postalCode.isNotEmpty) postalCode,
        ];

        setState(() {
          _street = resolvedStreet;
          _locality = resolvedLocality;
          _city = resolvedCity;
          _postalCode = postalCode;
          _addressTitle = titleParts.isNotEmpty
              ? titleParts.join(', ')
              : '${target.latitude.toStringAsFixed(5)}, ${target.longitude.toStringAsFixed(5)}';
          _addressSubtitle = subtitleParts.isNotEmpty
              ? subtitleParts.join(', ')
              : 'Selected location';
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _addressTitle =
            '${target.latitude.toStringAsFixed(5)}, ${target.longitude.toStringAsFixed(5)}';
        _addressSubtitle = 'Selected location';
      });
    }
  }

  void _confirmLocation() {
    final street = _street.isNotEmpty ? _street : _addressTitle;
    final locality = _locality.isNotEmpty ? _locality : _city;

    final picked = FoodGroceryDeliveryAddress(
      id: 'picked-${DateTime.now().millisecondsSinceEpoch}',
      label: 'Home',
      recipientName: '',
      phoneNumber: '',
      addressLine: street,
      locality: locality,
      city: _city,
      postalCode: _postalCode,
      latitude: _center.latitude,
      longitude: _center.longitude,
    );

    Navigator.of(context).pop(picked);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.cardDark : Colors.white;
    final primaryText =
        isDark ? AppColors.textPrimary : AppColors.textPrimaryLight;
    final secondaryText =
        isDark ? AppColors.textSecondary : AppColors.textSecondaryLight;

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _center,
              zoom: 15.0,
            ),
            onMapCreated: (controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
              }
              if (mounted) {
                setState(() => _isMapReady = true);
              }
            },
            onCameraMove: _onCameraMove,
            onCameraIdle: _onCameraIdle,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
          ),

          if (!_isMapReady)
            const ColoredBox(
              color: Colors.black26,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primaryGold),
              ),
            ),

          // Center pin
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: AnimatedScale(
                scale: _isMoving ? 1.18 : 1.0,
                duration: const Duration(milliseconds: 160),
                child: const Icon(
                  Icons.location_pin,
                  size: 48,
                  color: AppColors.primaryGoldDark,
                ),
              ),
            ),
          ),

          // Top bar: Back + Search destination + GPS focus
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  Material(
                    color: cardColor,
                    elevation: 4,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: primaryText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: cardColor,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(14),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _searchDestination,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: primaryText,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search delivery location...',
                          hintStyle: AppTextStyles.bodySmall.copyWith(
                            color: secondaryText,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.primaryGoldDark,
                            size: 20,
                          ),
                          suffixIcon: _isSearching
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryGold,
                                    ),
                                  ),
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: AppColors.primaryGoldDark,
                                    size: 20,
                                  ),
                                  onPressed: () => _searchDestination(
                                    _searchController.text,
                                  ),
                                ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: cardColor,
                    elevation: 4,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _getCurrentLocation,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.my_location_rounded,
                          color: AppColors.primaryGoldDark,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom confirmation card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(context).padding.bottom + 18,
              ),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGold,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SELECTED DELIVERY LOCATION',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isMoving ? 'Locating...' : _addressTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _addressSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: secondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isMoving ? null : _confirmLocation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGold,
                        foregroundColor: AppColors.backgroundDark,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Text(
                        'Confirm Location',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
