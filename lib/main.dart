import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IniatoApp());
}

class IniatoApp extends StatelessWidget {
  const IniatoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Iniato',
      debugShowCheckedModeBanner: false,
      theme: IniatoTheme.themeData,
      home: const SplashScreen(),
    );
  }
}
