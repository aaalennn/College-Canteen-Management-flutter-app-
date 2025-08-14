import 'dart:convert';
import 'package:canteen_food_app/screens/admin_bottom_navigation.dart';
import 'package:canteen_food_app/screens/splash_screen.dart';
import 'package:canteen_food_app/screens/student_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:canteen_food_app/screens/sign_in_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(MyApp()); // ✅ Run MyApp instead of MaterialApp directly
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<Widget> _determineStartScreen() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? studentId = prefs.getString('studentId');
    String? phoneNumber = prefs.getString('phoneNumber');
    String? foodCartString = prefs.getString('foodCart');
    bool? isAdmin = prefs.getBool('isAdmin');
    Map<String, dynamic> foodCart = {};

    if (foodCartString != null) {
      foodCart = json.decode(foodCartString);
      //foodCart = decodedMap.map((key, value) => MapEntry(key, value as int));
    }

    await Future.delayed(Duration(seconds: 2)); // Simulate splash delay

    if (isAdmin == true) {
      return AdminHome();
    }

    if (studentId != null && phoneNumber != null) {
      return BottomNavBarScreen(
        studentId: studentId, // Example values
        phoneNumber: phoneNumber,
        foodCart: foodCart,
      );
    } else {
      return SignInPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Canteen Food Availability',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: FutureBuilder<Widget>(
        future: _determineStartScreen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return SplashScreen(); // ✅ Show splash while deciding
          } else {
            return snapshot.data ?? SignInPage();
          }
        },
      ),
    );
  }
}
