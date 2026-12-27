import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AuthEditor(mode: 'sign_up');
  }
}
