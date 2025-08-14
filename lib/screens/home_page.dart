import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
// import 'profile_screen.dart';
// import 'food_cart_screen.dart';
// import 'about_app_screen.dart';
import 'sign_in_page.dart';

class HomePage extends StatefulWidget {
  final Map<String, dynamic> foodCart;

  HomePage({required this.foodCart});
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final CollectionReference foodCollection = FirebaseFirestore.instance
      .collection('foods');

  String searchQuery = "";
  String? studentId;
  String? phoneNumber;
  Timer? _debounce;
  // 🛒 Cart for storing selected food items
  Map<String, dynamic> foodCart = {};

  // int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    foodCart = Map<String, dynamic>.from(widget.foodCart);
    _checkSession();
  }

  // ✅ Check session validity
  Future<void> _checkSession() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? storedStudentId = prefs.getString('studentId');
    String? storedPhoneNumber = prefs.getString('phoneNumber');
    String? jsonString = prefs.getString('foodCart'); // Retrieve stored JSON
    Map<String, dynamic> storedfoodCart =
        jsonString != null ? json.decode(jsonString) : {};
    int? loginTime = prefs.getInt('loginTime');

    if (storedStudentId == null ||
        storedPhoneNumber == null ||
        loginTime == null) {
      _redirectToSignIn();
      return;
    }

    int currentTime = DateTime.now().millisecondsSinceEpoch;
    if (currentTime - loginTime > 86400000) {
      await prefs.clear();
      _redirectToSignIn();
      return;
    }

    setState(() {
      studentId = storedStudentId;
      phoneNumber = storedPhoneNumber;
      foodCart = storedfoodCart;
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

  void _redirectToSignIn() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => SignInPage()),
    );
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(Duration(milliseconds: 500), () {
      setState(() {
        searchQuery = value.toLowerCase();
      });
    });
  }

  Future<void> saveFoodCart(Map<String, dynamic> foodCart) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String jsonString = json.encode(foodCart); // Convert Map to JSON
    await prefs.setString('foodCart', jsonString); // Save JSON string
    print("+++++++++++++++++++++++++$foodCart");
  }

  // 🛒 Add food to cart
  void _incrementFood(String foodId) async {
    DocumentSnapshot foodSnapshot = await foodCollection.doc(foodId).get();
    if (foodSnapshot.exists) {
      Map<String, dynamic> foodData =
          foodSnapshot.data() as Map<String, dynamic>;
      int maxQuantity =
          int.tryParse(foodData['quantity'] ?? '0') ??
          0; // Convert stored string to int

      setState(() {
        if ((foodCart[foodId] ?? 0) < maxQuantity) {
          foodCart[foodId] = (foodCart[foodId] ?? 0) + 1;
          saveFoodCart(foodCart);
        } else {
          showSnackBar("Stock available is only $maxQuantity");
        }
      });
    }
  }

  // 🛒 Remove food from cart
  void _decrementFood(String foodId) {
    setState(() {
      if (foodCart.containsKey(foodId) && foodCart[foodId]! > 0) {
        foodCart[foodId] = foodCart[foodId]! - 1;
        if (foodCart[foodId] == 0) {
          foodCart.remove(foodId);
        }
      }
      saveFoodCart(foodCart);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (studentId == null || phoneNumber == null) {
      return Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("Canteen Food", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // 🔍 Search Bar
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: "Search food...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: _onSearchChanged,
            ),
          ),

          // 📌 Food List from Firestore
          Expanded(
            child: StreamBuilder(
              stream: foodCollection.snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Failed to load food items."));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("No food available"));
                }

                var filteredDocs =
                    snapshot.data!.docs.where((doc) {
                      Map<String, dynamic> data =
                          doc.data() as Map<String, dynamic>;
                      return data['name'].toString().toLowerCase().contains(
                        searchQuery,
                      );
                    }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(child: Text("No matching food found"));
                }

                return ListView.builder(
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    Map<String, dynamic> data =
                        filteredDocs[index].data() as Map<String, dynamic>;
                    String foodId = filteredDocs[index].id;

                    return Card(
                      margin: EdgeInsets.symmetric(
                        vertical: 6.0,
                        horizontal: 12.0,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      color:
                          data['quantity'] == "0"
                              ? Colors.grey[300]
                              : Colors.white, // Change color
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            data['imageUrl'],
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder:
                                (context, error, stackTrace) => Icon(
                                  Icons.image,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Icon(
                              Icons.circle,
                              color:
                                  data['isVeg']
                                      ? Colors.green
                                      : Colors
                                          .red, // Veg = Green, Non-Veg = Red
                              size: 12,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                data['name'],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color:
                                      data['quantity'] == "0"
                                          ? Colors.red[700]
                                          : Colors.black, // Change text color
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          data['quantity'] == "0"
                              ? "Out of Stock" // Show "Out of Stock" when quantity is 0
                              : "₹${data['price']} | Qty: ${data['quantity']}",
                          style: TextStyle(
                            color:
                                data['quantity'] == 0
                                    ? Colors.red[700]
                                    : Colors.black87, // Change text color
                            fontWeight:
                                data['quantity'] == 0
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                          ),
                        ),
                        trailing:
                            data['quantity'] == "0"
                                ? SizedBox() // Hide buttons if out of stock
                                : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        Icons.remove,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _decrementFood(foodId),
                                    ),
                                    Text(
                                      '${foodCart[foodId] ?? 0}',
                                      style: TextStyle(fontSize: 18),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.add,
                                        color: Colors.green,
                                      ),
                                      onPressed: () => _incrementFood(foodId),
                                    ),
                                  ],
                                ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
