import 'dart:convert';
import 'package:canteen_food_app/screens/admin_bottom_navigation.dart';
import 'package:canteen_food_app/screens/student_bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

class SignInPage extends StatefulWidget {
  @override
  _SignInPageState createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final TextEditingController studentIdController = TextEditingController();
  final TextEditingController phoneNumberController = TextEditingController();
  final TextEditingController passwordController =
      TextEditingController(); // 🔴 Password field for sign-in
  final TextEditingController registerPasswordController =
      TextEditingController(); // 🔴 Password field for registration
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  List<String> validStudentIds = [];
  bool studentIdValid = false;
  bool isRegistered = false;
  bool checkingStatus = false;
  bool isPasswordVisible = false;
  final Map<String, int> foodCart = {};

  @override
  void initState() {
    super.initState();
    loadStudentData();
  }

  Future<void> loadStudentData() async {
    String jsonString = await rootBundle.loadString(
      'lib/assets/student_data.json',
    );
    Map<String, dynamic> jsonData = jsonDecode(jsonString);
    setState(() {
      validStudentIds = List<String>.from(jsonData['students']);
    });
  }

  Future<void> checkStudentId() async {
    String studentId = studentIdController.text.trim();
    String password = passwordController.text.trim(); // Get entered password

    if (studentId.isEmpty || password.isEmpty) {
      showSnackBar("Please enter Student ID and Password.");
      return;
    }

    if (password.isEmpty || password.length < 6) {
      showSnackBar("Password must be at least 6 characters.");
      return;
    }

    setState(() {
      checkingStatus = true;
      studentIdValid = false;
      isRegistered = false;
    });

    if (!validStudentIds.contains(studentId)) {
      showSnackBar("Invalid Student ID.");
      setState(() => checkingStatus = false);
      return;
    }

    QuerySnapshot query =
        await firestore
            .collection('students')
            .where('studentId', isEqualTo: studentId)
            .get();

    if (query.docs.isNotEmpty) {
      DocumentSnapshot studentDoc = query.docs.first;
      String phoneNumber = studentDoc['phoneNumber'];
      String storedPassword =
          studentDoc['password']; // Retrieve stored password
      bool isAdmin =
          studentDoc.data() != null &&
          (studentDoc.data() as Map<String, dynamic>).containsKey('isAdmin') &&
          studentDoc['isAdmin'] == true;

      // 🔴 Check password match
      if (storedPassword != password) {
        showSnackBar("Incorrect Password. Try again.");
        setState(() => checkingStatus = false);
        return;
      }

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('studentId', studentId);
      await prefs.setString('phoneNumber', phoneNumber);
      await prefs.setBool('isAdmin', isAdmin);
      await prefs.setInt('loginTime', DateTime.now().millisecondsSinceEpoch);

      if (!isAdmin) {
        showSnackBar("Student already registered. Redirecting...");
      } else {
        showSnackBar("Logging in as Admin...");
      }

      Future.delayed(Duration(seconds: 2), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) =>
                    isAdmin
                        ? AdminHome()
                        : BottomNavBarScreen(
                          studentId: studentId, // Example values
                          phoneNumber: phoneNumber,
                          foodCart: foodCart,
                        ),
          ),
        );
      });

      setState(() {
        isRegistered = true;
        checkingStatus = false;
      });
      return;
    } else {
      showSnackBar("Please register yourself with a strong password.");
    }

    setState(() {
      studentIdValid = true;
      checkingStatus = false;
    });
  }

  Future<void> registerStudent() async {
    String studentId = studentIdController.text.trim();
    String phoneNumber = phoneNumberController.text.trim();
    String confirmPassword =
        registerPasswordController.text.trim(); // 🔴 Get password input
    String enteredPassword = passwordController.text.trim();

    if (phoneNumber.isEmpty || phoneNumber.length != 10) {
      showSnackBar("Enter a valid 10-digit phone number.");
      return;
    }

    if (confirmPassword.isEmpty || confirmPassword.length < 6) {
      showSnackBar("Password must be at least 6 characters.");
      return;
    }

    if (enteredPassword != confirmPassword) {
      showSnackBar("Password must match the entered password.");
      return;
    }

    QuerySnapshot query =
        await firestore
            .collection('students')
            .where('phoneNumber', isEqualTo: "+91$phoneNumber")
            .get();

    if (query.docs.isNotEmpty) {
      showSnackBar("A student is already registered with this Phone Number.");
      return;
    }

    await firestore.collection('students').doc("+91$phoneNumber").set({
      'phoneNumber': "+91$phoneNumber",
      'studentId': studentId,
      'password': confirmPassword, // 🔴 Save password in Firestore
    });

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('studentId', studentId);
    await prefs.setString('phoneNumber', "+91$phoneNumber");
    await prefs.setInt('loginTime', DateTime.now().millisecondsSinceEpoch);

    showSnackBar("Registration successful. Redirecting...");

    Future.delayed(Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (context) => BottomNavBarScreen(
                studentId: studentId,
                phoneNumber: phoneNumber,
                foodCart: foodCart,
              ),
        ),
      );
    });
  }

  void showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontSize: 16.0)),
        backgroundColor: Colors.black,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Card(
            elevation: 5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Student Sign In",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 20),

                  TextField(
                    controller: studentIdController,
                    decoration: InputDecoration(
                      labelText: "Enter Student ID",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  SizedBox(height: 10),

                  TextField(
                    controller: passwordController,
                    obscureText: !isPasswordVisible,
                    decoration: InputDecoration(
                      labelText: "Enter Password",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            isPasswordVisible = !isPasswordVisible;
                          });
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 10),

                  ElevatedButton(
                    onPressed: checkingStatus ? null : checkStudentId,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:
                        checkingStatus
                            ? CircularProgressIndicator(color: Colors.white)
                            : Text("Sign In", style: TextStyle(fontSize: 16)),
                  ),

                  if (studentIdValid && !isRegistered)
                    Column(
                      children: [
                        TextField(
                          controller: phoneNumberController,
                          decoration: InputDecoration(
                            labelText: "Enter Phone Number",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            prefixIcon: Icon(Icons.phone),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        SizedBox(height: 10),

                        TextField(
                          controller: registerPasswordController,
                          obscureText: false,
                          decoration: InputDecoration(
                            labelText: "Confirm Password",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            prefixIcon: Icon(Icons.lock),
                          ),
                        ),
                        SizedBox(height: 10),

                        ElevatedButton(
                          onPressed: registerStudent,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            "Register",
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
