import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const HotelLogApp());
}

class HotelLogApp extends StatelessWidget {
  const HotelLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hotel Booking & Housekeeping',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF00695C),
      ),
      home: const HomeScreen(),
    );
  }
}
