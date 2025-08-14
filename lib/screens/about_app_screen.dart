import 'dart:convert';
import 'package:canteen_food_app/screens/sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AboutAppScreen extends StatefulWidget {
  final String studentId;
  final String phoneNumber;
  final Map<String, dynamic> foodCart;

  AboutAppScreen({
    required this.studentId,
    required this.phoneNumber,
    required this.foodCart,
  });

  @override
  State<AboutAppScreen> createState() => _AboutAppScreenState();
}

class _AboutAppScreenState extends State<AboutAppScreen> {
  Map<String, dynamic> foodCart = {};

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  // ✅ Check session validity
  Future<void> _checkSession() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? storedStudentId = prefs.getString('studentId');
    String? storedPhoneNumber = prefs.getString('phoneNumber');
    String? jsonString = prefs.getString('foodCart'); // Retrieve stored JSON
    foodCart = jsonString != null ? json.decode(jsonString) : {};
    int? loginTime = prefs.getInt('loginTime');

    if (storedStudentId == null ||
        storedPhoneNumber == null ||
        loginTime == null) {
      return;
    }

    int currentTime = DateTime.now().millisecondsSinceEpoch;
    if (currentTime - loginTime > 86400000) {
      await prefs.clear();
      _redirectToSignIn();
      return;
    }
  }

  void _redirectToSignIn() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => SignInPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("About App", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Canteen Food Ordering App",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              "This app allows students to order food from the canteen easily. "
              "Browse the available items, add them to your cart, and place your order with just a few taps!",
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 20),
            Text(
              "Version: 1.0.0",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              "Developed by: Your Team Name",
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
