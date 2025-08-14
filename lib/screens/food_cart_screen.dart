import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:canteen_food_app/screens/order_summary.dart';
import 'package:canteen_food_app/screens/sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FoodCartScreen extends StatefulWidget {
  final String studentId;
  final String phoneNumber;
  final Map<String, dynamic> foodCart;

  FoodCartScreen({
    required this.studentId,
    required this.phoneNumber,
    required this.foodCart,
  });

  @override
  _FoodCartScreenState createState() => _FoodCartScreenState();
}

class _FoodCartScreenState extends State<FoodCartScreen> {
  Map<String, dynamic> foodCart = {};
  var foodCartResetCheck = 0;
  Map<String, double> foodPrices = {};
  List<Map<String, dynamic>> userOrders = []; // Stores user orders
  bool isProcessing = false;
  StreamSubscription<QuerySnapshot>? _ordersSubscription; // To manage listener

  @override
  void initState() {
    super.initState();
    _fetchFoodPrices();
    _listenToUserOrders(); // 🔹 Start listening to orders in real time
    _checkSession();
  }

  // ✅ Real-time Firestore listener for orders
  void _listenToUserOrders() {
    _ordersSubscription = FirebaseFirestore.instance
        .collection('orders')
        .where('userId', isEqualTo: widget.studentId)
        .where('status', isEqualTo: "order placed")
        .snapshots()
        .listen((querySnapshot) {
          List<Map<String, dynamic>> orders =
              querySnapshot.docs.map((doc) {
                Map<String, dynamic> data = doc.data();
                return {
                  "id": doc.id,
                  "pin": data["pin"],
                  "totalAmount":
                      data["bill"] != null
                          ? json.decode(data["bill"])["totalAmount"] ?? 0
                          : 0,
                  "bill": data["bill"],
                };
              }).toList();

          if (mounted) {
            setState(() {
              userOrders = orders;
            });
          }
        });
  }

  // ✅ Stop listening when widget is disposed
  @override
  void dispose() {
    _ordersSubscription?.cancel(); // 🔹 Avoid memory leaks
    super.dispose();
  }

  // ✅ Fetch food prices from Firestore
  Future<void> _fetchFoodPrices() async {
    CollectionReference foodCollection = FirebaseFirestore.instance.collection(
      'foods',
    );

    QuerySnapshot snapshot = await foodCollection.get();
    Map<String, double> prices = {};

    for (var doc in snapshot.docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      double price =
          (data['price'] is int)
              ? (data['price'] as int).toDouble()
              : data['price'] as double;
      prices[doc.id] = price;
    }
    if (mounted) {
      setState(() {
        foodPrices = prices;
      });
    }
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
        loginTime == null)
      return;

