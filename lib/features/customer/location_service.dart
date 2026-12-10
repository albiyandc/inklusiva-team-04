import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum LocationFetchStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  failed,
}

class LocationFetchResult {
  const LocationFetchResult._({
    required this.status,
    this.latitude,
    this.longitude,
  });

  const LocationFetchResult.success({
    required String latitude,
    required String longitude,
  }) : this._(
         status: LocationFetchStatus.success,
         latitude: latitude,
         longitude: longitude,
       );

  const LocationFetchResult.failure(LocationFetchStatus status)
    : this._(status: status);

  final LocationFetchStatus status;
  final String? latitude;
  final String? longitude;
}

abstract class LocationService {
  Future<LocationFetchResult> fetchCurrentLocation();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationFetchResult> fetchCurrentLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationFetchResult.failure(
          LocationFetchStatus.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationFetchResult.failure(
          LocationFetchStatus.permissionDenied,
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationFetchResult.failure(
          LocationFetchStatus.permissionDeniedForever,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationFetchResult.success(
        latitude: position.latitude.toStringAsFixed(6),
        longitude: position.longitude.toStringAsFixed(6),
      );
    } on TimeoutException {
      return const LocationFetchResult.failure(LocationFetchStatus.failed);
    } on LocationServiceDisabledException {
      return const LocationFetchResult.failure(
        LocationFetchStatus.serviceDisabled,
      );
    } on PermissionDeniedException {
      return const LocationFetchResult.failure(
        LocationFetchStatus.permissionDenied,
      );
    } catch (_) {
      return const LocationFetchResult.failure(LocationFetchStatus.failed);
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    if (kIsWeb) return false;
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (kIsWeb) return false;
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
