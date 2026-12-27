import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class SignInPage extends StatelessWidget {
  const SignInPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AuthEditor(mode: 'sign_in');
  }
}
