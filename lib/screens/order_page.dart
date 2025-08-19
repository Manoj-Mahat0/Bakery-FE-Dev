import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Store_designer_cake_order.dart';
import 'Store_regular_cake_order_page.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  bool isDesigner = false;
  bool loadingToggle = true;

  @override
  void initState() {
    super.initState();
    loadToggleState();
  }

  Future<void> loadToggleState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isDesigner = prefs.getBool('order_toggle') ?? false;
      loadingToggle = false;
    });
  }

  Future<void> updateToggle(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('order_toggle', value);
    setState(() => isDesigner = value);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.orange;

    return Scaffold(
      appBar: AppBar(
        title: const Text("🧁 Place Cake Order"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: loadingToggle
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          const SizedBox(height: 16),
          // Toggle design
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => updateToggle(false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isDesigner ? Colors.transparent : Colors.orange,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "🎂 Regular Cake",
                          style: TextStyle(
                            color: isDesigner ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => updateToggle(true),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isDesigner ? Colors.orange : Colors.transparent,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "🎨 Designer Cake",
                          style: TextStyle(
                            color: isDesigner ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(thickness: 1),
          // Content below toggle
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: isDesigner
                  ? const DesignerCakeOrderPage()
                  : const RegularCakeOrderPage(),
            ),
          ),
        ],
      ),
    );
  }
}
