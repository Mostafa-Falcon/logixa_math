import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Immutable 4-component quaternion for 3-D rotations.
///
/// Useful for smooth rotation interpolation (SLERP), camera math, and
/// 3-D transforms without gimbal lock.
///
/// ```dart
/// final q = Quat.fromAxisAngle(0, 0, 1, math.pi / 2); // 90° around Z
/// final (x, y, z) = q.rotate(1, 0, 0); // ≈ (0, 1, 0)
/// ```
@immutable
class Quat {
  /// Creates a quaternion from its components (defaults to the identity).
  const Quat(this.x, this.y, this.z, this.w);

  /// Creates a quaternion from an axis and an angle in radians.
  ///
  /// Throws [ArgumentError] when any component is not finite, or when the
  /// axis is the zero vector (which has no direction to rotate around).
  factory Quat.fromAxisAngle(double ax, double ay, double az, double angle) {
    if (!ax.isFinite || !ay.isFinite || !az.isFinite || !angle.isFinite) {
      throw ArgumentError('Quat.fromAxisAngle arguments must be finite.');
    }
    final len = math.sqrt(ax * ax + ay * ay + az * az);
    if (len == 0) {
      throw ArgumentError('Rotation axis must be a non-zero vector.');
    }
    final half = angle / 2;
    final s = math.sin(half) / len;
    return Quat(ax * s, ay * s, az * s, math.cos(half));
  }

  /// Creates a quaternion from Euler angles (radians) in XYZ order.
  factory Quat.fromEuler(double rx, double ry, double rz) {
    final cx = math.cos(rx / 2);
    final sx = math.sin(rx / 2);
    final cy = math.cos(ry / 2);
    final sy = math.sin(ry / 2);
    final cz = math.cos(rz / 2);
    final sz = math.sin(rz / 2);
    return Quat(
      sx * cy * cz - cx * sy * sz,
      cx * sy * cz + sx * cy * sz,
      cx * cy * sz - sx * sy * cz,
      cx * cy * cz + sx * sy * sz,
    );
  }

  /// Creates the shortest-arc rotation taking vector `a` onto vector `b`.
  factory Quat.fromRotationBetween(
    double ax,
    double ay,
    double az,
    double bx,
    double by,
    double bz,
  ) {
    final la = math.sqrt(ax * ax + ay * ay + az * az);
    final lb = math.sqrt(bx * bx + by * by + bz * bz);
    if (la == 0 || lb == 0) return identity;
    final uax = ax / la;
    final uay = ay / la;
    final uaz = az / la;
    final ubx = bx / lb;
    final uby = by / lb;
    final ubz = bz / lb;
    final dot = (uax * ubx + uay * uby + uaz * ubz).clamp(-1.0, 1.0);
    if (dot > 1 - 1e-12) return identity;
    if (dot < -1 + 1e-12) {
      // 180° rotation around any axis perpendicular to `a`.
      final perpendicular = uax.abs() > 0.9 ? (0.0, 1.0, 0.0) : (1.0, 0.0, 0.0);
      final px = perpendicular.$1;
      final py = perpendicular.$2;
      final pz = perpendicular.$3;
      final cx = uay * pz - uaz * py;
      final cy = uaz * px - uax * pz;
      final cz = uax * py - uay * px;
      // Normalize so the result is a unit quaternion (cos(π/2) is ~6e-17, not
      // exactly 0, so the raw construction drifts slightly off the unit sphere).
      return Quat.fromAxisAngle(cx, cy, cz, math.pi).normalized();
    }
    final cx = uay * ubz - uaz * uby;
    final cy = uaz * ubx - uax * ubz;
    final cz = uax * uby - uay * ubx;
    final s = math.sqrt((1 + dot) * 2);
    return Quat(cx / s, cy / s, cz / s, s / 2);
  }

