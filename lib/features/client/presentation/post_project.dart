import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class PostProjectPage extends StatelessWidget {
  const PostProjectPage({super.key});
  @override Widget build(BuildContext context) {
    return EntryEditor(mode:'post_project');
  }
}

