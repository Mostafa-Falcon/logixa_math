import 'dart:math';

/// Searching algorithms for unsorted and sorted lists.
class Search {
  /// Linear search. Returns the index of the first match or `-1`.
  static int linearSearch<T>(
    List<T> list,
    T target, [
    bool Function(T, T)? equals,
  ]) {
    final eq = equals ?? (a, b) => a == b;
    for (var i = 0; i < list.length; i++) {
      if (eq(list[i], target)) return i;
    }
    return -1;
  }

  /// Binary search on a sorted list. Returns an index of [target] or `-1`.
  ///
  /// [compare] defines the ordering and defaults to `Comparable.compareTo`.
  static int binarySearch<T>(
    List<T> list,
    T target, [
    int Function(T, T)? compare,
  ]) {
    final cmp = compare ?? (a, b) => (a as Comparable<dynamic>).compareTo(b);
    var lo = 0;
    var hi = list.length - 1;
    while (lo <= hi) {
      final mid = lo + ((hi - lo) >> 1);
      final c = cmp(list[mid], target);
      if (c == 0) return mid;
      if (c < 0) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return -1;
  }

  /// Exponential search on a sorted list (`O(log i)` where `i` is target index).
  ///
  /// Ideal for unbounded or large sorted lists when target is near the beginning.
  static int exponentialSearch<T>(
    List<T> list,
    T target, [
    int Function(T, T)? compare,
  ]) {
    if (list.isEmpty) return -1;
    final cmp = compare ?? (a, b) => (a as Comparable<dynamic>).compareTo(b);
    if (cmp(list[0], target) == 0) return 0;
    var bound = 1;
    while (bound < list.length && cmp(list[bound], target) <= 0) {
      bound <<= 1;
    }
    var lo = bound >> 1;
    var hi = min(bound, list.length - 1);
    while (lo <= hi) {
      final mid = lo + ((hi - lo) >> 1);
      final c = cmp(list[mid], target);
      if (c == 0) return mid;
      if (c < 0) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return -1;
  }

  /// Jump search on a sorted list (`O(sqrt(n))`).
  static int jumpSearch<T>(
    List<T> list,
    T target, [
    int Function(T, T)? compare,
  ]) {
    final n = list.length;
    if (n == 0) return -1;
    final cmp = compare ?? (a, b) => (a as Comparable<dynamic>).compareTo(b);
    final step = max(1, sqrt(n).floor());
    var prev = 0;
    var curr = step;
    while (prev < n && cmp(list[min(curr, n) - 1], target) < 0) {
      prev = curr;
      curr += step;
      if (prev >= n) return -1;
    }
    final end = min(curr, n);
    for (var i = prev; i < end; i++) {
      if (cmp(list[i], target) == 0) return i;
    }
    return -1;
  }

  /// Lower bound: first index where element is `>= target` in a sorted list.
  static int lowerBound<T>(
    List<T> list,
    T target, [
    int Function(T, T)? compare,
  ]) {
    final cmp = compare ?? (a, b) => (a as Comparable<dynamic>).compareTo(b);
    var lo = 0;
    var hi = list.length;
    while (lo < hi) {
      final mid = lo + ((hi - lo) >> 1);
      if (cmp(list[mid], target) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// Upper bound: first index where element is `> target` in a sorted list.
  static int upperBound<T>(
    List<T> list,
    T target, [
    int Function(T, T)? compare,
  ]) {
    final cmp = compare ?? (a, b) => (a as Comparable<dynamic>).compareTo(b);
    var lo = 0;
    var hi = list.length;
    while (lo < hi) {
      final mid = lo + ((hi - lo) >> 1);
      if (cmp(list[mid], target) <= 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}