  /// Spherical linear interpolation between two quaternions.
  ///
  /// If both quaternions are zero-length the result is [identity].
  factory Quat.slerp(Quat a, Quat b, double t) {
    var cosHalf = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
    var bx = b.x;
    var by = b.y;
    var bz = b.z;
    var bw = b.w;
    if (cosHalf < 0) {
      cosHalf = -cosHalf;
      bx = -bx;
      by = -by;
      bz = -bz;
      bw = -bw;
    }
    if (cosHalf > 0.9995) {
      return Quat(
        a.x + (bx - a.x) * t,
        a.y + (by - a.y) * t,
        a.z + (bz - a.z) * t,
        a.w + (bw - a.w) * t,
      ).normalized();
    }
    final halfTheta = math.acos(cosHalf.clamp(-1.0, 1.0));
    final sinHalf = math.sqrt(1 - cosHalf * cosHalf);
    final wa = math.sin((1 - t) * halfTheta) / sinHalf;
    final wb = math.sin(t * halfTheta) / sinHalf;
    return Quat(
      a.x * wa + bx * wb,
      a.y * wa + by * wb,
      a.z * wa + bz * wb,
      a.w * wa + bw * wb,
    ).normalized();
  }

  /// The identity quaternion (no rotation).
  static const Quat identity = Quat(0, 0, 0, 1);

  /// X component of the vector part.
  final double x;

  /// Y component of the vector part.
  final double y;

  /// Z component of the vector part.
  final double z;

  /// Scalar part.
  final double w;

  /// Squared magnitude (length²) of the quaternion.
  double get lengthSquared => x * x + y * y + z * z + w * w;

  /// Magnitude (length) of the quaternion.
  double get length => math.sqrt(lengthSquared);

  /// Returns the unit-length version of this quaternion.
  Quat normalized() {
    final l = length;
    if (l == 0) return identity;
    return Quat(x / l, y / l, z / l, w / l);
  }

  /// Conjugate (inverse rotation for unit quaternions).
  Quat conjugate() => Quat(-x, -y, -z, w);

  /// Rotation angle in radians.
  double get angle => 2 * math.acos(w.clamp(-1.0, 1.0));

  /// Quaternion product `this * other` (apply [other] then `this`).
  Quat operator *(Quat other) => Quat(
    w * other.x + x * other.w + y * other.z - z * other.y,
    w * other.y - x * other.z + y * other.w + z * other.x,
    w * other.z + x * other.y - y * other.x + z * other.w,
    w * other.w - x * other.x - y * other.y - z * other.z,
  );

  /// Rotates the vector `(vx, vy, vz)` by this quaternion.
  (double, double, double) rotate(double vx, double vy, double vz) {
    // v' = v + 2 * q_v × (q_v × v + w * v)
    final tx = 2 * (y * vz - z * vy);
    final ty = 2 * (z * vx - x * vz);
    final tz = 2 * (x * vy - y * vx);
    return (
      vx + w * tx + (y * tz - z * ty),
      vy + w * ty + (z * tx - x * tz),
      vz + w * tz + (x * ty - y * tx),
    );
  }

  /// Converts this quaternion to Euler angles `(rx, ry, rz)` in radians.
  (double, double, double) toEuler() {
    final sinr = 2 * (w * x + y * z);
    final cosr = 1 - 2 * (x * x + y * y);
    final rx = math.atan2(sinr, cosr);
    final sinp = 2 * (w * y - z * x);
    final ry = sinp.abs() >= 1
        ? (sinp >= 0 ? math.pi / 2 : -math.pi / 2)
        : math.asin(sinp);
    final siny = 2 * (w * z + x * y);
    final cosy = 1 - 2 * (y * y + z * z);
    final rz = math.atan2(siny, cosy);
    return (rx, ry, rz);
  }

  /// True if both quaternions represent the same rotation within [epsilon].
  bool nearlyEquals(Quat other, {double epsilon = 1e-9}) {
    final d = (x * other.x + y * other.y + z * other.z + w * other.w).abs();
    return (1 - d) <= epsilon;
  }

  @override
  bool operator ==(Object other) =>
      other is Quat &&
      x == other.x &&
      y == other.y &&
      z == other.z &&
      w == other.w;

  @override
  int get hashCode => Object.hash(x, y, z, w);

  @override
  String toString() => 'Quat($x, $y, $z, $w)';
}
