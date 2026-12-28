import 'package:flutter/foundation.dart';
import '../data/datasources/gig_firestore_datasource.dart';
import '../domain/entities/gig.dart';
import '../domain/repositories/gig_repository.dart';
import '../domain/usecases/gig_usecases.dart';

/// ViewModel (MVVM) for My Gigs / Gig Form views. Views render state
/// and forward actions; business actions go through use cases.
class GigsViewModel extends ChangeNotifier {
  // Builds the gig use cases once around the injected repository; incorrect
  // wiring can send screen actions to the wrong data source.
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
  // Streams the current user's gigs so the list can track repository changes;
  // replacing it with a one-time read can leave the screen stale.
  Stream<List<Gig>> watchMyGigs() => _watchMyGigs();
  // Creates a gig through the domain use case; bypassing it can skip shared
  // validation and repository behavior.
  Future<void> createGig(Gig gig) => _createGig(gig);
  // Updates gig details through the use case; direct writes can diverge from
  // the app's normal update rules.
  Future<void> updateGig(Gig gig) => _updateGig(gig);
  // Deletes a gig through the repository-backed use case; omitting this path
  // can leave deleted listings visible to other users.
  Future<void> deleteGig(String id) => _deleteGig(id);

  /// Pause/resume straight from the My Gigs card. Paused gigs leave
  /// the public discovery mirror (watchPublicGigs filters isActive).
  Future<void> setGigActive(Gig gig, bool active) =>
      _updateGig(gig.copyWith(isActive: active));

  static String friendlyMessage(Object error) =>
      GigFirestoreDatasource.friendlyMessage(error);
}
