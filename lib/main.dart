import 'package:flutter/material.dart';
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
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
        useMaterial3: true,
      ),
      home: const CityCareHomeScreen(),
    );
  }
}