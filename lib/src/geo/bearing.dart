/// Bearing, destination, midpoint, cross-track, and rhumb-line calculations.
library;

import 'dart:math';

import 'package:logixa_math/src/geo/geo_types.dart';

/// Spherical navigation calculations (bearings, destinations, rhumb lines).
class Bearing {
  /// Mean spherical Earth radius in kilometers.
  static const double earthRadiusKm = 6371;

  /// Initial great-circle bearing (azimuth in degrees `0..360`) from point 1 to point 2.
  static double initialBearing(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final lat1Rad = lat1 * pi / 180;
    final lat2Rad = lat2 * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final y = sin(dLon) * cos(lat2Rad);
    final x =
        cos(lat1Rad) * sin(lat2Rad) - sin(lat1Rad) * cos(lat2Rad) * cos(dLon);
    final bearing = atan2(y, x) * 180 / pi;
    return (bearing + 360) % 360;
  }

  /// Final great-circle bearing arriving at point 2 from point 1 (`0..360` degrees).
  static double finalBearing(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) => (initialBearing(lat2, lon2, lat1, lon1) + 180) % 360;

  /// Destination point given start [lat], [lon], [bearingDeg], and [distanceKm].
  static Map<String, double> destination(
    double lat,
    double lon,
    double bearingDeg,
    double distanceKm,
  ) {
    final angular = distanceKm / earthRadiusKm;
    final bearing = bearingDeg * pi / 180;
    final latRad = lat * pi / 180;
    final lonRad = lon * pi / 180;
    final lat2 = asin(
      (sin(latRad) * cos(angular) + cos(latRad) * sin(angular) * cos(bearing))
          .clamp(-1.0, 1.0),
    );
    final lon2 =
        lonRad +
        atan2(
          sin(bearing) * sin(angular) * cos(latRad),
          cos(angular) - sin(latRad) * sin(lat2),
        );
    return {
      'lat': lat2 * 180 / pi,
      'lon': ((lon2 * 180 / pi + 540) % 360) - 180,
    };
  }

  /// Geographic midpoint along the great-circle arc between two coordinates.
  static Map<String, double> midpoint(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final lat1Rad = lat1 * pi / 180;
    final lat2Rad = lat2 * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final lonRad = lon1 * pi / 180;
    final bx = cos(lat2Rad) * cos(dLon);
    final by = cos(lat2Rad) * sin(dLon);
    final lat3 = atan2(
      sin(lat1Rad) + sin(lat2Rad),
      sqrt((cos(lat1Rad) + bx) * (cos(lat1Rad) + bx) + by * by),
    );
    final lon3 = lonRad + atan2(by, cos(lat1Rad) + bx);
    return {
      'lat': lat3 * 180 / pi,
      'lon': ((lon3 * 180 / pi + 540) % 360) - 180,
    };
  }

  /// Type-safe [GeoPoint] destination given [start], [bearingDeg], and [distanceKm].
  static GeoPoint destinationPoint(
    GeoPoint start,
    double bearingDeg,
    double distanceKm,
  ) {
    final res = destination(start.lat, start.lon, bearingDeg, distanceKm);
    return GeoPoint(res['lat']!, res['lon']!);
  }

  /// Type-safe [GeoPoint] midpoint along the great-circle arc between [a] and [b].
  static GeoPoint midpointGeo(GeoPoint a, GeoPoint b) {
    final res = midpoint(a.lat, a.lon, b.lat, b.lon);
    return GeoPoint(res['lat']!, res['lon']!);
  }

  /// Signed cross-track distance in kilometers from a point `(lat, lon)` to
  /// the great-circle path from `(startLat, startLon)` to `(endLat, endLon)`.
  ///
  /// Positive values lie to the right of the path; negative values lie to the left.
  static double crossTrackDistance(
    double lat,
    double lon,
    double startLat,
    double startLon,
    double endLat,
    double endLon,
  ) {
    final d13 = _angularDistance(startLat, startLon, lat, lon);
    final theta13 = initialBearing(startLat, startLon, lat, lon) * pi / 180;
    final theta12 =
        initialBearing(startLat, startLon, endLat, endLon) * pi / 180;
    final dXt = asin((sin(d13) * sin(theta13 - theta12)).clamp(-1.0, 1.0));
    return dXt * earthRadiusKm;
  }

  /// Along-track distance in kilometers from `(startLat, startLon)` to the
  /// closest point on the great-circle path to `(lat, lon)`.
  static double alongTrackDistance(
    double lat,
    double lon,
    double startLat,
    double startLon,
    double endLat,
    double endLon,
  ) {
    final d13 = _angularDistance(startLat, startLon, lat, lon);
    final dXt =
        crossTrackDistance(lat, lon, startLat, startLon, endLat, endLon) /
        earthRadiusKm;
    final cosAt = (cos(d13) / cos(dXt)).clamp(-1.0, 1.0);
    return acos(cosAt) * earthRadiusKm;
  }

  /// Constant-bearing (rhumb-line / loxodrome) bearing in degrees (`0..360`).
  static double rhumbBearing(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final phi1 = _clampMercatorLat(lat1) * pi / 180;
    final phi2 = _clampMercatorLat(lat2) * pi / 180;
    var dLon = (lon2 - lon1) * pi / 180;
    if (dLon.abs() > pi) {
      dLon = dLon > 0 ? -(2 * pi - dLon) : (2 * pi + dLon);
    }
    final dPhi = log(tan(pi / 4 + phi2 / 2) / tan(pi / 4 + phi1 / 2));
    return (atan2(dLon, dPhi) * 180 / pi + 360) % 360;
  }

  /// Distance in kilometers along a constant-bearing rhumb line (loxodrome).
  static double rhumbDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final phi1 = _clampMercatorLat(lat1) * pi / 180;
    final phi2 = _clampMercatorLat(lat2) * pi / 180;
    final dPhi = phi2 - phi1;
    final dPsi = log(tan(pi / 4 + phi2 / 2) / tan(pi / 4 + phi1 / 2));
    final q = dPsi.abs() > 1e-12 ? dPhi / dPsi : cos(phi1);
    var dLon = (lon2 - lon1).abs() * pi / 180;
    if (dLon > pi) dLon = 2 * pi - dLon;
    return sqrt(dPhi * dPhi + q * q * dLon * dLon) * earthRadiusKm;
  }

  static double _clampMercatorLat(double lat) =>
      lat.clamp(-89.999999, 89.999999);

  static double _angularDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final clampedA = a.clamp(0.0, 1.0);
    return 2 * atan2(sqrt(clampedA), sqrt(1 - clampedA));
  }
}
