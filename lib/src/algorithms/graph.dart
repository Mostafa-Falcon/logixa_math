import 'dart:collection';

import 'package:logixa_math/src/algorithms/disjoint_set.dart';
import 'package:meta/meta.dart';

/// Immutable weighted directed/undirected edge for graph algorithms.
@immutable
class Edge {
  /// Creates an edge from [from] to [to] with [weight].
  const Edge(this.from, this.to, this.weight);

  /// Source vertex index.
  final int from;

  /// Destination vertex index.
  final int to;

  /// Edge weight or cost.
  final double weight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Edge &&
          runtimeType == other.runtimeType &&
          from == other.from &&
          to == other.to &&
          weight == other.weight;

  @override
  int get hashCode => Object.hash(from, to, weight);

  @override
  String toString() => 'Edge($from -> $to, w: $weight)';
}

/// Graph traversal, shortest-path, spanning-tree, and topological algorithms.
///
/// Every algorithm validates that each edge endpoint lies in
/// `[0, nodeCount)` and throws [ArgumentError] otherwise. Algorithms whose
/// correctness depends on weight signs document and enforce those rules.
class Graph {
  /// Validates that every edge endpoint lies in `[0, nodeCount)`.
  ///
  /// Throws [ArgumentError] with the offending edge otherwise. Called by
  /// every edge-based algorithm so invalid graphs fail fast with one
  /// consistent error type instead of a deep [RangeError].
  static void _checkEdges(List<Edge> edges, int nodeCount) {
    for (final e in edges) {
      if (e.from < 0 || e.from >= nodeCount) {
        throw ArgumentError.value(
          e.from,
          'edge.from',
          'Edge endpoint out of range [0, $nodeCount).',
        );
      }
      if (e.to < 0 || e.to >= nodeCount) {
        throw ArgumentError.value(
          e.to,
          'edge.to',
          'Edge endpoint out of range [0, $nodeCount).',
        );
      }
      if (!e.weight.isFinite) {
        throw ArgumentError.value(
          e.weight,
          'edge.weight',
          'Edge weight must be finite.',
        );
      }
    }
  }

  /// Validates that every edge endpoint lies in `[0, nodeCount)`.
  static void _checkAdjacency(Map<int, List<int>> adj, int nodeCount) {
    for (final entry in adj.entries) {
      if (entry.key < 0 || entry.key >= nodeCount) {
        throw ArgumentError.value(
          entry.key,
          'adjacency key',
          'Node index out of range [0, $nodeCount).',
        );
      }
      for (final v in entry.value) {
        if (v < 0 || v >= nodeCount) {
          throw ArgumentError.value(
            v,
            'adjacency value',
            'Neighbor index out of range [0, $nodeCount).',
          );
        }
      }
    }
  }

  /// Breadth-first traversal from [start] over adjacency list [adj] (`O(V + E)`).
  static List<int> bfs(Map<int, List<int>> adj, int start) {
    final visited = <int>{start};
    final order = <int>[];
    final queue = Queue<int>()..add(start);
    while (queue.isNotEmpty) {
      final node = queue.removeFirst();
      order.add(node);
      for (final neighbor in adj[node] ?? const <int>[]) {
        if (visited.add(neighbor)) {
          queue.add(neighbor);
        }
      }
    }
    return order;
  }

  /// Depth-first traversal from [start] over adjacency list [adj].
  static List<int> dfs(Map<int, List<int>> adj, int start) {
    final visited = <int>{};
    final order = <int>[];
    _dfsVisit(adj, start, visited, order);
    return order;
  }

  static void _dfsVisit(
    Map<int, List<int>> adj,
    int node,
    Set<int> visited,
    List<int> order,
  ) {
    visited.add(node);
    order.add(node);
    for (final neighbor in adj[node] ?? const <int>[]) {
      if (!visited.contains(neighbor)) {
        _dfsVisit(adj, neighbor, visited, order);
      }
    }
  }

  /// Dijkstra's shortest path distances from [source] to all nodes `0..nodeCount-1`.
  ///
  /// Throws [RangeError] if [source] is outside `[0, nodeCount)` and
  /// [ArgumentError] if an edge endpoint is out of range or an edge has a
  /// negative weight (Dijkstra is not valid with negative weights — use
  /// [bellmanFord] for those).
  static Map<int, double> dijkstra(
    List<Edge> edges,
    int source,
    int nodeCount,
  ) {
    if (nodeCount <= 0) return const {};
    RangeError.checkValueInInterval(source, 0, nodeCount - 1, 'source');
    _checkEdges(edges, nodeCount);
    for (final e in edges) {
      if (e.weight < 0) {
        throw ArgumentError.value(
          e.weight,
          'edge.weight',
          'Dijkstra requires non-negative weights; use bellmanFord.',
        );
      }
    }
    final adj = <int, List<Edge>>{};
    for (final e in edges) {
      adj.putIfAbsent(e.from, () => <Edge>[]).add(e);
    }
    final dist = List<double>.filled(nodeCount, double.infinity);
    dist[source] = 0;
    final visited = <int>{};
    final pq = _MinHeap<(int, double)>((a, b) => a.$2.compareTo(b.$2))
      ..push((source, 0.0));
    while (pq.isNotEmpty) {
      final (node, d) = pq.pop()!;
      if (!visited.add(node)) continue;
      for (final e in adj[node] ?? const <Edge>[]) {
        final nd = d + e.weight;
        if (nd < dist[e.to]) {
          dist[e.to] = nd;
          pq.push((e.to, nd));
        }
      }
    }
    return {for (var i = 0; i < nodeCount; i++) i: dist[i]};
  }

