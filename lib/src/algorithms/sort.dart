/// Sorting algorithms and sequence order helpers.
class Sort {
  /// Returns a new list sorted in ascending order using quicksort.
  static List<T> quickSort<T extends Comparable<dynamic>>(List<T> list) {
    if (list.length < 2) return List.of(list);
    final pivot = list[list.length ~/ 2];
    final less = list.where((e) => e.compareTo(pivot) < 0).toList();
    final equal = list.where((e) => e.compareTo(pivot) == 0).toList();
    final greater = list.where((e) => e.compareTo(pivot) > 0).toList();
    return [...quickSort(less), ...equal, ...quickSort(greater)];
  }

  /// Returns a new list sorted in ascending order using stable merge sort.
  static List<T> mergeSort<T extends Comparable<dynamic>>(List<T> list) {
    if (list.length < 2) return List.of(list);
    final mid = list.length ~/ 2;
    final left = mergeSort(list.sublist(0, mid));
    final right = mergeSort(list.sublist(mid));
    return _merge(left, right);
  }

  /// Returns a new list sorted in ascending order using insertion sort.
  ///
  /// Efficient (`O(n)`) for nearly sorted or small lists.
  static List<T> insertionSort<T extends Comparable<dynamic>>(List<T> list) {
    final result = List<T>.of(list);
    for (var i = 1; i < result.length; i++) {
      final key = result[i];
      var j = i - 1;
      while (j >= 0 && result[j].compareTo(key) > 0) {
        result[j + 1] = result[j];
        j--;
      }
      result[j + 1] = key;
    }
    return result;
  }

  /// Returns a new list sorted in ascending order using in-place heapsort (`O(n log n)`).
  static List<T> heapSort<T extends Comparable<dynamic>>(List<T> list) {
    final result = List<T>.of(list);
    final n = result.length;
    for (var i = n ~/ 2 - 1; i >= 0; i--) {
      _siftDown(result, n, i);
    }
    for (var i = n - 1; i > 0; i--) {
      final tmp = result[0];
      result[0] = result[i];
      result[i] = tmp;
      _siftDown(result, i, 0);
    }
    return result;
  }

  /// Returns a new list of integers sorted in ascending order using counting sort.
  ///
  /// Handles negative integers cleanly. Time complexity: `O(n + range)`.
  static List<int> countingSort(List<int> list) {
    if (list.length < 2) return List<int>.of(list);
    var minVal = list.first;
    var maxVal = list.first;
    for (final v in list) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    final range = maxVal - minVal + 1;
    final counts = List<int>.filled(range, 0);
    for (final v in list) {
      counts[v - minVal]++;
    }
    final sorted = <int>[];
    for (var i = 0; i < range; i++) {
      for (var c = 0; c < counts[i]; c++) {
        sorted.add(i + minVal);
      }
    }
    return sorted;
  }

  /// Returns `true` if [list] is sorted in non-decreasing order.
  static bool isSorted<T extends Comparable<dynamic>>(List<T> list) {
    for (var i = 1; i < list.length; i++) {
      if (list[i - 1].compareTo(list[i]) > 0) return false;
    }
    return true;
  }

  static void _siftDown<T extends Comparable<dynamic>>(
    List<T> arr,
    int n,
    int root,
  ) {
    var largest = root;
    while (true) {
      final left = 2 * largest + 1;
      final right = 2 * largest + 2;
      var next = largest;
      if (left < n && arr[left].compareTo(arr[next]) > 0) next = left;
      if (right < n && arr[right].compareTo(arr[next]) > 0) next = right;
      if (next == largest) break;
      final tmp = arr[largest];
      arr[largest] = arr[next];
      arr[next] = tmp;
      largest = next;
    }
  }

  static List<T> _merge<T extends Comparable<dynamic>>(List<T> a, List<T> b) {
    final r = <T>[];
    var i = 0;
    var j = 0;
    while (i < a.length && j < b.length) {
      if (a[i].compareTo(b[j]) <= 0) {
        r.add(a[i++]);
      } else {
        r.add(b[j++]);
      }
    }
    while (i < a.length) {
      r.add(a[i++]);
    }
    while (j < b.length) {
      r.add(b[j++]);
    }
    return r;
  }
}
