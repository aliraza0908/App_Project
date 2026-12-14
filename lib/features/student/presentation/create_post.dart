import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class CreatePostPage extends StatelessWidget {
  const CreatePostPage({super.key});
  @override Widget build(BuildContext context) {
    return EntryEditor(mode:'create_post');
  }
}

