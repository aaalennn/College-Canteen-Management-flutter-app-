import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrderSummaryScreen extends StatefulWidget {
  final String orderId;

  OrderSummaryScreen({required this.orderId});

  @override
  _OrderSummaryScreenState createState() => _OrderSummaryScreenState();
}

class _OrderSummaryScreenState extends State<OrderSummaryScreen> {
  Map<String, dynamic>? orderDetails;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOrderDetails();
  }

  Future<void> _fetchOrderDetails() async {
    DocumentSnapshot orderSnapshot =
        await FirebaseFirestore.instance
            .collection('orders')
            .doc(widget.orderId)
            .get();

    if (orderSnapshot.exists) {
      setState(() {
        orderDetails = orderSnapshot.data() as Map<String, dynamic>?;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Order Summary")),
      body:
          isLoading
              ? Center(child: CircularProgressIndicator())
              : orderDetails == null
              ? Center(child: Text("Order not found"))
              : Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Order PIN: ${orderDetails!["pin"]}",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Total Amount: ₹${json.decode(orderDetails!["bill"])["totalAmount"].toStringAsFixed(2)}",
                      style: TextStyle(fontSize: 18),
                    ),
                    SizedBox(height: 20),
                    Text(
                      "Ordered Items:",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Expanded(
                      child: ListView(
                        children:
                            (json.decode(orderDetails!["bill"])["items"]
                                    as Map<String, dynamic>)
                                .entries
                                .map((entry) {
                                  var item = entry.value;
                                  Map<String, String> foodNamesCache = {};
                                  return Card(
                                    margin: EdgeInsets.symmetric(vertical: 6),
                                    child: ListTile(
                                      title: FutureBuilder<DocumentSnapshot>(
                                        future:
                                            foodNamesCache.containsKey(
                                                  entry.key,
                                                )
                                                ? Future.value(
                                                  // ignore: null_argument_to_non_null_type
                                                  null,
                                                ) // Use cached value
                                                : FirebaseFirestore.instance
                                                    .collection('foods')
                                                    .doc(entry.key)
                                                    .get(),
                                        builder: (context, snapshot) {
                                          if (foodNamesCache.containsKey(
                                            entry.key,
                                          )) {
                                            return Text(
                                              foodNamesCache[entry.key]!,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            );
                                          }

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
                                              snapshot.data!['name'] ??
                                              "Unknown";
                                          foodNamesCache[entry.key] =
                                              name; // Cache the name
                                          return Text(
                                            name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          );
                                        },
                                      ),
                                      subtitle: Text(
                                        "Quantity: ${item["quantity"]}, Price: ₹${item["price"]}, Total: ₹${item["price"] * item["quantity"]}",
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
