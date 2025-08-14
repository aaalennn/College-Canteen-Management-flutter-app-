import 'dart:convert';
import 'package:canteen_food_app/screens/sign_in_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  final String studentId;
  final String phoneNumber;
  final Map<String, dynamic> foodCart;

  ProfileScreen({
    required this.studentId,
    required this.phoneNumber,
    required this.foodCart,
  });

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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
    print("Corect value(needed value): $foodCart");
    if (storedStudentId == null ||
        storedPhoneNumber == null ||
        loginTime == null) {
      return;
    }
    setState(() {
      foodCart = jsonString != null ? json.decode(jsonString) : {};
      print("Correct value (needed value): $foodCart");
    });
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
        title: Text("Profile", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Student ID:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 5),
            Text(widget.studentId, style: TextStyle(fontSize: 16)),
            SizedBox(height: 20),
            Text(
              "Phone Number:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 5),
            Text(widget.phoneNumber, style: TextStyle(fontSize: 16)),
            SizedBox(height: 30),

            Text(
              "Your Cart Items",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),

            Expanded(
              child:
                  foodCart.isEmpty
                      ? Center(child: Text("Your cart is empty."))
                      : ListView.builder(
                        itemCount: foodCart.length,
                        itemBuilder: (context, index) {
                          String foodId = foodCart.keys.elementAt(index);
                          int quantity = foodCart[foodId]!;
                          return Card(
                            margin: EdgeInsets.symmetric(vertical: 6),
                            child: ListTile(
                              title: FutureBuilder<DocumentSnapshot>(
                                future:
                                    FirebaseFirestore.instance
                                        .collection('foods')
                                        .doc(foodId)
                                        .get(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return Text(
                                      "Loading...",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    );
                                  }
                                  if (!snapshot.hasData ||
                                      !snapshot.data!.exists) {
                                    return Text(
                                      "Unknown",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    );
                                  }

                                  String name =
                                      snapshot.data!['name'] ?? "Unknown";
                                  return Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                },
                              ),
                              subtitle: Text("Quantity: $quantity"),
                              trailing: Icon(Icons.fastfood),
                            ),
                          );
                        },
                      ),
            ),
            SizedBox(height: 30),

            Center(
              child: ElevatedButton(
                onPressed: () async {
                  SharedPreferences prefs =
                      await SharedPreferences.getInstance();
                  await prefs.clear();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => SignInPage()),
                  );
                },
                child: Text("Log Out"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
