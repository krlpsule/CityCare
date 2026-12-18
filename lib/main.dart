import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'citycare_screens.dart';

void main() {
  runApp(const CityCareApp());
}

class CityCareApp extends StatelessWidget {
  const CityCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CityCare',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kGreen,
          primary: kNavy,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const MainShell(),
    );
  }
}