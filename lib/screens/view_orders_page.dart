import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

class ViewOrdersPage extends StatefulWidget {
  const ViewOrdersPage({super.key});

  @override
  State<ViewOrdersPage> createState() => _ViewOrdersPageState();
}

class _ViewOrdersPageState extends State<ViewOrdersPage> {
  List<dynamic> orders = [];
  bool isLoading = true;

  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentAudio;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  String fixUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    return 'http://backend.royalbakers.co.in:8004/${url.startsWith('/') ? url.substring(1) : url}';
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

    final url = 'http://backend.royalbakers.co.in:8004/orders/orders';
    print("🌐 Fetching orders from: $url");

    final response = await http.get(
      Uri.parse(url),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    print("✅ Status: ${response.statusCode}");
    print("📥 Body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}");

    if (response.statusCode == 200) {
      List<dynamic> fetchedOrders = jsonDecode(response.body);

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

  String formatDate(String dateStr) {
    final dateTime = DateTime.parse(dateStr);
    return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'PLACED':
        return Colors.blue;
      case 'SHIPPED':
        return Colors.orange;
      case 'RECEIVED':
        return Colors.green;
      case 'RECEIVED_WITH_CONDITION':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  Future<void> markAsReceived(int cakeOrderId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.put(
      Uri.parse('http://backend.royalbakers.co.in:8004/orders/orders/$cakeOrderId/receive'),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final res = jsonDecode(response.body);
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Marked as received')),
      );
      fetchOrders();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Error occurred')),
      );
    }
  }

  Future<void> markAsReceivedWithCondition(int cakeOrderId, int newQty) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.put(
      Uri.parse('http://backend.royalbakers.co.in:8004/orders/orders/$cakeOrderId/receive-with-condition'),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'new_quantity': newQty}),
    );

    final res = jsonDecode(response.body);
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Updated')),
      );
      fetchOrders();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Error occurred')),
      );
    }
  }

  void showQuantityDialog(int cakeOrderId) {
    TextEditingController qtyController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Enter received quantity"),
        content: TextField(
          controller: qtyController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: "e.g., 1"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              final newQty = int.tryParse(qtyController.text);
              if (newQty != null && newQty > 0) {
                Navigator.pop(ctx);
                markAsReceivedWithCondition(cakeOrderId, newQty);
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Your Orders"), backgroundColor: Colors.deepOrange),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : orders.isEmpty
          ? const Center(child: Text("No orders found"))
          : ListView.builder(
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          final cakes = order['cakes'] as List<dynamic>;

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ExpansionTile(
              leading: const Icon(Icons.receipt_long, color: Colors.orange),
              title: Row(
                children: [
                  Text("Order #${order['main_order_id']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(order['status']),
                    backgroundColor: getStatusColor(order['status']).withOpacity(0.15),
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              subtitle: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(formatDate(order['created_at']), style: const TextStyle(fontSize: 13)),
                ],
              ),
              children: cakes.map((cake) {
                final audioUrl = fixUrl(cake['audio_instruction']);
                print("🧩 Audio URL for cake ${cake['cake_name']}: $audioUrl");

                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cake_outlined, color: Colors.deepOrange),
                      title: Text('${cake['cake_name']} (${cake['weight']})'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Qty: ${cake['quantity']} | ₹${cake['price']}'),
                          Text('Status: ${cake['order_status']}'),
                          if (audioUrl.isNotEmpty)
                            TextButton.icon(
                              icon: Icon(
                                _currentAudio == audioUrl ? Icons.pause_circle : Icons.play_circle,
                              ),
                              label: const Text("Play Audio"),
                              onPressed: () async {
                                try {
                                  print("🎧 Trying to access audio: $audioUrl");

                                  final res = await http.get(Uri.parse(audioUrl));
                                  print("📦 Audio API Response: ${res.statusCode}");
                                  print("📦 Headers: ${res.headers}");
                                  print("📦 Body (first 100 chars): ${res.body.substring(0, res.body.length > 100 ? 100 : res.body.length)}");

                                  if (_currentAudio == audioUrl) {
                                    await _audioPlayer.stop();
                                    setState(() => _currentAudio = null);
                                  } else {
                                    await _audioPlayer.stop();
                                    await _audioPlayer.play(UrlSource(audioUrl));
                                    setState(() => _currentAudio = audioUrl);
                                  }
                                } catch (e, stack) {
                                  print("❌ Audio fetch/play error: $e\n$stack");
                                  print("🎧 Trying to access audio: $audioUrl");

                                  try {
                                    final res = await http.get(Uri.parse(audioUrl));
                                    print("📦 Audio API Response: ${res.statusCode}");
                                    print("📦 Headers: ${res.headers}");
                                    print("📦 Body (first 100 chars): ${res.body.substring(0, res.body.length > 100 ? 100 : res.body.length)}");
                                  } catch (fetchError) {
                                    print("❌ Failed to fetch audio manually: $fetchError");
                                  }

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('⚠️ Error playing audio')),

                                  );
                                }

                              },
                            ),
                        ],
                      ),
                    ),
                    if (cake['order_status'] == 'SHIPPED')
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => markAsReceived(cake['cake_order_id']),
                            icon: const Icon(Icons.check),
                            label: const Text("Mark Received"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => showQuantityDialog(cake['cake_order_id']),
                            icon: const Icon(Icons.warning_amber),
                            label: const Text("Receive with Condition"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                          ),
                        ],
                      ),
                    const Divider(),
                  ],
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }
}
