import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:timelines_plus/timelines_plus.dart';

class RegularOrdersPage extends StatefulWidget {
  const RegularOrdersPage({super.key});

  @override
  State<RegularOrdersPage> createState() => _RegularOrdersPageState();
}

class _RegularOrdersPageState extends State<RegularOrdersPage> {
  List<dynamic> orders = [];
  bool loading = true;
  String? token;
  Set<int> expandedOrders = {};

  @override
  void initState() {
    super.initState();
    loadTokenAndFetchOrders();
  }

  Future<void> loadTokenAndFetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token');

    if (token == null) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Token not found. Please login again.')),
      );
      return;
    }

    fetchOrders();
  }

  Future<void> fetchOrders() async {
    setState(() => loading = true);
    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/orders/orders'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      data.sort((a, b) => DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])));
      setState(() {
        orders = data;
        loading = false;
      });
    } else {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to fetch orders. Code: ${response.statusCode}')),
      );
    }
  }

  Future<void> updateCakeStatus(int cakeOrderId, String action) async {
    final url = 'http://backend.royalbakers.co.in:8004/orders/orders/$cakeOrderId/$action';
    final response = await http.put(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      fetchOrders();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("✅ Cake $action")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("❌ Failed to $action")));
    }
  }

  Future<void> shipOrder(int orderId) async {
    final url = 'http://backend.royalbakers.co.in:8004/orders/orders/$orderId/ship';
    final response = await http.put(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      fetchOrders();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("🚚 Order Shipped")));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Ship failed")));
    }
  }

  Color getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PLACED':
        return Colors.orange.shade100;
      case 'ACCEPTED':
        return Colors.green.shade100;
      case 'REJECTED':
        return Colors.red.shade100;
      case 'SHIPPED':
        return Colors.blue.shade100;
      case 'RECEIVED':
        return Colors.teal.shade100;
      case 'RECEIVED_WITH_CONDITION':
        return Colors.amber.shade100;
      default:
        return Colors.grey.shade300;
    }
  }

  Widget buildTimeline(List<dynamic> cakes) {
    final statuses = cakes.map((c) => c['order_status']).toSet();
    final stages = ['PLACED', 'ACCEPTED', 'SHIPPED', 'RECEIVED'];
    final lastStatus = statuses.contains('RECEIVED_WITH_CONDITION') ? 'RECEIVED_WITH_CONDITION' : 'RECEIVED';
    final timelineStages = ['PLACED', 'ACCEPTED', 'SHIPPED', lastStatus];

    final currentStageIndex = timelineStages.indexWhere((s) => statuses.contains(s));
    final effectiveIndex = statuses.contains(lastStatus) ? timelineStages.length : currentStageIndex + 1;

    return SizedBox(
      height: 100,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: FixedTimeline.tileBuilder(
          direction: Axis.horizontal,
          builder: TimelineTileBuilder.connected(
            connectionDirection: ConnectionDirection.before,
            itemCount: timelineStages.length,
            connectorBuilder: (context, index, _) => SolidLineConnector(
              color: index < effectiveIndex ? Colors.deepPurple : Colors.grey.shade300,
            ),
            indicatorBuilder: (context, index) => DotIndicator(
              color: index < effectiveIndex ? Colors.deepPurple : Colors.grey.shade300,
              child: Icon(
                Icons.check_circle,
                size: 14,
                color: index < effectiveIndex ? Colors.white : Colors.grey.shade300,
              ),
            ),
            contentsBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              child: Text(
                timelineStages[index].replaceAll('_', '\n'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: index < effectiveIndex ? Colors.deepPurple : Colors.grey,
                ),
              ),
            ),
            itemExtentBuilder: (_, __) => 90, // uniform width per stage
          ),
        ),
      ),
    );
  }

  Widget buildCakeItem(Map<String, dynamic> cake) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2)],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cake_outlined, size: 30, color: Colors.deepPurple),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cake['cake_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text("Qty: ${cake['quantity']}  •  Weight: ${cake['weight']} Kg"),
                Text("₹ ${cake['price']}"),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Chip(
                      label: Text(cake['order_status'].replaceAll('_', ' ')),
                      backgroundColor: getStatusColor(cake['order_status']),
                    ),
                    const Spacer(),
                    if (cake['order_status'] == 'PLACED') ...[
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () => updateCakeStatus(cake['cake_order_id'], 'accept'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => updateCakeStatus(cake['cake_order_id'], 'reject'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildOrderCard(Map<String, dynamic> order) {
    final orderId = order['main_order_id'];
    final List cakes = order['cakes'];
    final isExpanded = expandedOrders.contains(orderId);
    final allAccepted = cakes.every((c) => c['order_status'] == 'ACCEPTED');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.deepPurple.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepPurple.shade100),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            title: Text("🧾 Order #$orderId", style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(DateFormat('dd MMM yyyy • hh:mm a')
                .format(DateTime.parse(order['created_at']).toLocal())),
            trailing: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  expandedOrders.remove(orderId);
                } else {
                  expandedOrders.add(orderId);
                }
              });
            },
          ),
          buildTimeline(cakes),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  ...cakes.map<Widget>((cake) => buildCakeItem(cake)).toList(),
                  if (allAccepted)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: ElevatedButton.icon(
                        onPressed: () => shipOrder(orderId),
                        icon: const Icon(Icons.local_shipping),
                        label: const Text("Ship Entire Order"),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.deepPurple,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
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
        title: const Text("📦 Regular Orders"),
        backgroundColor: Colors.deepPurple,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: fetchOrders,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) => buildOrderCard(orders[index]),
        ),
      ),
    );
  }
}
