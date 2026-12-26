import '../entities/gig.dart';

/// Repository interface (domain layer) for gigs.
abstract class GigRepository {
  bool get isSignedIn;

  /// Real-time list of the signed-in user's own gigs (users/{uid}/gigs).
  Stream<List<Gig>> watchMyGigs();

  /// Real-time public listing (top-level gigs collection) for discovery.
  Stream<List<Gig>> watchPublicGigs();

  Future<void> addGig(Gig gig);
  Future<void> updateGig(Gig gig);
  Future<void> deleteGig(String id);
}
