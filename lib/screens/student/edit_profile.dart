import 'package:flutter/material.dart';
import '../../core/editors.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});
  @override Widget build(BuildContext context) {
    return const EntryEditor(mode:'edit_profile');
  }
}
