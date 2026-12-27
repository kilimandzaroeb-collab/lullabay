import 'dart:async';

import 'package:geolocator/geolocator.dart';

class C11LocationFix {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;

  const C11LocationFix({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });
}

enum C11LocationFailure {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timedOut,
  unavailable,
}

class C11LocationException implements Exception {
  final C11LocationFailure failure;

  const C11LocationException(this.failure);
}

abstract interface class C11OneTimeLocationService {
  Future<C11LocationFix> getCurrentPosition();
  Future<bool> openAppSettings();
}

/// Uses a single foreground location request. It does not start a stream or
/// request background-location permission.
class GeolocatorC11OneTimeLocationService implements C11OneTimeLocationService {
  @override
  Future<C11LocationFix> getCurrentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const C11LocationException(C11LocationFailure.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const C11LocationException(
          C11LocationFailure.permissionDeniedForever,
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        throw const C11LocationException(C11LocationFailure.permissionDenied);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return C11LocationFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy.isFinite && position.accuracy > 0
            ? position.accuracy
            : null,
      );
    } on C11LocationException {
      rethrow;
    } on TimeoutException {
      throw const C11LocationException(C11LocationFailure.timedOut);
    } on LocationServiceDisabledException {
      throw const C11LocationException(C11LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      throw const C11LocationException(C11LocationFailure.permissionDenied);
    } catch (_) {
      throw const C11LocationException(C11LocationFailure.unavailable);
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
