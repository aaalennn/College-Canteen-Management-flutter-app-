import 'package:canteen_food_app/screens/sign_in_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminDashboard extends StatefulWidget {
  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController quantityController = TextEditingController();
  bool isVeg = true;
  String? selectedImageUrl; // Stores the selected image

  void addOrUpdateFood({String? foodId}) {
    String name = nameController.text.trim();
    double? price = double.tryParse(priceController.text);
    String? quantity = quantityController.text.trim();

    // Default image if none is selected
    String imageUrl = selectedImageUrl ?? "lib/assets/food.png";

    if (name.isEmpty || price == null || quantity.isEmpty) {
      showSnackBar("Please fill all fields correctly.");
      return;
    }

    Map<String, dynamic> foodData = {
      'name': name,
      'price': price,
      'quantity': quantity,
      'imageUrl': imageUrl,
      'isVeg': isVeg,
    };

    if (foodId == null) {
      _firestore.collection('foods').add(foodData);
    } else {
      _firestore.collection('foods').doc(foodId).update(foodData);
    }

    Navigator.pop(context);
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

  void deleteFood(String foodId) {
    _firestore.collection('foods').doc(foodId).delete();
  }

  Future<void> logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    showSnackBar("Logged out successfully!");

    // Navigate back to login screen and remove all previous routes
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => SignInPage(),
      ), // Replace with your login screen
      (route) => false,
    );
  }

  void showFoodForm({
    String? foodId,
    String? name,
    double? price,
    String? quantity,
    String? imageUrl,
    bool? vegStatus,
  }) {
    nameController.text = name ?? '';
    priceController.text = price?.toString() ?? '';
    quantityController.text = quantity ?? '';
    isVeg = vegStatus ?? true;
    selectedImageUrl = imageUrl ?? "lib/assets/food.png";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 20,
            left: 20,
            right: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                foodId == null ? "Add Food Item" : "Edit Food Item",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: "Food Name"),
              ),
              TextField(
                controller: priceController,
                decoration: InputDecoration(labelText: "Price"),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: quantityController,
                decoration: InputDecoration(labelText: "Quantity"),
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 10),

              // Dropdown for image selection
              DropdownButtonFormField<String>(
                value: selectedImageUrl,
                decoration: InputDecoration(labelText: "Select Image"),
                items: [
                  DropdownMenuItem(
                    value: "lib/assets/food.png",
                    child: Text("Default"),
                  ),
                  DropdownMenuItem(
                    value: "lib/assets/veg.png",
                    child: Text("Veg"),
                  ),
                  DropdownMenuItem(
                    value: "lib/assets/nonVeg.png",
                    child: Text("Non-Veg"),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedImageUrl = value;
                  });
                },
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Veg?"),
                  Switch(
                    value: isVeg,
                    onChanged: (value) => setState(() => isVeg = value),
                  ),
                ],
              ),
              SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => addOrUpdateFood(foodId: foodId),
                child: Text(foodId == null ? "Add Food" : "Update Food"),
              ),
              SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Admin Dashboard"),
        actions: [IconButton(icon: Icon(Icons.logout), onPressed: logout)],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection('foods').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          var foodDocs = snapshot.data!.docs;

          if (foodDocs.isEmpty) {
            return Center(child: Text("No food items available."));
          }

          return ListView.builder(
            itemCount: foodDocs.length,
            itemBuilder: (context, index) {
              var food = foodDocs[index];
              var foodData = food.data() as Map<String, dynamic>;

              return ListTile(
                leading: Image.asset(
                  foodData['imageUrl'],
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                ),
                title: Text(foodData['name']),
                subtitle: Text(
                  "₹${foodData['price']} | Qty: ${foodData['quantity']}",
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.edit, color: Colors.blue),
                      onPressed: () {
                        showFoodForm(
                          foodId: food.id,
                          name: foodData['name'],
                          price: foodData['price'].toDouble(),
                          quantity: foodData['quantity'],
                          imageUrl: foodData['imageUrl'],
                          vegStatus: foodData['isVeg'],
                        );
                      },
                    ),
                    IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        deleteFood(food.id);
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showFoodForm(),
        child: Icon(Icons.add),
        backgroundColor: Colors.green,
      ),
    );
  }
}
