import 'package:flutter/material.dart';
import '../../core/editors.dart';

class CreateGigPage extends StatelessWidget {
  const CreateGigPage({super.key});
  @override Widget build(BuildContext context) {
    return const EntryEditor(mode:'create_gig');
  }
}
