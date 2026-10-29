import 'package:flutter/material.dart';

import 'core/app_routes.dart';
import 'core/app_theme.dart';

void main() {
  runApp(const TalaashApp());
}

/// Poori app ka starting point.
/// Yahan sirf theme aur routes set hote hain.
class TalaashApp extends StatelessWidget {
  const TalaashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talaash',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}
