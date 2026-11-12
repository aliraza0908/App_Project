import 'package:flutter/material.dart';
import '../../core/editors.dart';

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});
  @override Widget build(BuildContext context) {
    return const AuthEditor(mode:'sign_up');
  }
}
