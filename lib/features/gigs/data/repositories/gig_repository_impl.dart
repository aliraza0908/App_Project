import '../../domain/entities/gig.dart';
import '../../domain/repositories/gig_repository.dart';
import '../datasources/gig_firestore_datasource.dart';

/// Repository implementation: domain interface on the outside,
/// Firestore datasource on the inside.
class GigRepositoryImpl implements GigRepository {
  GigRepositoryImpl(this._datasource);
  final GigFirestoreDatasource _datasource;

  @override
  bool get isSignedIn => _datasource.isSignedIn;
  @override
  Stream<List<Gig>> watchMyGigs() => _datasource.watchMyGigs();
  @override
  Stream<List<Gig>> watchPublicGigs() => _datasource.watchPublicGigs();
  @override
  Future<void> addGig(Gig gig) => _datasource.addGig(gig);
  @override
  Future<void> updateGig(Gig gig) => _datasource.updateGig(gig);
  @override
  Future<void> deleteGig(String id) => _datasource.deleteGig(id);
}
