/// Disjoint-set (Union-Find) data structure with path compression and union by rank.
class DisjointSet {
  /// Creates a disjoint-set structure of [size] elements indexed `0..size-1`.
  ///
  /// Throws [ArgumentError] if [size] is negative.
  DisjointSet(int size)
    : _parent = List<int>.generate(size, (i) => i),
      _rank = List<int>.filled(size, 0),
      _count = size {
    if (size < 0) {
      throw ArgumentError.value(size, 'size', 'Size must be non-negative.');
    }
  }

  final List<int> _parent;
  final List<int> _rank;
  int _count;

  /// Number of elements in the structure.
  int get size => _parent.length;

  /// Current number of disjoint sets (connected components).
  int get componentCount => _count;

  /// Finds the representative root of the set containing [x].
  int find(int x) {
    RangeError.checkValidIndex(x, _parent, 'x');
    if (_parent[x] != x) {
      _parent[x] = find(_parent[x]);
    }
    return _parent[x];
  }

  /// Merges the sets containing [a] and [b].
  ///
  /// Returns `true` if they were previously separate and are now merged.
  bool union(int a, int b) {
    final rootA = find(a);
    final rootB = find(b);
    if (rootA == rootB) return false;

    if (_rank[rootA] < _rank[rootB]) {
      _parent[rootA] = rootB;
    } else if (_rank[rootA] > _rank[rootB]) {
      _parent[rootB] = rootA;
    } else {
      _parent[rootB] = rootA;
      _rank[rootA]++;
    }
    _count--;
    return true;
  }

  /// Returns `true` if [a] and [b] belong to the same set.
  bool connected(int a, int b) => find(a) == find(b);
}
