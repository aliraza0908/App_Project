import '../core/algorithms/network_graph.dart';
import 'firestore_base.dart';

/// Streams the real follow graph (`follows/{followerId_targetId}`,
/// readable by signed-in users) as a [NetworkGraph] so people
/// suggestions can run BFS for 2nd-degree connections with genuine
/// mutual counts. Best-effort like [MemberDirectory]: when Firebase
/// is unavailable callers get an empty graph and suggestions fall
/// back to skills/institute signals only — never invented mutuals.
class NetworkRepository extends FirestoreRepository {
  NetworkRepository._();
  static final NetworkRepository instance = NetworkRepository._();

  Stream<NetworkGraph> watchGraph() {
    try {
      return db.collection('follows').limit(500).snapshots().map((snap) {
        return NetworkGraph.fromEdges(
          snap.docs.map((d) {
            final data = d.data();
            return (
              data['followerId'] as String? ?? '',
              data['targetId'] as String? ?? '',
            );
          }),
        );
      });
    } catch (_) {
      return const Stream.empty();
    }
  }
}
