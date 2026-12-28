/// Binary heap priority queue (min-heap by default).
class Heap<T> {
  /// Creates a min-heap ordered by [compare].
  ///
  /// When [compare] is omitted, [T] must implement [Comparable].
  Heap([int Function(T, T)? compare])
    : _compare =
          compare ?? ((T a, T b) => (a as Comparable<dynamic>).compareTo(b));

  /// Creates a max-heap ordered by the reverse of [compare] (or natural order).
  factory Heap.max([int Function(T, T)? compare]) {
    final base =
        compare ?? ((T a, T b) => (a as Comparable<dynamic>).compareTo(b));
    return Heap<T>((a, b) => base(b, a));
  }

  final int Function(T, T) _compare;
  final List<T> _data = [];

  /// Whether the heap has no elements.
  bool get isEmpty => _data.isEmpty;

  /// Whether the heap contains at least one element.
  bool get isNotEmpty => _data.isNotEmpty;

  /// Number of elements currently in the heap.
  int get length => _data.length;

  /// Peeks at the top element without removing it, or `null` if empty.
  T? peek() => _data.isEmpty ? null : _data.first;

  /// Pushes [item] into the heap (`O(log n)`).
  void push(T item) {
    _data.add(item);
    _siftUp(_data.length - 1);
  }

  /// Pops and returns the top element, or `null` if empty (`O(log n)`).
  T? pop() {
    if (_data.isEmpty) return null;
    final top = _data.first;
    final last = _data.removeLast();
    if (_data.isNotEmpty) {
      _data[0] = last;
      _siftDown(0);
    }
    return top;
  }

  /// Removes all elements from the heap.
  void clear() => _data.clear();

  /// Returns `true` if [item] is present in the heap (`O(n)`).
  bool contains(T item) => _data.contains(item);

  /// Returns an unmodifiable snapshot of the heap's internal array.
  List<T> toList() => List<T>.unmodifiable(_data);

  /// Heapifies [items] in `O(n)` time and returns a new [Heap].
  static Heap<T> heapify<T>(Iterable<T> items, [int Function(T, T)? compare]) {
    final heap = Heap<T>(compare);
    heap._data.addAll(items);
    for (var i = (heap._data.length ~/ 2) - 1; i >= 0; i--) {
      heap._siftDown(i);
    }
    return heap;
  }

  void _siftUp(int i) {
    var idx = i;
    while (idx > 0) {
      final parent = (idx - 1) >> 1;
      if (_compare(_data[idx], _data[parent]) < 0) {
        _swap(idx, parent);
        idx = parent;
      } else {
        break;
      }
    }
  }

  void _siftDown(int i) {
    var idx = i;
    while (true) {
      var smallest = idx;
      final left = 2 * idx + 1;
      final right = 2 * idx + 2;
      if (left < _data.length && _compare(_data[left], _data[smallest]) < 0) {
        smallest = left;
      }
      if (right < _data.length && _compare(_data[right], _data[smallest]) < 0) {
        smallest = right;
      }
      if (smallest == idx) break;
      _swap(idx, smallest);
      idx = smallest;
    }
  }

  void _swap(int a, int b) {
    final tmp = _data[a];
    _data[a] = _data[b];
    _data[b] = tmp;
  }
}
