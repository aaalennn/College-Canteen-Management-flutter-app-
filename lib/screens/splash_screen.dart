import 'dart:convert';
import 'package:canteen_food_app/screens/student_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import your home page
import 'package:canteen_food_app/screens/admin_bottom_navigation.dart';

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final Map<String, dynamic> foodCart = {};
  @override
  void initState() {
    super.initState();
    _navigateToHome();
  }

  void _navigateToHome() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool? isAdmin = prefs.getBool('isAdmin');
    String? studentId = prefs.getString('studentId');
    String? phoneNumber = prefs.getString('phoneNumber');
    String? foodCartString = prefs.getString('foodCart');
    Map<String, dynamic> foodCart = {};

    if (foodCartString != null) {
      foodCart = json.decode(foodCartString);
      //foodCart = decodedMap.map((key, value) => MapEntry(key, value as int));
    }
    await Future.delayed(Duration(seconds: 1), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (context) =>
                  (isAdmin == true)
                      ? AdminHome()
                      : BottomNavBarScreen(
                        studentId: studentId ?? "", // Example values
                        phoneNumber: phoneNumber ?? "",
                        foodCart: foodCart,
                      ),
        ), // Redirect to home
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Background color
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              "lib/assets/splash.png",
              width: 200,
              height: 200,
            ), // Splash image
            SizedBox(height: 20), // Space between image and text
            Text(
              "Canteen App",
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
