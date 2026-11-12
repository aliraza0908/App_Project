import 'package:flutter/material.dart';
import '../../core/editors.dart';

class PostProjectPage extends StatelessWidget {
  const PostProjectPage({super.key});
  @override Widget build(BuildContext context) {
    return const EntryEditor(mode:'post_project');
  }
}
