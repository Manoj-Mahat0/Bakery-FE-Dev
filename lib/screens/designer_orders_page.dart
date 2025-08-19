import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';

class DesignerOrdersPage extends StatefulWidget {
  const DesignerOrdersPage({super.key});

  @override
  State<DesignerOrdersPage> createState() => _DesignerOrdersPageState();
}

class _DesignerOrdersPageState extends State<DesignerOrdersPage> {
  List<dynamic> orders = [];
  bool loading = true;
  Set<int> expandedOrders = {};
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? currentlyPlayingUrl;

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

  Future<void> fetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      setState(() {
        orders = jsonDecode(response.body);
        loading = false;
      });
    } else {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Failed to fetch designer orders")),
      );
    }
  }

  Widget buildOrderCard(Map<String, dynamic> order) {
    final baseUrl = 'http://backend.royalbakers.co.in:8004/';
    final isExpanded = expandedOrders.contains(order['designer_order_id']);
    final audioUrl = baseUrl + order['audio_instruction'];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundImage: NetworkImage(baseUrl + order['design_image']),
              radius: 26,
            ),
            title: Text(
              "Theme: ${order['theme']}",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              "Weight: ${order['weight']} kg\nQty: ${order['quantity']} • ₹${order['price']}\nStatus: ${order['order_status']}",
              style: const TextStyle(height: 1.4),
            ),
            isThreeLine: true,
            trailing: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  expandedOrders.remove(order['designer_order_id']);
                } else {
                  expandedOrders.add(order['designer_order_id']);
                }
              });
            },
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  Text("🎂 Message on Cake: ${order['message_on_cake']}"),
                  const SizedBox(height: 6),
                  Text("🏭 Factory ID: ${order['factory_id']}"),
                  Text("👤 User ID: ${order['user_id']}"),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      baseUrl + order['design_image'],
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      baseUrl + order['print_image'],
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        if (currentlyPlayingUrl == audioUrl &&
                            _audioPlayer.playing) {
                          await _audioPlayer.pause();
                        } else {
                          await _audioPlayer.setUrl(audioUrl);
                          await _audioPlayer.play();
                          currentlyPlayingUrl = audioUrl;
                        }
                        setState(() {});
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('⚠️ Error: ${e.toString()}'),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      _audioPlayer.playing && currentlyPlayingUrl == audioUrl
                          ? Icons.pause_circle
                          : Icons.play_circle,
                    ),
                    label: const Text("Play Audio Instruction"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "⚠️ Only FACTORY can accept, reject, or ship orders.",
                    style:
                    TextStyle(color: Colors.red, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🎨 Designer Ordered Cakes"),
        backgroundColor: Colors.orange,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : orders.isEmpty
          ? const Center(child: Text("No orders found."))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          return buildOrderCard(orders[index]);
        },
      ),
    );
  }
}
