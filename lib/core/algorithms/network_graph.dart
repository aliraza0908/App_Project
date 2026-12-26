import 'dart:collection';

/// Graph + BFS over the real `follows/{followerId_targetId}` edges.
///
/// Why a graph: "people you may know" is a shortest-path question —
/// who sits two hops away from me, and through whom? BFS visits
/// nodes level by level, so the first time we reach a person is via
/// the shortest path, and every level-1 node that also points at
/// them is a genuine mutual connection we can name/count.
///
/// DSA choices, deliberately:
/// - Adjacency is a HashMap of String to Set of String: O(1) neighbour
///   lookup per node, and the Set dedupes repeated edges for free.
/// - The BFS frontier is a Queue (FIFO) — that ordering is exactly
///   what makes BFS explore degree 1 fully before degree 2.
/// - `visited` / `mutuals` are HashMap/Set so each person is
///   enqueued once: total work is O(V + E), never O(V^2).
class NetworkGraph {
  NetworkGraph._(this._adjacency);

  /// Builds the directed follow graph from (followerId, targetId)
  /// edges. Self-loops and empty ids are dropped; duplicate edges
  /// collapse inside the neighbour Set.
  factory NetworkGraph.fromEdges(Iterable<(String, String)> edges) {
    final adjacency = <String, Set<String>>{};
    for (final (from, to) in edges) {
      if (from.isEmpty || to.isEmpty || from == to) continue;
      adjacency.putIfAbsent(from, () => <String>{}).add(to);
      adjacency.putIfAbsent(to, () => <String>{});
    }
    return NetworkGraph._(adjacency);
  }

  final Map<String, Set<String>> _adjacency;

  /// People [uid] directly follows (degree 1). Empty when unknown.
  Set<String> neighboursOf(String uid) =>
      Set.unmodifiable(_adjacency[uid] ?? const <String>{});

  bool contains(String uid) => _adjacency.containsKey(uid);
  int get nodeCount => _adjacency.length;

  /// Breadth-first search from [startUid] up to [maxDegree] hops.
  ///
  /// Returns uid -> degree (shortest distance) for every reached
  /// person except the start node itself. BFS guarantees the degree
  /// recorded first is the shortest one.
  Map<String, int> bfsDegrees(String startUid, {int maxDegree = 2}) {
    final degree = <String, int>{startUid: 0};
    final queue = Queue<(String, int)>()..add((startUid, 0));
    while (queue.isNotEmpty) {
      final (node, depth) = queue.removeFirst();
      if (depth >= maxDegree) continue;
      for (final next in _adjacency[node] ?? const <String>{}) {
        if (degree.containsKey(next)) continue; // already shortest
        degree[next] = depth + 1;
        queue.add((next, depth + 1));
      }
    }
    degree.remove(startUid);
    return degree;
  }

  /// 2nd-degree suggestions for [myUid]: people followed by people
  /// I follow, excluding myself and people I already follow.
  ///
  /// Each result carries the exact mutual intermediaries (my direct
  /// follows who follow the candidate), so the UI can honestly say
  /// "2 mutual connections" instead of inventing a number. Sorted
  /// by mutual count desc, then uid for a stable order.
  List<SecondDegreeSuggestion> secondDegreeSuggestions(String myUid) {
    final direct = neighboursOf(myUid);
    if (direct.isEmpty) return const [];

    // BFS layering: degree 1 = direct, degree 2 = candidates.
    final degrees = bfsDegrees(myUid, maxDegree: 2);

    // HashMap uid -> Set of intermediaries: one pass over the edges
    // out of my direct follows counts every mutual exactly once.
    final mutuals = <String, Set<String>>{};
    for (final intermediary in direct) {
      for (final candidate in _adjacency[intermediary] ?? const <String>{}) {
        if (candidate == myUid || direct.contains(candidate)) continue;
        if (degrees[candidate] != 2) continue;
        mutuals.putIfAbsent(candidate, () => <String>{}).add(intermediary);
      }
    }

    final out =
        mutuals.entries
            .map(
              (e) => SecondDegreeSuggestion(
                uid: e.key,
                mutualUids: Set.unmodifiable(e.value),
              ),
            )
            .toList()
          // Sorting is right here: the candidate set is small and the
          // UI wants the full ranked list, not just a top-K slice.
          ..sort((a, b) {
            final byMutuals = b.mutualCount.compareTo(a.mutualCount);
            return byMutuals != 0 ? byMutuals : a.uid.compareTo(b.uid);
          });
    return out;
  }

  /// How many of [myUid]'s direct follows also follow [otherUid].
  /// O(degree) Set lookups instead of scanning every edge.
  int mutualCount(String myUid, String otherUid) {
    var count = 0;
    for (final intermediary in neighboursOf(myUid)) {
      if ((_adjacency[intermediary] ?? const <String>{}).contains(otherUid)) {
        count++;
      }
    }
    return count;
  }
}

/// One 2nd-degree person plus the mutual connections behind them.
class SecondDegreeSuggestion {
  const SecondDegreeSuggestion({required this.uid, required this.mutualUids});
  final String uid;
  final Set<String> mutualUids;
  int get mutualCount => mutualUids.length;
}

/// A binary min-heap used as a bounded PriorityQueue for top-K
/// selection.
///
/// Why not `list.sort()` + `take(k)`? Sorting ranks everybody —
/// O(n log n). When the UI only shows the best K (e.g. 10 people,
/// 10 talent matches) a size-K min-heap keeps just the current
/// winners: each new item is compared with the weakest winner at
/// the root and only replaces it when better, for O(n log k) time
/// and O(k) memory. [compare] defines "better": a negative result
/// means [a] ranks ahead of [b] (same convention as List.sort).
class TopK<T> {
  TopK(this.k, this._compare);
  final int k;
  final Comparator<T> _compare;
  final List<T> _heap = [];

  int get length => _heap.length;

  void add(T item) {
    if (k <= 0) return;
    if (_heap.length < k) {
      _heap.add(item);
      _siftUp(_heap.length - 1);
    } else if (_compare(item, _heap.first) < 0) {
      // Better than the weakest current winner: evict the root.
      _heap[0] = item;
      _siftDown(0);
    }
  }

  void addAll(Iterable<T> items) {
    for (final item in items) {
      add(item);
    }
  }

  /// The selected winners, best first. Sorting only the K survivors
  /// is O(k log k) — the expensive full sort is what we avoided.
  List<T> get sorted => List<T>.of(_heap)..sort(_compare);

  // Heap invariant: every parent ranks AFTER its children (it is
  // the weaker item), so the root is always the weakest winner.
  void _siftUp(int i) {
    while (i > 0) {
      final parent = (i - 1) ~/ 2;
      if (_compare(_heap[i], _heap[parent]) <= 0) break;
      _swap(i, parent);
      i = parent;
    }
  }

  void _siftDown(int i) {
    while (true) {
      final left = i * 2 + 1;
      final right = left + 1;
      var weakest = i;
      if (left < _heap.length && _compare(_heap[left], _heap[weakest]) > 0) {
        weakest = left;
      }
      if (right < _heap.length && _compare(_heap[right], _heap[weakest]) > 0) {
        weakest = right;
      }
      if (weakest == i) break;
      _swap(i, weakest);
      i = weakest;
    }
  }

  void _swap(int a, int b) {
    final tmp = _heap[a];
    _heap[a] = _heap[b];
    _heap[b] = tmp;
  }
}

/// Convenience: the best [k] of [items] under [compare], via [TopK].
List<T> topK<T>(Iterable<T> items, int k, Comparator<T> compare) =>
    (TopK<T>(k, compare)..addAll(items)).sorted;
