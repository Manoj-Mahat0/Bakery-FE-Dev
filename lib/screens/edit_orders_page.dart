import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class EditOrdersPage extends StatefulWidget {
  @override
  _EditOrdersPageState createState() => _EditOrdersPageState();
}

class _EditOrdersPageState extends State<EditOrdersPage> {
  List<dynamic> orders = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');
    final storeId = prefs.getInt('store_id');

    if (token == null || role == null || storeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Not logged in")),
      );
      return;
    }

    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/orders/orders'),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      List<dynamic> fetchedOrders = jsonDecode(response.body);

      // Filter only orders where at least one cake matches the store's user_id
      fetchedOrders = fetchedOrders.where((order) {
        final cakes = order['cakes'] as List<dynamic>;
        return cakes.any((cake) => cake['user_id'] == storeId);
      }).toList();


      fetchedOrders.sort((a, b) =>
          DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])));

      setState(() {
        orders = fetchedOrders;
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load orders")),
      );
    }
  }

  Future<void> updateQuantity(int orderId, String newQtyStr) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final int? newQty = int.tryParse(newQtyStr);

    if (token == null || newQty == null || newQty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Invalid input or token")),
      );
      return;
    }

    final url = Uri.parse(
        'http://backend.royalbakers.co.in:8004/orders/orders/$orderId/update-quantity');

    final response = await http.put(
      url,
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({"new_quantity": newQty}),
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Quantity updated successfully")),
      );
      fetchOrders(); // refresh UI
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update quantity")),
      );
    }
  }

  void showEditDialog(Map cake) {
    final TextEditingController qtyController =
    TextEditingController(text: cake['quantity'].toString());

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Edit Quantity"),
        content: TextField(
          controller: qtyController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: "New Quantity",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            child: Text("Cancel"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: Text("Update"),
            onPressed: () async {
              Navigator.pop(context);
              await updateQuantity(cake['cake_order_id'], qtyController.text);
            },
          ),
        ],
      ),
    );
  }

  String formatDate(String dateStr) {
    final dateTime = DateTime.parse(dateStr);
    return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'PLACED':
        return Colors.blue;
      case 'RECEIVED':
        return Colors.green;
      case 'SHIPPED':
        return Colors.orange;
      case 'RECEIVED_WITH_CONDITION':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  Icon getStatusIcon(String status) {
    switch (status) {
      case 'PLACED':
        return Icon(Icons.check_circle_outline, color: Colors.blue);
      case 'RECEIVED':
        return Icon(Icons.check, color: Colors.green);
      case 'SHIPPED':
        return Icon(Icons.local_shipping_outlined, color: Colors.orange);
      case 'RECEIVED_WITH_CONDITION':
        return Icon(Icons.report_problem_outlined, color: Colors.redAccent);
      default:
        return Icon(Icons.help_outline, color: Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Edit Orders"),
        backgroundColor: Colors.orange,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : orders.isEmpty
          ? Center(child: Text("No orders found"))
          : ListView.builder(
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          final cakes = order['cakes'] as List<dynamic>;
          return Card(
            margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            elevation: 6,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: ExpansionTile(
              leading: Icon(Icons.receipt_long, color: Colors.orange),
              title: Row(
                children: [
                  Text(
                    "Order #${order['main_order_id']}",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 8),
                  Chip(
                    label: Text(order['status']),
                    backgroundColor:
                    getStatusColor(order['status']).withOpacity(0.1),
                    labelStyle:
                    TextStyle(color: getStatusColor(order['status'])),
                  ),
                ],
              ),
              subtitle: Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  SizedBox(width: 6),
                  Text(formatDate(order['created_at']),
                      style: TextStyle(fontSize: 13)),
                ],
              ),
              children: cakes.map((cake) {
                return ListTile(
                  leading:
                  Icon(Icons.cake_outlined, color: Colors.deepOrange),
                  title:
                  Text('${cake['cake_name']} (${cake['weight']}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.numbers,
                              size: 16, color: Colors.grey),
                          SizedBox(width: 4),
                          Text('Qty: ${cake['quantity']}'),
                          SizedBox(width: 12),
                          Icon(Icons.currency_rupee,
                              size: 16, color: Colors.grey),
                          SizedBox(width: 4),
                          Text('Price: ₹${cake['price']}'),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          getStatusIcon(cake['order_status']),
                          SizedBox(width: 6),
                          Text('Status: ${cake['order_status']}'),
                        ],
                      ),
                    ],
                  ),
                  trailing: cake['order_status'] == 'PLACED'
                      ? IconButton(
                    icon: Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => showEditDialog(cake),
                  )
                      : const Icon(Icons.lock_outline, color: Colors.grey),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}
