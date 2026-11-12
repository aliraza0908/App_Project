import 'package:flutter/material.dart';
import '../../core/editors.dart';

class ForgotPasswordPage extends StatelessWidget {
  const ForgotPasswordPage({super.key});
  @override Widget build(BuildContext context) {
    return const AuthEditor(mode:'forgot_password');
  }
}
