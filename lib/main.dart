import 'package:flutter/material.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.init();
  runApp(const TimelyBiteApp());
}

class TimelyBiteApp extends StatelessWidget {
  const TimelyBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Timely Bite',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ListenableBuilder(
        listenable: store,
        builder: (context, _) => store.user == null ? const LoginScreen() : const Shell(),
      ),
    );
  }
}
