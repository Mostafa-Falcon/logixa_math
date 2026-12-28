import 'dart:math';

import 'package:logixa_math/src/geo/geo_types.dart';

/// Planar and geodesic polygon operations (area, perimeter, centroid, containment).
class Polygon {
  static const double _earthRadiusMeters = 6371008.8;

  /// Signed area of a 2D polygon defined by [points] (`{x, y}`).
  ///
  /// Positive for counter-clockwise vertex ordering; negative for clockwise.
  static double signedArea(List<Map<String, double>> points) {
    if (points.length < 3) return 0;
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      sum +=
          points[i]['x']! * points[j]['y']! - points[j]['x']! * points[i]['y']!;
    }
    return sum / 2;
  }

  /// Absolute 2D area of a polygon using the shoelace formula.
  static double area(List<Map<String, double>> points) =>
      signedArea(points).abs();

  /// Perimeter of a closed 2D polygon defined by [points] (`{x, y}`).
  static double perimeter(List<Map<String, double>> points) {
    if (points.length < 2) return 0;
    var total = 0.0;
    for (var i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final dx = points[j]['x']! - points[i]['x']!;
      final dy = points[j]['y']! - points[i]['y']!;
      total += sqrt(dx * dx + dy * dy);
    }
    return total;
  }

  /// Geometric centroid `{x, y}` of a non-self-intersecting polygon.
  ///
  /// Falls back to vertex average if the polygon has zero area.
  static Map<String, double> centroid(List<Map<String, double>> points) {
    if (points.isEmpty) return {'x': 0.0, 'y': 0.0};
    final a = signedArea(points);
    if (a.abs() < 1e-12) {
      var sx = 0.0;
      var sy = 0.0;
      for (final p in points) {
        sx += p['x']!;
        sy += p['y']!;
      }
      return {'x': sx / points.length, 'y': sy / points.length};
    }

    var cx = 0.0;
    var cy = 0.0;
    for (var i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      final cross =
          points[i]['x']! * points[j]['y']! - points[j]['x']! * points[i]['y']!;
      cx += (points[i]['x']! + points[j]['x']!) * cross;
      cy += (points[i]['y']! + points[j]['y']!) * cross;
    }
    final factor = 6 * a;
    return {'x': cx / factor, 'y': cy / factor};
  }

  /// Returns `true` if [point] (`{x, y}`) lies inside or on the boundary of [points].
  static bool contains(
    List<Map<String, double>> points,
    Map<String, double> point,
  ) {
    if (points.length < 3) return false;
    final x = point['x']!;
    final y = point['y']!;
    var inside = false;
    var j = points.length - 1;
    for (var i = 0; i < points.length; i++) {
      final xi = points[i]['x']!;
      final yi = points[i]['y']!;
      final xj = points[j]['x']!;
      final yj = points[j]['y']!;
      if (_isOnSegment(xi, yi, xj, yj, x, y)) {
        return true;
      }
      if (((yi > y) != (yj > y)) &&
          (x < (xj - xi) * (y - yi) / (yj - yi) + xi)) {
        inside = !inside;
      }
      j = i;
    }
    return inside;
  }

  /// Returns `true` if the polygon [points] is convex (allows collinear edges).
  static bool isConvex(List<Map<String, double>> points) {
    if (points.length < 3) return false;
    var sign = 0;
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final p0 = points[i];
      final p1 = points[(i + 1) % n];
      final p2 = points[(i + 2) % n];
      final dx1 = p1['x']! - p0['x']!;
      final dy1 = p1['y']! - p0['y']!;
      final dx2 = p2['x']! - p1['x']!;
      final dy2 = p2['y']! - p1['y']!;
      final cross = dx1 * dy2 - dy1 * dx2;
      if (cross.abs() > 1e-12) {
        final currentSign = cross > 0 ? 1 : -1;
        if (sign == 0) {
          sign = currentSign;
        } else if (sign != currentSign) {
          return false;
        }
      }
    }
    return sign != 0;
  }

  /// Approximate geodesic area in square meters for a polygon of `{lat, lon}` points
  /// on a spherical Earth (Chamberlain-Duquette algorithm).
  ///
  /// Handles edges crossing the antimeridian (`±180°`).
  static double geodesicArea(List<Map<String, double>> latLonPoints) {
    if (latLonPoints.length < 3) return 0;
    var total = 0.0;
    final n = latLonPoints.length;
    for (var i = 0; i < n; i++) {
      final p1 = latLonPoints[i];
      final p2 = latLonPoints[(i + 1) % n];
      final lon1 = p1['lon']! * pi / 180;
      final lon2 = p2['lon']! * pi / 180;
      final lat1 = p1['lat']! * pi / 180;
      final lat2 = p2['lat']! * pi / 180;
      var dLon = lon2 - lon1;
      if (dLon > pi) {
        dLon -= 2 * pi;
      } else if (dLon < -pi) {
        dLon += 2 * pi;
      }
      total += dLon * (2 + sin(lat1) + sin(lat2));
    }
    return (total * _earthRadiusMeters * _earthRadiusMeters / 2).abs();
  }

  /// Typed geodesic area in square meters using the WGS-84 authalic radius.
  static double geodesicAreaWgs84(List<GeoPoint> points) {
    if (points.length < 3) return 0;
    const wgs84AuthalicRadiusMeters = 6371007.1809;
    var total = 0.0;
    final n = points.length;
    for (var i = 0; i < n; i++) {
      final p1 = points[i];
      final p2 = points[(i + 1) % n];
      final lon1 = p1.lon * pi / 180;
      final lon2 = p2.lon * pi / 180;
      final lat1 = p1.lat * pi / 180;
      final lat2 = p2.lat * pi / 180;
      var dLon = lon2 - lon1;
      if (dLon > pi) {
        dLon -= 2 * pi;
      } else if (dLon < -pi) {
        dLon += 2 * pi;
      }
      total += dLon * (2 + sin(lat1) + sin(lat2));
    }
    return (total * wgs84AuthalicRadiusMeters * wgs84AuthalicRadiusMeters / 2)
        .abs();
  }

  /// Type-safe 2D shoelace area from [Point2D] vertices.
  static double areaPoints(List<Point2D> points) =>
      area([for (final p in points) p.toMap()]);

  /// Type-safe 2D perimeter from [Point2D] vertices.
  static double perimeterPoints(List<Point2D> points) =>
      perimeter([for (final p in points) p.toMap()]);

  /// Type-safe 2D geometric centroid from [Point2D] vertices.
  static Point2D centroidPoint(List<Point2D> points) {
    final c = centroid([for (final p in points) p.toMap()]);
    return Point2D(c['x']!, c['y']!);
  }

  /// Type-safe 2D containment test for [Point2D].
  static bool containsPoint(List<Point2D> polygon, Point2D point) =>
      contains([for (final p in polygon) p.toMap()], point.toMap());

  /// Type-safe convexity test for [Point2D] vertices.
  static bool isConvexPoints(List<Point2D> points) =>
      isConvex([for (final p in points) p.toMap()]);

  /// Geodesic area in square meters for a typed polygon of [GeoPoint] vertices.
  static double geodesicAreaPoints(List<GeoPoint> points) => geodesicArea([
    for (final p in points) {'lat': p.lat, 'lon': p.lon},
  ]);

  /// Returns `true` if [point] lies inside or on the boundary of [polygon].
  static bool containsGeo(List<GeoPoint> polygon, GeoPoint point) {
    if (polygon.length < 3 || !point.isValid) return false;
    return contains(
      [
        for (final v in polygon) {'x': v.lon, 'y': v.lat},
      ],
      {'x': point.lon, 'y': point.lat},
    );
  }

  static bool _isOnSegment(
    double x1,
    double y1,
    double x2,
    double y2,
    double px,
    double py,
  ) {
    const eps = 1e-12;
    final cross = (px - x1) * (y2 - y1) - (py - y1) * (x2 - x1);
    if (cross.abs() > eps) return false;
    return px >= min(x1, x2) - eps &&
        px <= max(x1, x2) + eps &&
        py >= min(y1, y2) - eps &&
        py <= max(y1, y2) + eps;
  }
}
