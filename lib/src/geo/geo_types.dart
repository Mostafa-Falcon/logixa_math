import 'package:meta/meta.dart';

/// Immutable geographic coordinate expressed in decimal degrees (WGS-84).
@immutable
class GeoPoint {
  /// Creates a geographic coordinate with [lat] (latitude) and [lon] (longitude).
  const GeoPoint(this.lat, this.lon);

  /// Latitude in degrees (`-90` to `+90`).
  final double lat;

  /// Longitude in degrees (`-180` to `+180`).
  final double lon;

  /// Whether [lat] and [lon] are finite and within WGS-84 bounds.
  bool get isValid =>
      lat.isFinite &&
      lon.isFinite &&
      lat >= -90.0 &&
      lat <= 90.0 &&
      lon >= -180.0 &&
      lon <= 180.0;

  /// Converts this coordinate to a `{lat, lon}` map.
  Map<String, double> toMap() => {'lat': lat, 'lon': lon};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoPoint &&
          runtimeType == other.runtimeType &&
          lat == other.lat &&
          lon == other.lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => 'GeoPoint(lat: $lat, lon: $lon)';
}

/// Immutable 2D Cartesian point `(x, y)`.
@immutable
class Point2D {
  /// Creates a 2D point at ([x], [y]).
  const Point2D(this.x, this.y);

  /// Horizontal coordinate.
  final double x;

  /// Vertical coordinate.
  final double y;

  /// Converts this point to an `{x, y}` map.
  Map<String, double> toMap() => {'x': x, 'y': y};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Point2D &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Point2D($x, $y)';
}

/// Geographic bounding box defined by minimum/maximum latitude and longitude.
@immutable
class GeoBoundingBox {
  /// Creates a geographic bounding box.
  const GeoBoundingBox({
    required this.minLat,
    required this.maxLat,
    required this.minLon,
    required this.maxLon,
  });

  /// Southernmost latitude in degrees.
  final double minLat;

  /// Northernmost latitude in degrees.
  final double maxLat;

  /// Westernmost longitude in degrees.
  final double minLon;

  /// Easternmost longitude in degrees.
  final double maxLon;

  /// Whether this bounding box wraps across the antimeridian (`±180°`).
  bool get crossesAntimeridian => minLon > maxLon;

  /// Returns `true` if [point] falls within this bounding box (inclusive),
  /// handling boxes that cross the antimeridian (`minLon > maxLon`).
  bool contains(GeoPoint point) {
    if (!point.isValid) return false;
    if (point.lat < minLat || point.lat > maxLat) return false;
    if (crossesAntimeridian) {
      return point.lon >= minLon || point.lon <= maxLon;
    }
    return point.lon >= minLon && point.lon <= maxLon;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoBoundingBox &&
          runtimeType == other.runtimeType &&
          minLat == other.minLat &&
          maxLat == other.maxLat &&
          minLon == other.minLon &&
          maxLon == other.maxLon;

  @override
  int get hashCode => Object.hash(minLat, maxLat, minLon, maxLon);

  @override
  String toString() =>
      'GeoBoundingBox(lat: [$minLat, $maxLat], lon: [$minLon, $maxLon])';
}
