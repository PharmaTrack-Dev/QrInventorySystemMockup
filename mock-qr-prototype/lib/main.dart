// =====================================================================
// main.dart  -  where the app starts.
//
// This is a CLICKABLE MOCK. It does not use the camera, the internet or
// the real backend. "Scanning" picks a random fake item. The goal is to
// see how the screens and flow will feel before we build the real thing.
//
// Run it in a browser:   flutter run -d chrome
// =====================================================================

import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const QrInventoryApp());
}

class QrInventoryApp extends StatelessWidget {
  const QrInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Inventory (Mock)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // One seed color; Material 3 builds the whole palette from it.
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
