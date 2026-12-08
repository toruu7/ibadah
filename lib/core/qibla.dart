import 'dart:math' as math;

const _kaabaLat = 21.4225;
const _kaabaLng = 39.8262;

/// Initial great-circle bearing from the given point to the Kaaba, in degrees
/// clockwise from true north (0–360).
double qiblaBearing(double lat, double lng) {
  double rad(double d) => d * math.pi / 180;
  final p1 = rad(lat);
  final p2 = rad(_kaabaLat);
  final dl = rad(_kaabaLng - lng);
  final y = math.sin(dl);
  final x = math.cos(p1) * math.tan(p2) - math.sin(p1) * math.cos(dl);
  final deg = math.atan2(y, x) * 180 / math.pi;
  return (deg + 360) % 360;
}

/// Great-circle distance to the Kaaba in kilometres.
double distanceToKaabaKm(double lat, double lng) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(_kaabaLat - lat);
  final dLng = rad(_kaabaLng - lng);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat)) *
          math.cos(rad(_kaabaLat)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}
