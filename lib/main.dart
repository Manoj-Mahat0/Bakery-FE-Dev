import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'New Bakery App',
      theme: ThemeData(primarySwatch: Colors.pink),
      home: SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
