import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';

void main() {
  runApp(const TripBudgeterApp());
}

class TripBudgeterApp extends StatelessWidget {
  const TripBudgeterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "TripBudgeter",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
      ),
      initialRoute: "/splash",
      routes: {
        "/splash": (context) => const SplashScreen(),
        "/home": (context) => const HomeScreen(),
        "/profile": (context) => const ProfileScreen(),
        
      },
    );
  }
}
