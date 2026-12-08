import 'dart:math' as math;

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationFix {
  const LocationFix(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// GPS reading and city-name lookup. Each step has a time limit and fails quietly,
/// because a missing city name must never block prayer times.
class LocationService {
  /// Current position, falling back to the last known one. Null if location is off
  /// or permission is missing. Never asks for permission itself.
  static Future<LocationFix?> currentFix() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return await _lastKnown();
      }
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // a few km is plenty for prayer times
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationFix(pos.latitude, pos.longitude);
    } catch (_) {
      return await _lastKnown();
    }
  }

  static Future<LocationFix?> _lastKnown() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : LocationFix(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  /// "Dhaka, Bangladesh", or null if the lookup fails (needs internet).
  static Future<String?> cityName(double lat, double lng) async {
    try {
      final marks = await Geocoding()
          .placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 8));
      if (marks.isEmpty) return null;
      final m = marks.first;
      final place = <String?>[
        m.locality,
        m.subAdministrativeArea,
        m.administrativeArea,
      ].firstWhere((s) => s != null && s.isNotEmpty, orElse: () => null);
      final parts = <String?>[
        place,
        m.country,
      ].where((s) => s != null && s.isNotEmpty);
      return parts.isEmpty ? null : parts.join(', ');
    } catch (_) {
      return null;
    }
  }

  /// Great-circle distance in kilometres.
  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}
