import 'package:flutter/foundation.dart';
import '../../../data/store.dart';

/// ViewModel (MVVM) for application views. State lives in the shared
/// [TalaashStore] (hydrated from Firestore); actions delegate to it,
/// which runs the ApplyToTarget / UpdateApplicationStatus use cases.
class ApplicationsViewModel extends ChangeNotifier {
  ApplicationsViewModel(this._store) {
    _store.addListener(notifyListeners);
  }
  final TalaashStore _store;

  List<TApplication> get applications => _store.applications;
  Map<int, String> get gigApplications => _store.gigApplications;

  void applyToProject(TProject project, String message) =>
      _store.apply(project, message);
  void applyToGig(TGig gig, String proposal) =>
      _store.applyToGig(gig, proposal);
  void updateStatus(TApplication application, String status) =>
      _store.updateApplication(application, status);

  @override
  void dispose() {
    _store.removeListener(notifyListeners);
    super.dispose();
  }
}