    int currentTime = DateTime.now().millisecondsSinceEpoch;
    if (currentTime - loginTime > 86400000) {
      await prefs.clear();
      _redirectToSignIn();
    }
  }

  void _redirectToSignIn() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => SignInPage()),
    );
  }

  // ✅ Fetch user orders where status = "order placed"
  Future<void> _fetchUserOrders() async {
    QuerySnapshot querySnapshot =
        await FirebaseFirestore.instance
            .collection('orders')
            .where(
              'userId',
              isEqualTo: widget.studentId,
            ) // Get only this user's orders
            .where('status', isEqualTo: "order placed") // Only pending orders
            .get();

    List<Map<String, dynamic>> orders =
        querySnapshot.docs.map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          return {
            "id": doc.id, // Order document ID
            "pin": data["pin"], // 4-digit order PIN
            "totalAmount":
                data["bill"] != null
                    ? json.decode(data["bill"])["totalAmount"] ?? 0
                    : 0, // Extract total amount from bill JSON
            "bill": data["bill"].toString(),
          };
        }).toList();

    if (mounted) {
      setState(() {
        userOrders = orders;
      });
    }
  }

  // ✅ Calculate total amount
  double getTotalAmount() {
    print(userOrders);
    double total = 0;
    foodCart.forEach((foodId, quantity) {
      double price = foodPrices[foodId] ?? 0.0;
      int qty =
          quantity is int ? quantity : int.tryParse(quantity.toString()) ?? 0;
      total += price * qty;
    });
    print(total);
    return total;
  }

  /// ✅ Confirm Payment & Place Order
  Future<void> _confirmPayment() async {
    setState(() {
      isProcessing = true;
    });

    await Future.delayed(Duration(seconds: 3)); // Simulate processing

    CollectionReference ordersCollection = FirebaseFirestore.instance
        .collection('orders');
    CollectionReference foodsCollection = FirebaseFirestore.instance.collection(
      'foods',
    );

    int pin = 1000 + Random().nextInt(9000); // Generate 4-digit PIN

    Map<String, dynamic> billDetails = {
      "studentId": widget.studentId,
      "phoneNumber": widget.phoneNumber,
      "items": foodCart.map((foodId, qty) {
        return MapEntry(foodId, {
          "quantity": qty,
          "price": foodPrices[foodId],
          "total": foodPrices[foodId] ?? 0 * qty,
        });
      }),
      "totalAmount": getTotalAmount(),
      "timestamp": DateTime.now().toIso8601String(),
    };
    String billJson = json.encode(billDetails);
    // 🔹 Start Firestore batch for atomic updates
    WriteBatch batch = FirebaseFirestore.instance.batch();

    // 🔹 Subtract stock for each ordered item
    for (String foodId in foodCart.keys) {
      int orderedQuantity = foodCart[foodId] ?? 0;

      DocumentReference foodDocRef = foodsCollection.doc(foodId);
      DocumentSnapshot foodDoc = await foodDocRef.get();

      if (foodDoc.exists && foodDoc.data() != null) {
        int currentStock = (int.parse(foodDoc['quantity']));
        int updatedStock = (currentStock - orderedQuantity).clamp(
          0,
          currentStock,
        );

        // Update food quantity in batch
        batch.update(foodDocRef, {'quantity': updatedStock.toString()});
      }
    }

    // 🔹 Store order in Firestore
    DocumentReference orderRef = ordersCollection.doc();
    batch.set(orderRef, {
      "pin": pin,
      "userId": widget.studentId,
      "bill": billJson,
      "status": "order placed", // ✅ Initial status
    });

    // 🔹 Commit batch updates (order + stock updates)
    await batch.commit();

    print("✅ Order placed with PIN: $pin and stock updated!");

    // 🔹 Clear cart after successful order
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('foodCart', json.encode({}));

    setState(() {
      foodCart.clear();
    });

    await _fetchUserOrders(); // Refresh orders list

    setState(() {
      isProcessing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    double totalAmount = getTotalAmount();
    return Scaffold(
      appBar: AppBar(title: Text("Food Cart")),
      body: Column(
        children: [
          // 🔹 Food Cart List
          Expanded(
            child: ListView.builder(
              itemCount: foodCart.length,
              itemBuilder: (context, index) {
                String foodId = foodCart.keys.elementAt(index);
                int quantity = foodCart[foodId]!;
                double price = foodPrices[foodId] ?? 0.0;
                double total = price * quantity;
                Map<String, String> foodNamesCache = {};
                return Card(
                  margin: EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: FutureBuilder<DocumentSnapshot>(
                      future:
                          foodNamesCache.containsKey(foodId)
                              // ignore: null_argument_to_non_null_type
                              ? Future.value(null) // Use cached value
                              : FirebaseFirestore.instance
                                  .collection('foods')
                                  .doc(foodId)
                                  .get(),
                      builder: (context, snapshot) {
                        if (foodNamesCache.containsKey(foodId)) {
                          return Text(
                            foodNamesCache[foodId]!,
                            style: TextStyle(fontWeight: FontWeight.w800),
                          );
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Text(
                            "Loading...",
                            style: TextStyle(fontWeight: FontWeight.w800),
                          );
                        }

                        if (!snapshot.hasData || !snapshot.data!.exists) {
                          return Text(
                            "Unknown",
                            style: TextStyle(fontWeight: FontWeight.w800),
                          );
                        }

                        String name = snapshot.data!['name'] ?? "Unknown";
                        foodNamesCache[foodId] = name; // Cache the name
                        return Text(
                          name,
                          style: TextStyle(fontWeight: FontWeight.w800),
                        );
                      },
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Price: ₹$price"),
                        Text("Quantity: $quantity"),
                        Text("Total: ₹$total"),
                      ],
                    ),
                    trailing: Icon(Icons.fastfood),
                  ),
                );
              },
            ),
          ),

          // 🔹 Display Orders with "order placed" Status
          if (userOrders.isNotEmpty)
            Padding(
              padding: EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Your Pending Orders",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Container(
                    height: 150,
                    child: Builder(
                      builder: (context) {
                        userOrders.sort((a, b) {
                          try {
                            DateTime timeA = DateTime.parse(
                              json.decode(a["bill"])["timestamp"],
                            );
                            DateTime timeB = DateTime.parse(
                              json.decode(b["bill"])["timestamp"],
                            );
                            return timeB.compareTo(
                              timeA,
                            ); // Latest orders first
                          } catch (e) {
                            print("Sorting error: $e");
                            return 0; // Keep order unchanged in case of error
                          }
                        });

                        return ListView.builder(
                          itemCount: userOrders.length,
                          itemBuilder: (context, index) {
                            var order = userOrders[index];
                            return Card(
                              margin: EdgeInsets.symmetric(vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blueAccent,
                                  child: Text(
                                    order["pin"].toString(),
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                                title: Text(
                                  "Total: ₹${order["totalAmount"].toStringAsFixed(2)}",
                                ),
                                subtitle: Text("Status: Order Placed"),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) => OrderSummaryScreen(
                                            orderId: order["id"],
                                          ),
                                    ),
                                  );
                                },
                                trailing: Text(
                                  order['bill'] != null
                                      ? (() {
                                        try {
                                          Map<String, dynamic> billData = json
                                              .decode(order['bill']);
                                          if (billData.containsKey(
                                            'timestamp',
                                          )) {
                                            DateTime timestamp = DateTime.parse(
                                              billData['timestamp'],
                                            );
                                            return DateFormat(
                                              'dd MMM yyyy, hh:mm a',
                                            ).format(timestamp);
                                          }
                                        } catch (e) {
                                          print("Error parsing timestamp: $e");
                                        }
                                        return "No Timestamp";
                                      })()
                                      : "No Timestamp",
                                  style: TextStyle(color: Colors.grey),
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
            ),

          // 🔹 Total Amount & Confirm Payment Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text(
                  "Total: ₹${totalAmount.toStringAsFixed(2)}",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 16),
                ElevatedButton(
                  onPressed:
                      isProcessing || foodCart.isEmpty ? null : _confirmPayment,
                  child:
                      isProcessing
                          ? CircularProgressIndicator(color: Colors.white)
                          : Text("Confirm Payment"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
