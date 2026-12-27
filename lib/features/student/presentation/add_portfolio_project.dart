import 'package:flutter/material.dart';
import '../../../shared/widgets/editors.dart';

class AddPortfolioProjectPage extends StatelessWidget {
  const AddPortfolioProjectPage({super.key});
  @override
  Widget build(BuildContext context) {
    return EntryEditor(mode: 'add_portfolio_project');
  }
}
