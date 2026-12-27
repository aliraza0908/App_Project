import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    return EntryEditor(mode: 'edit_profile');
  }
}