  /// Shortest path from [source] to [target] using Dijkstra's algorithm.
  ///
  /// Returns the ordered list of vertex IDs from [source] to [target], or an
  /// empty list if [target] is unreachable. Throws [ArgumentError] for
  /// out-of-range edge endpoints or negative edge weights.
  static List<int> dijkstraPath(
    List<Edge> edges,
    int source,
    int target,
    int nodeCount,
  ) {
    if (nodeCount <= 0) return const [];
    RangeError.checkValueInInterval(source, 0, nodeCount - 1, 'source');
    RangeError.checkValueInInterval(target, 0, nodeCount - 1, 'target');
    _checkEdges(edges, nodeCount);
    for (final e in edges) {
      if (e.weight < 0) {
        throw ArgumentError.value(
          e.weight,
          'edge.weight',
          'Dijkstra requires non-negative weights; use bellmanFord.',
        );
      }
    }
    final adj = <int, List<Edge>>{};
    for (final e in edges) {
      adj.putIfAbsent(e.from, () => <Edge>[]).add(e);
    }
    final dist = List<double>.filled(nodeCount, double.infinity);
    final prev = List<int>.filled(nodeCount, -1);
    dist[source] = 0;
    final visited = <int>{};
    final pq = _MinHeap<(int, double)>((a, b) => a.$2.compareTo(b.$2))
      ..push((source, 0.0));

    while (pq.isNotEmpty) {
      final (node, d) = pq.pop()!;
      if (node == target) break;
      if (!visited.add(node)) continue;
      for (final e in adj[node] ?? const <Edge>[]) {
        final nd = d + e.weight;
        if (nd < dist[e.to]) {
          dist[e.to] = nd;
          prev[e.to] = node;
          pq.push((e.to, nd));
        }
      }
    }
    if (dist[target].isInfinite) return const [];
    final path = <int>[];
    for (var curr = target; curr != -1; curr = prev[curr]) {
      path.add(curr);
    }
    return path.reversed.toList();
  }

  /// Bellman-Ford shortest paths from [source], supporting negative edge weights.
  ///
  /// Returns `null` if a negative-weight cycle is reachable from [source].
  static Map<int, double>? bellmanFord(
    List<Edge> edges,
    int source,
    int nodeCount,
  ) {
    if (nodeCount <= 0) return const {};
    RangeError.checkValueInInterval(source, 0, nodeCount - 1, 'source');
    _checkEdges(edges, nodeCount);
    final dist = List<double>.filled(nodeCount, double.infinity);
    dist[source] = 0;

    for (var i = 0; i < nodeCount - 1; i++) {
      var changed = false;
      for (final e in edges) {
        if (!dist[e.from].isInfinite && dist[e.from] + e.weight < dist[e.to]) {
          dist[e.to] = dist[e.from] + e.weight;
          changed = true;
        }
      }
      if (!changed) break;
    }

    for (final e in edges) {
      if (!dist[e.from].isInfinite && dist[e.from] + e.weight < dist[e.to]) {
        return null; // Negative cycle detected.
      }
    }
    return {for (var i = 0; i < nodeCount; i++) i: dist[i]};
  }

  /// Floyd-Warshall all-pairs shortest path matrix (`nodeCount x nodeCount`).
  ///
  /// Throws [ArgumentError] if any edge endpoint is out of range.
  static List<List<double>> floydWarshall(List<Edge> edges, int nodeCount) {
    _checkEdges(edges, nodeCount);
    final dist = List<List<double>>.generate(
      nodeCount,
      (i) => List<double>.generate(
        nodeCount,
        (j) => i == j ? 0.0 : double.infinity,
      ),
    );
    for (final e in edges) {
      if (e.weight < dist[e.from][e.to]) {
        dist[e.from][e.to] = e.weight;
      }
    }
    for (var k = 0; k < nodeCount; k++) {
      for (var i = 0; i < nodeCount; i++) {
        if (dist[i][k].isInfinite) continue;
        for (var j = 0; j < nodeCount; j++) {
          final viaK = dist[i][k] + dist[k][j];
          if (viaK < dist[i][j]) {
            dist[i][j] = viaK;
          }
        }
      }
    }
    return dist;
  }

