import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/geo/geo_point.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return GeolocatorLocationService();
});

enum LocationReadiness {
  ready,
  serviceDisabled,
  denied,
  deniedForever,
  unavailable,
}

class RunLocation {
  const RunLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.recordedAt,
    this.altitude,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime recordedAt;
  final double? altitude;

  GeoPoint toGeoPoint() {
    return GeoPoint(
      latitude: latitude,
      longitude: longitude,
      altitude: altitude,
      accuracyMeters: accuracyMeters,
      recordedAt: recordedAt,
    );
  }
}

abstract interface class LocationService {
  Future<LocationReadiness> checkReadiness();

  Future<LocationReadiness> ensureReady();

  Stream<RunLocation> watchLocation();

  Future<void> openAppSettings();

  Future<void> openLocationSettings();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationReadiness> checkReadiness() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationReadiness.serviceDisabled;
      }

      final permission = await Geolocator.checkPermission();
      return _readinessForPermission(permission);
    } on Object {
      return LocationReadiness.unavailable;
    }
  }

  @override
  Future<LocationReadiness> ensureReady() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationReadiness.serviceDisabled;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      return _readinessForPermission(permission);
    } on Object {
      return LocationReadiness.unavailable;
    }
  }

  @override
  Stream<RunLocation> watchLocation() {
    return transformPositionStream(
      Geolocator.getPositionStream(locationSettings: _locationSettings()),
    );
  }

  @visibleForTesting
  static Stream<RunLocation> transformPositionStream(
    Stream<Position> positions,
  ) {
    DateTime? lastEmittedAt;
    return positions
        .where((position) {
          final recordedAt = position.timestamp.toUtc();
          final previousEmittedAt = lastEmittedAt;
          if (previousEmittedAt != null &&
              recordedAt.difference(previousEmittedAt).inMilliseconds < 1000) {
            return false;
          }
          lastEmittedAt = recordedAt;
          return true;
        })
        .map(_runLocationFromPosition);
  }

  static RunLocation _runLocationFromPosition(Position position) {
    return RunLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      altitude: position.hasAltitude ? position.altitude : null,
      accuracyMeters: position.hasAccuracy ? position.accuracy : 0,
      recordedAt: position.timestamp.toUtc(),
    );
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  static LocationReadiness _readinessForPermission(
    LocationPermission permission,
  ) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationReadiness.ready,
      LocationPermission.denied => LocationReadiness.denied,
      LocationPermission.deniedForever => LocationReadiness.deniedForever,
      LocationPermission.unableToDetermine => LocationReadiness.unavailable,
    };
  }

  LocationSettings _locationSettings() {
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: false,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
        intervalDuration: const Duration(seconds: 1),
      );
    }

    return const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 5,
    );
  }
}
