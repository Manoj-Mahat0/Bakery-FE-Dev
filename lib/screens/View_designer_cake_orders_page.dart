import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

class DesignerCakeOrdersPage extends StatefulWidget {
  const DesignerCakeOrdersPage({super.key});

  @override
  State<DesignerCakeOrdersPage> createState() => _DesignerCakeOrdersPageState();
}

class _DesignerCakeOrdersPageState extends State<DesignerCakeOrdersPage> {
  List<dynamic> _orders = [];
  bool _loading = true;
  final AudioPlayer _player = AudioPlayer();
  String? _currentAudio;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final userId = prefs.getInt('store_id');

    print("🔐 Token: ${token.isNotEmpty ? "FOUND" : "MISSING"}");
    print("🆔 Store ID: $userId");

    if (token.isEmpty) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Login required. Token missing.")),
      );
      return;
    }

    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders'),
      headers: {
        'Authorization': 'Bearer $token',
        'accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> allOrders = json.decode(response.body);
      print("✅ Orders Fetched: ${allOrders.length}");

      // ✅ Always filter by store_id
      final filteredOrders = allOrders.where((order) => order['user_id'] == userId).toList();

      print("✅ After Filtering: ${filteredOrders.length}");

      filteredOrders.sort((a, b) =>
          (b['designer_order_id'] ?? '').compareTo(a['designer_order_id'] ?? ''));

      setState(() {
        _orders = filteredOrders;
        _loading = false;
      });
    } else {
      print("❌ API error ${response.statusCode}: ${response.body}");
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("⚠️ Failed to load orders (${response.statusCode})")),
      );
    }
  }

  Future<void> markAsReceived(int orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final response = await http.put(
      Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders/$orderId/receive'),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Order marked as received")),
      );
      fetchOrders(); // Refresh list
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Failed to update: ${response.statusCode}")),
      );
    }
  }

  void _playAudio(String url) async {
    try {
      final fullUrl = Uri.encodeFull("http://backend.royalbakers.co.in:8004/$url");
      if (_currentAudio == url) {
        await _player.stop();
        setState(() => _currentAudio = null);
      } else {
        await _player.play(UrlSource(fullUrl));
        setState(() => _currentAudio = url);
      }
    } catch (e) {
      print("🎧 Audio error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Audio playback not supported in this format")),
      );
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Widget buildInfoRow(IconData icon, String text, {Color? color}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color ?? Colors.black87),
        const SizedBox(width: 6),
        Expanded(child: Text(text)),
      ],
    );
  }

  Widget buildOrderTile(Map<String, dynamic> order) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 3,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          childrenPadding: const EdgeInsets.all(16),
          leading: const Icon(Icons.cake_outlined, color: Colors.pink),
          title: buildInfoRow(Icons.receipt_long, "Order ID: ${order['designer_order_id']}"),
          subtitle: buildInfoRow(Icons.palette, "Theme: ${order['theme']}"),
          children: [
            const Divider(),
            const SizedBox(height: 6),

            buildInfoRow(Icons.scale, "Weight: ${order['weight']} kg"),
            const SizedBox(height: 6),

            buildInfoRow(Icons.currency_rupee, "Price: ₹${order['price']}"),
            const SizedBox(height: 6),

            buildInfoRow(Icons.message, "Message: ${order['message_on_cake']}"),
            const SizedBox(height: 6),

            buildInfoRow(Icons.local_shipping, "Status: ${order['order_status']}", color: Colors.blue),
            const SizedBox(height: 6),

            buildInfoRow(Icons.calendar_today, "Date: ${formatDate(order['created_at'])}"),
            const SizedBox(height: 12),

            /// Images Section
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                if (order['design_image'] != null)
                  buildImageBox("Design Image", order['design_image']),
                if (order['print_image'] != null)
                  buildImageBox("Print Image", order['print_image']),
              ],
            ),

            const SizedBox(height: 16),

            /// Audio Instruction
            if (order['audio_instruction'] != null)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
                onPressed: () => _playAudio(order['audio_instruction']),
                icon: Icon(
                  _currentAudio == order['audio_instruction']
                      ? Icons.stop_circle
                      : Icons.play_circle_fill,
                ),
                label: const Text("Play Audio Instruction"),
              ),

            const SizedBox(height: 10),

            /// Mark as Received Button
            SizedBox(
              width: double.infinity,
              child: order['order_status'].toString().toLowerCase() == "received"
                  ? ElevatedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Text("Received"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  disabledForegroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              )
                  : ElevatedButton.icon(
                onPressed: () => markAsReceived(order['designer_order_id']),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("Mark as Received"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  textStyle: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎂 Designer Cake Orders'),
        centerTitle: true,
        backgroundColor: Colors.pinkAccent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
          ? const Center(child: Text('📭 No orders found.'))
          : ListView.builder(
        itemCount: _orders.length,
        itemBuilder: (context, index) => buildOrderTile(_orders[index]),
      ),
    );
  }

  String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return "N/A";
    final dateTime = DateTime.tryParse(dateStr);
    if (dateTime == null) return "Invalid date";
    return DateFormat('dd MMM yyyy').format(dateTime);
  }

  Widget buildImageBox(String label, String url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            Uri.encodeFull("http://backend.royalbakers.co.in:8004/$url"),
            height: 120,
            width: 120,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
            const Text("🖼️ Not available"),
          ),
        ),
      ],
    );
  }
}
