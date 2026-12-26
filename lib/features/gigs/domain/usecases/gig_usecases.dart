import '../entities/gig.dart';
import '../repositories/gig_repository.dart';

/// Use cases: one class per business action over [GigRepository].
class WatchMyGigs {
  const WatchMyGigs(this._repository);
  final GigRepository _repository;
  Stream<List<Gig>> call() => _repository.watchMyGigs();
}

class CreateGig {
  const CreateGig(this._repository);
  final GigRepository _repository;
  Future<void> call(Gig gig) => _repository.addGig(gig);
}

class UpdateGig {
  const UpdateGig(this._repository);
  final GigRepository _repository;
  Future<void> call(Gig gig) => _repository.updateGig(gig);
}

class DeleteGig {
  const DeleteGig(this._repository);
  final GigRepository _repository;
  Future<void> call(String id) => _repository.deleteGig(id);
}
