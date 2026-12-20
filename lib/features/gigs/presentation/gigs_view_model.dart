import 'package:flutter/foundation.dart';
import '../data/datasources/gig_firestore_datasource.dart';
import '../domain/entities/gig.dart';
import '../domain/repositories/gig_repository.dart';
import '../domain/usecases/gig_usecases.dart';

/// ViewModel (MVVM) for My Gigs / Gig Form views. Views render state
/// and forward actions; business actions go through use cases.
class GigsViewModel extends ChangeNotifier {
  GigsViewModel(this._repository)
      : _watchMyGigs = WatchMyGigs(_repository),
        _createGig = CreateGig(_repository),
        _updateGig = UpdateGig(_repository),
        _deleteGig = DeleteGig(_repository);
  final GigRepository _repository;
  final WatchMyGigs _watchMyGigs;
  final CreateGig _createGig;
  final UpdateGig _updateGig;
  final DeleteGig _deleteGig;

  bool get isSignedIn => _repository.isSignedIn;
  Stream<List<Gig>> watchMyGigs() => _watchMyGigs();
  Future<void> createGig(Gig gig) => _createGig(gig);
  Future<void> updateGig(Gig gig) => _updateGig(gig);
  Future<void> deleteGig(String id) => _deleteGig(id);

  /// Pause/resume straight from the My Gigs card. Paused gigs leave
  /// the public discovery mirror (watchPublicGigs filters isActive).
  Future<void> setGigActive(Gig gig, bool active) =>
      _updateGig(gig.copyWith(isActive: active));

  static String friendlyMessage(Object error) =>
      GigFirestoreDatasource.friendlyMessage(error);
}
