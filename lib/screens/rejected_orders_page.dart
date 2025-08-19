import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RejectedOrdersPage extends StatefulWidget {
  const RejectedOrdersPage({super.key});

  @override
  State<RejectedOrdersPage> createState() => _RejectedOrdersPageState();
}

class _RejectedOrdersPageState extends State<RejectedOrdersPage> {
  List<Map<String, dynamic>> rejectedOrders = [];
  bool isLoading = true;

  final String apiUrl = 'http://backend.royalbakers.co.in:8004/orders/orders/rejected';

  @override
  void initState() {
    super.initState();
    fetchRejectedOrders();
  }

  Future<void> fetchRejectedOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception("No token found. Please log in again.");
      }

      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {
          'accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          rejectedOrders = data.cast<Map<String, dynamic>>();
          isLoading = false;
        });
      } else {
        throw Exception("Failed to load rejected orders: ${response.statusCode}");
      }
    } catch (e) {
      print("Error: $e");
      setState(() => isLoading = false);
    }
  }

  Widget buildOrderCard(Map<String, dynamic> order) {
    print(order['rejected_at']);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ExpansionTile(
        leading: const Icon(Icons.cancel, color: Colors.red),
        title: Text(
          "${order['cake_name']} x${order['quantity']}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
            "Rejected At: ${DateFormat('yyyy-MM-dd').format(DateTime.parse(order['rejected_at']))}"
        ),
        children: [
          ListTile(
            title: const Text("Weight"),
            trailing: Text(order['weight']),
          ),
          ListTile(
            title: const Text("Price"),
            trailing: Text("₹${order['price']}"),
          ),
          ListTile(
            title: const Text("User ID"),
            trailing: Text(order['user_id'].toString()),
          ),
          ListTile(
            title: const Text("Factory ID"),
            trailing: Text(order['factory_id'].toString()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🚫 Rejected Orders"),
        backgroundColor: Colors.red.shade400,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : rejectedOrders.isEmpty
          ? const Center(child: Text("No rejected orders found."))
          : ListView.builder(
        itemCount: rejectedOrders.length,
        itemBuilder: (context, index) {
          return buildOrderCard(rejectedOrders[index]);
        },
      ),
    );
  }
}
