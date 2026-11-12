import 'package:flutter/material.dart';
import '../../core/editors.dart';

class EditProjectPage extends StatelessWidget {
  const EditProjectPage({super.key});
  @override Widget build(BuildContext context) {
    return const EntryEditor(mode:'edit_project');
  }
}
