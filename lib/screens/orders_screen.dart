import 'dart:convert'; // Required for JSON decoding
import 'package:canteen_food_app/screens/order_summary.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class OrdersScreen extends StatefulWidget {
  @override
  _OrdersScreenState createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  TextEditingController _searchController = TextEditingController();
  String searchQuery = "";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Orders Received")),
      body: Column(
        children: [
          // 🔹 Search Bar
          Padding(
            padding: EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by PIN",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim();
                });
              },
            ),
          ),

          // 🔹 Orders List
          Expanded(
            child: StreamBuilder(
              stream:
                  FirebaseFirestore.instance
                      .collection('orders')
                      .where('status', isEqualTo: 'order placed')
                      .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(child: Text("No orders found"));
                }

                var orders = snapshot.data!.docs;

                // 🔹 Convert and sort orders by `bill.timestamp`
                orders.sort((a, b) {
                  try {
                    var billA = jsonDecode(a['bill']);
                    var billB = jsonDecode(b['bill']);
                    DateTime timeA = DateTime.parse(billA['timestamp']);
                    DateTime timeB = DateTime.parse(billB['timestamp']);
                    return timeB.compareTo(timeA);
                  } catch (e) {
                    return 0;
                  }
                });

                // 🔹 Filter orders by search query
                var filteredOrders =
                    orders.where((order) {
                      String pin = order['pin'].toString();
                      return pin.contains(searchQuery);
                    }).toList();

                return ListView.builder(
                  itemCount: filteredOrders.length,
                  itemBuilder: (context, index) {
                    var order = filteredOrders[index];
                    String pin = order['pin'].toString();
                    String orderId = order.id;
                    String userid = order['userId'];

                    // Parse the `bill` field
                    var billData = jsonDecode(order['bill']);
                    double totalAmount = billData['totalAmount'];

                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.blueAccent,
                          child: Text(
                            pin,
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          userid,
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Order ID: $orderId"),
                            Text("Total: ₹$totalAmount"),
                            Text(
                              "Placed on: ${order['bill'] != null ? (() {
                                    try {
                                      Map<String, dynamic> billData = json.decode(order['bill']);
                                      if (billData.containsKey('timestamp')) {
                                        DateTime timestamp = DateTime.parse(billData['timestamp']);
                                        return DateFormat('dd MMM yyyy, hh:mm a').format(timestamp);
                                      }
                                    } catch (e) {
                                      print("Error parsing timestamp: $e");
                                    }
                                    return "No Timestamp";
                                  })() : "No Timestamp"}",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder:
                                  (context) =>
                                      OrderSummaryScreen(orderId: order.id),
                            ),
                          );
                        },
                        trailing: ElevatedButton(
                          onPressed: () async {
                            await FirebaseFirestore.instance
                                .collection('orders')
                                .doc(order.id)
                                .update({'status': 'order delivered'});

                            // Show a snackbar to confirm the update
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Order delivered successfully!"),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                          child: Text("Order Delivered"),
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
}
