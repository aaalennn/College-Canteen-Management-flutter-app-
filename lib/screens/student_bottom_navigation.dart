import 'package:flutter/material.dart';
import 'home_page.dart';
import 'food_cart_screen.dart';
import 'profile_screen.dart';
import 'about_app_screen.dart';

class BottomNavBarScreen extends StatefulWidget {
  final String studentId;
  final String phoneNumber;
  final Map<String, dynamic> foodCart;

  BottomNavBarScreen({
    required this.studentId,
    required this.phoneNumber,
    required this.foodCart,
  });

  @override
  _BottomNavBarScreenState createState() => _BottomNavBarScreenState();
}

class _BottomNavBarScreenState extends State<BottomNavBarScreen> {
  int _selectedIndex = 0;

  // 🔹 Screens List
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomePage(foodCart: widget.foodCart),
      FoodCartScreen(
        studentId: widget.studentId,
        phoneNumber: widget.phoneNumber,
        foodCart: widget.foodCart,
      ),
      ProfileScreen(
        studentId: widget.studentId,
        phoneNumber: widget.phoneNumber,
        foodCart: widget.foodCart,
      ),
      AboutAppScreen(
        studentId: widget.studentId,
        phoneNumber: widget.phoneNumber,
        foodCart: widget.foodCart,
      ),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex], // Show selected screen
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.blue, // Active tab color
        unselectedItemColor: Colors.grey, // Inactive tab color
        type: BottomNavigationBarType.fixed, // Keeps labels visible
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "Cart",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
          BottomNavigationBarItem(icon: Icon(Icons.info), label: "About"),
        ],
      ),
    );
  }
}
