import 'package:flutter/material.dart';
import '../../core/editors.dart';

class EmailVerificationPage extends StatelessWidget {
  const EmailVerificationPage({super.key});
  @override Widget build(BuildContext context) {
    return const AuthEditor(mode:'email_verification');
  }
}
