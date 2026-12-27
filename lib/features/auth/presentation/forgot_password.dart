import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AuthEditor(mode: 'forgot_password');
  }
}
