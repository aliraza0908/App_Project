import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class EditProjectPage extends StatelessWidget {
  const EditProjectPage({super.key});
  @override
  Widget build(BuildContext context) {
    return EntryEditor(mode: 'edit_project');
  }
}
