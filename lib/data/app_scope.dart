import 'package:flutter/material.dart';
import '../features/applications/presentation/applications_view_model.dart';
import '../features/auth/presentation/auth_view_model.dart';
import '../features/gigs/presentation/gigs_view_model.dart';
import '../features/messages/presentation/messages_view_model.dart';
import 'store.dart';

/// Inherited scope exposing the store and the feature ViewModels to
/// views. Which concrete repositories/ViewModels exist is decided in
/// main.dart (the composition root) — dependency injection by hand.
class TalaashScope extends InheritedNotifier<TalaashStore> {
  const TalaashScope({
    super.key,
    required TalaashStore store,
    required this.authViewModel,
    required this.gigsViewModel,
    required this.applicationsViewModel,
    required this.messagesViewModel,
    required super.child,
  }) : super(notifier: store);

  final AuthViewModel authViewModel;
  final GigsViewModel gigsViewModel;
  final ApplicationsViewModel applicationsViewModel;
  final MessagesViewModel messagesViewModel;

  static TalaashScope _scope(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TalaashScope>();
    assert(scope != null, 'TalaashScope missing');
    return scope!;
  }

  static TalaashStore of(BuildContext context) => _scope(context).notifier!;
  static AuthViewModel auth(BuildContext context) =>
      _scope(context).authViewModel;
  static GigsViewModel gigs(BuildContext context) =>
      _scope(context).gigsViewModel;
  static ApplicationsViewModel applications(BuildContext context) =>
      _scope(context).applicationsViewModel;
  static MessagesViewModel messages(BuildContext context) =>
      _scope(context).messagesViewModel;
}
