import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase initialize
  try {
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase connected: ${app.options.projectId}');
  } catch (e) {
    debugPrint('Firebase initialize error: $e');
  }

  final store = TalaashStore();
  await store.loadSnapshot();
  runApp(TalaashApp(store: store));
}

class TalaashApp extends StatefulWidget {
  const TalaashApp({super.key, this.store});
  final TalaashStore? store;
  @override
  State<TalaashApp> createState() => _TalaashAppState();
}

class _TalaashAppState extends State<TalaashApp> {
  late final TalaashStore store = widget.store ?? TalaashStore();

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TalaashScope(
    store: store,
    child: MaterialApp(
      title: 'Talaash | Your next opportunity',
      debugShowCheckedModeBanner: false,
      theme: Pal.theme,
      initialRoute: '/splash',
      routes: Nav.routes,
    ),
  );
}