  /// Prim's minimum spanning tree weight for an undirected graph.
  ///
  /// Returns total weight, or `null` if the graph is disconnected.
  /// Throws [ArgumentError] if any edge endpoint is out of range.
  static double? prim(List<Edge> edges, int nodeCount) {
    if (nodeCount <= 0) return 0;
    _checkEdges(edges, nodeCount);
    final adj = <int, List<Edge>>{};
    for (final e in edges) {
      adj.putIfAbsent(e.from, () => <Edge>[]).add(e);
      adj.putIfAbsent(e.to, () => <Edge>[]).add(Edge(e.to, e.from, e.weight));
    }
    final visited = <int>{0};
    final pq = _MinHeap<Edge>((a, b) => a.weight.compareTo(b.weight));
    for (final e in adj[0] ?? const <Edge>[]) {
      pq.push(e);
    }
    var total = 0.0;
    while (pq.isNotEmpty && visited.length < nodeCount) {
      final e = pq.pop()!;
      if (!visited.add(e.to)) continue;
      total += e.weight;
      for (final n in adj[e.to] ?? const <Edge>[]) {
        if (!visited.contains(n.to)) pq.push(n);
      }
    }
    return visited.length == nodeCount ? total : null;
  }

  /// Kruskal's minimum spanning tree for an undirected graph.
  ///
  /// Returns the selected [Edge]s, or `null` if the graph is disconnected.
  /// Throws [ArgumentError] if any edge endpoint is out of range.
  static List<Edge>? kruskal(List<Edge> edges, int nodeCount) {
    if (nodeCount <= 0) return const [];
    _checkEdges(edges, nodeCount);
    final sorted = List<Edge>.of(edges)
      ..sort((a, b) => a.weight.compareTo(b.weight));
    final dsu = DisjointSet(nodeCount);
    final mst = <Edge>[];
    for (final e in sorted) {
      if (dsu.union(e.from, e.to)) {
        mst.add(e);
        if (mst.length == nodeCount - 1) break;
      }
    }
    return dsu.componentCount == 1 ? mst : null;
  }

  /// Topological ordering of a directed acyclic graph (Kahn's algorithm).
  ///
  /// Returns `null` if the graph contains a cycle. Throws [ArgumentError] if
  /// any adjacency key or neighbor index is outside `[0, nodeCount)`.
  static List<int>? topologicalSort(Map<int, List<int>> adj, int nodeCount) {
    _checkAdjacency(adj, nodeCount);
    final inDegree = List<int>.filled(nodeCount, 0);
    for (final neighbors in adj.values) {
      for (final v in neighbors) {
        inDegree[v]++;
      }
    }
    final queue = Queue<int>();
    for (var i = 0; i < nodeCount; i++) {
      if (inDegree[i] == 0) queue.add(i);
    }
    final order = <int>[];
    while (queue.isNotEmpty) {
      final u = queue.removeFirst();
      order.add(u);
      for (final v in adj[u] ?? const <int>[]) {
        inDegree[v]--;
        if (inDegree[v] == 0) queue.add(v);
      }
    }
    return order.length == nodeCount ? order : null;
  }

  /// Returns `true` if the directed graph [adj] contains at least one cycle.
  static bool hasCycle(Map<int, List<int>> adj, int nodeCount) =>
      topologicalSort(adj, nodeCount) == null;

  /// Finds connected components of an undirected graph with [nodeCount] vertices.
  ///
  /// Throws [ArgumentError] if any adjacency key or neighbor index is outside
  /// `[0, nodeCount)`.
  static List<List<int>> connectedComponents(
    Map<int, List<int>> adj,
    int nodeCount,
  ) {
    _checkAdjacency(adj, nodeCount);
    final visited = <int>{};
    final components = <List<int>>[];
    for (var i = 0; i < nodeCount; i++) {
      if (visited.contains(i)) continue;
      final comp = <int>[];
      final queue = Queue<int>()..add(i);
      visited.add(i);
      while (queue.isNotEmpty) {
        final node = queue.removeFirst();
        comp.add(node);
        for (final neighbor in adj[node] ?? const <int>[]) {
          if (visited.add(neighbor)) queue.add(neighbor);
        }
      }
      components.add(comp);
    }
    return components;
  }
}

/// Internal min-heap priority queue.
class _MinHeap<T> {
  _MinHeap(this._compare);
  final int Function(T, T) _compare;
  final List<T> _data = [];

  bool get isNotEmpty => _data.isNotEmpty;

  void push(T item) {
    _data.add(item);
    _siftUp(_data.length - 1);
  }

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
