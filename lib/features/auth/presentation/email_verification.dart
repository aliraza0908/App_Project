import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class EmailVerificationPage extends StatelessWidget {
  const EmailVerificationPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AuthEditor(mode: 'email_verification');
  }
}
