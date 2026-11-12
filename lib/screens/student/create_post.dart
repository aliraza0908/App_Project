import 'package:flutter/material.dart';
import '../../core/editors.dart';

class CreatePostPage extends StatelessWidget {
  const CreatePostPage({super.key});
  @override Widget build(BuildContext context) {
    return const EntryEditor(mode:'create_post');
  }
}
