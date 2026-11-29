import 'package:flutter/material.dart';
import 'screens/login_page.dart';

void main() {
  runApp(const AtkStoreApp());
}

class AtkStoreApp extends StatelessWidget {
  const AtkStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ATK Store',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2457C5),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF2457C5),
          foregroundColor: Colors.white,
        ),
      ),
      home: const LoginPage(),
    );
  }
}
