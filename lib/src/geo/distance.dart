/// Distance calculations (Haversine, Vincenty WGS-84, Euclidean, Manhattan, Minkowski).
library;

import 'dart:math';

import 'package:logixa_math/src/geo/geo_types.dart';

/// Geodesic and vector-space distance calculations.
class Distance {
  /// Mean spherical Earth radius in kilometers.
  static const double earthRadiusKm = 6371;

  // WGS-84 ellipsoid parameters used by Vincenty's formula.
  static const double _wgs84A = 6378137; // semi-major axis (m)
  static const double _wgs84F = 1 / 298.257223563; // flattening
  static const double _wgs84B = 6356752.314245; // semi-minor axis (m)

  /// Great-circle Haversine distance in kilometers between two coordinates.
  ///
  /// Throws [ArgumentError] if any coordinate is non-finite or out of bounds
  /// (`lat` outside `[-90, 90]`, `lon` outside `[-180, 180]`).
  static double haversine(double lat1, double lon1, double lat2, double lon2) {
    _validateLatLon(lat1, lon1, label: 'point 1');
    _validateLatLon(lat2, lon2, label: 'point 2');
    final dLat = (lat2 - lat1) * pi / 180;
    final dLon = (lon2 - lon1) * pi / 180;
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180) *
            cos(lat2 * pi / 180) *
            sin(dLon / 2) *
            sin(dLon / 2);
    // Clamp to [0, 1] to prevent NaN from floating-point drift on antipodal points.
    final clampedA = a.clamp(0.0, 1.0);
    return earthRadiusKm * 2 * atan2(sqrt(clampedA), sqrt(1 - clampedA));
  }

  /// Great-circle Haversine distance in meters between two coordinates.
  static double haversineMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) => haversine(lat1, lon1, lat2, lon2) * 1000.0;

  /// High-precision WGS-84 ellipsoidal distance in kilometers (Vincenty's inverse formula).
  ///
  /// Falls back to [haversine] if nearly antipodal points fail to converge.
  static double vincenty(double lat1, double lon1, double lat2, double lon2) {
    _validateLatLon(lat1, lon1, label: 'point 1');
    _validateLatLon(lat2, lon2, label: 'point 2');
    if (lat1 == lat2 && lon1 == lon2) return 0;

    final phi1 = lat1 * pi / 180;
    final phi2 = lat2 * pi / 180;
    final l = (lon2 - lon1) * pi / 180;

    final u1 = atan((1 - _wgs84F) * tan(phi1));
    final u2 = atan((1 - _wgs84F) * tan(phi2));
    final sinU1 = sin(u1);
    final cosU1 = cos(u1);
    final sinU2 = sin(u2);
    final cosU2 = cos(u2);

    var lambda = l;
    double lambdaPrev;
    var iterLimit = 200;
    late double cosSqAlpha;
    late double sinSigma;
    late double cos2SigmaM;
    late double cosSigma;
    late double sigma;

    do {
      final sinLambda = sin(lambda);
      final cosLambda = cos(lambda);
      sinSigma = sqrt(
        pow(cosU2 * sinLambda, 2) +
            pow(cosU1 * sinU2 - sinU1 * cosU2 * cosLambda, 2),
      );
      if (sinSigma == 0) return 0; // Co-incident points.
      cosSigma = sinU1 * sinU2 + cosU1 * cosU2 * cosLambda;
      sigma = atan2(sinSigma, cosSigma);
      final sinAlpha = cosU1 * cosU2 * sinLambda / sinSigma;
      cosSqAlpha = 1 - sinAlpha * sinAlpha;
      cos2SigmaM = cosSqAlpha == 0
          ? 0
          : cosSigma - 2 * sinU1 * sinU2 / cosSqAlpha;
      final c =
          (_wgs84F / 16) * cosSqAlpha * (4 + _wgs84F * (4 - 3 * cosSqAlpha));
      lambdaPrev = lambda;
      lambda =
          l +
          (1 - c) *
              _wgs84F *
              sinAlpha *
              (sigma +
                  c *
                      sinSigma *
                      (cos2SigmaM +
                          c * cosSigma * (-1 + 2 * cos2SigmaM * cos2SigmaM)));
    } while ((lambda - lambdaPrev).abs() > 1e-12 && --iterLimit > 0);

    if (iterLimit == 0) {
      return haversine(lat1, lon1, lat2, lon2);
    }

    final uSq =
        cosSqAlpha *
        (_wgs84A * _wgs84A - _wgs84B * _wgs84B) /
        (_wgs84B * _wgs84B);
    final bigA =
        1 + uSq / 16384 * (4096 + uSq * (-768 + uSq * (320 - 175 * uSq)));
    final bigB = uSq / 1024 * (256 + uSq * (-128 + uSq * (74 - 47 * uSq)));
    final deltaSigma =
        bigB *
        sinSigma *
        (cos2SigmaM +
            bigB /
                4 *
                (cosSigma * (-1 + 2 * cos2SigmaM * cos2SigmaM) -
                    bigB /
                        6 *
                        cos2SigmaM *
                        (-3 + 4 * sinSigma * sinSigma) *
                        (-3 + 4 * cos2SigmaM * cos2SigmaM)));

    final distanceMeters = _wgs84B * bigA * (sigma - deltaSigma);
    return distanceMeters / 1000.0;
  }

  /// Total geodesic path length in kilometers along an ordered list of [points].
  static double pathLength(List<GeoPoint> points) {
    if (points.length < 2) return 0;
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += haversine(
        points[i - 1].lat,
        points[i - 1].lon,
        points[i].lat,
        points[i].lon,
      );
    }
    return total;
  }

  /// Approximate geographic bounding box around ([lat], [lon]) for [radiusKm].
  ///
  /// Normalizes longitudes to `[-180, 180]` so boxes crossing the antimeridian
  /// produce `minLon > maxLon`, handled by [GeoBoundingBox.contains].
  static GeoBoundingBox boundingBox(double lat, double lon, double radiusKm) {
    _validateLatLon(lat, lon, label: 'center');
    if (!radiusKm.isFinite || radiusKm < 0) {
      throw ArgumentError.value(
        radiusKm,
        'radiusKm',
        'Radius must be finite and non-negative.',
      );
    }
    final radDist = radiusKm / earthRadiusKm;
    final latRad = lat * pi / 180;
    final lonRad = lon * pi / 180;

    var minLat = latRad - radDist;
    var maxLat = latRad + radDist;
    double minLon;
    double maxLon;

    const minPole = -pi / 2;
    const maxPole = pi / 2;
    if (minLat > minPole && maxLat < maxPole) {
      final deltaLon = asin((sin(radDist) / cos(latRad)).clamp(-1.0, 1.0));
      minLon = _normalizeLonRad(lonRad - deltaLon);
      maxLon = _normalizeLonRad(lonRad + deltaLon);
    } else {
      minLat = max(minLat, minPole);
      maxLat = min(maxLat, maxPole);
      minLon = -pi;
      maxLon = pi;
    }

    return GeoBoundingBox(
      minLat: minLat * 180 / pi,
      maxLat: maxLat * 180 / pi,
      minLon: minLon * 180 / pi,
      maxLon: maxLon * 180 / pi,
    );
  }

  static void _validateLatLon(double lat, double lon, {required String label}) {
    if (!lat.isFinite || lat < -90.0 || lat > 90.0) {
      throw ArgumentError.value(
        lat,
        '$label.lat',
        'Latitude must be finite and in [-90, 90].',
      );
    }
    if (!lon.isFinite || lon < -180.0 || lon > 180.0) {
      throw ArgumentError.value(
        lon,
        '$label.lon',
        'Longitude must be finite and in [-180, 180].',
      );
    }
  }

  static double _normalizeLonRad(double lonRad) {
    var wrapped = (lonRad + pi) % (2 * pi);
    if (wrapped < 0) wrapped += 2 * pi;
    return wrapped - pi;
  }

  /// 2D Manhattan (L1) distance between `([x1], [y1])` and `([x2], [y2])`.
  static double manhattan(double x1, double y1, double x2, double y2) =>
      (x2 - x1).abs() + (y2 - y1).abs();

  /// 2D Euclidean (L2) distance between `([x1], [y1])` and `([x2], [y2])`.
  static double euclidean(double x1, double y1, double x2, double y2) =>
      sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));

  /// 3D Euclidean distance between `(x1, y1, z1)` and `(x2, y2, z2)`.
  static double euclidean3D(
    double x1,
    double y1,
    double z1,
    double x2,
    double y2,
    double z2,
  ) => sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2) + pow(z2 - z1, 2));

  /// Chebyshev (L-infinity) distance between two N-dimensional vectors.
  ///
  /// Throws [ArgumentError] if [a] and [b] have different lengths.
  static double chebyshev(List<double> a, List<double> b) {
    if (a.length != b.length) {
      throw ArgumentError('Vectors must have equal length.');
    }
    var maxDiff = 0.0;
    for (var i = 0; i < a.length; i++) {
      final diff = (a[i] - b[i]).abs();
      if (diff > maxDiff) maxDiff = diff;
    }
    return maxDiff;
  }

  /// Minkowski distance of order [p] (`p >= 1`) between N-dimensional vectors.
  ///
  /// Throws [ArgumentError] if lengths differ or `p < 1`.
  static double minkowski(List<double> a, List<double> b, double p) {
    if (a.length != b.length) {
      throw ArgumentError('Vectors must have equal length.');
    }
    if (p < 1) {
      throw ArgumentError.value(p, 'p', 'Order p must be >= 1.');
    }
    var sum = 0.0;
    for (var i = 0; i < a.length; i++) {
      sum += pow((a[i] - b[i]).abs(), p).toDouble();
    }
    return pow(sum, 1 / p).toDouble();
  }

  /// Cosine distance (`1 - cosineSimilarity`) between two vectors.
  ///
  /// Returns `1.0` if either vector is zero-length.
  static double cosineDistance(List<double> a, List<double> b) {
    if (a.length != b.length) {
      throw ArgumentError('Vectors must have equal length.');
    }
    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denom = sqrt(normA) * sqrt(normB);
    return denom == 0 ? 1.0 : 1.0 - (dot / denom);
  }

  /// Minimum geodesic distance in meters from [point] to the finite segment
  /// `[start, end]`, clamping out-of-segment projections to the nearest endpoint.
  static double pointToSegmentMeters(
    GeoPoint point,
    GeoPoint start,
    GeoPoint end,
  ) {
    _validateLatLon(point.lat, point.lon, label: 'point');
    _validateLatLon(start.lat, start.lon, label: 'start');
    _validateLatLon(end.lat, end.lon, label: 'end');
    if (start == end) {
      return haversineMeters(point.lat, point.lon, start.lat, start.lon);
    }
    // Project into local equirectangular tangent plane around segment midpoint
    // for accurate short/medium-range segment clamping, then refine with haversine.
    final midLatRad = ((start.lat + end.lat) / 2) * pi / 180;
    final cosLat = cos(midLatRad);
    final ax = start.lon * cosLat;
    final ay = start.lat;
    final bx = end.lon * cosLat;
    final by = end.lat;
    final px = point.lon * cosLat;
    final py = point.lat;
    final dx = bx - ax;
    final dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    final t = lenSq == 0
        ? 0.0
        : (((px - ax) * dx + (py - ay) * dy) / lenSq).clamp(0.0, 1.0);
    final projLat = start.lat + t * (end.lat - start.lat);
    final projLon = start.lon + t * (end.lon - start.lon);
    return haversineMeters(point.lat, point.lon, projLat, projLon);
  }

  /// Simplifies an ordered GPS polyline using the Ramer-Douglas-Peucker
  /// algorithm with [toleranceMeters].
  static List<GeoPoint> simplifyDouglasPeucker(
    List<GeoPoint> points,
    double toleranceMeters,
  ) {
    if (!toleranceMeters.isFinite || toleranceMeters < 0) {
      throw ArgumentError.value(
        toleranceMeters,
        'toleranceMeters',
        'Must be finite and non-negative.',
      );
    }
    if (points.length <= 2) return List<GeoPoint>.from(points);

    var maxDist = 0.0;
    var index = 0;
    final first = points.first;
    final last = points.last;
    for (var i = 1; i < points.length - 1; i++) {
      final d = pointToSegmentMeters(points[i], first, last);
      if (d > maxDist) {
        maxDist = d;
        index = i;
      }
    }

    if (maxDist > toleranceMeters) {
      final left = simplifyDouglasPeucker(
        points.sublist(0, index + 1),
        toleranceMeters,
      );
      final right = simplifyDouglasPeucker(
        points.sublist(index),
        toleranceMeters,
      );
      return [...left.sublist(0, left.length - 1), ...right];
    }
    return [first, last];
  }
}
