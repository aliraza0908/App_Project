import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class CreatePostPage extends StatelessWidget {
  const CreatePostPage({super.key});
  @override
  Widget build(BuildContext context) {
    // Home shortcuts pass the kind ('Photo' / 'Project') so the form
    // opens with that type already selected.
    final arg = ModalRoute.of(context)?.settings.arguments;
    return EntryEditor(
      mode: 'create_post',
      initialKind: arg is String ? arg : null,
    );
  }
}
