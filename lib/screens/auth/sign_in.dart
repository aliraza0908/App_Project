import 'package:flutter/material.dart';
import '../../core/editors.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});
  @override Widget build(BuildContext context) {
    return const AuthEditor(mode:'sign_in');
  }
}
