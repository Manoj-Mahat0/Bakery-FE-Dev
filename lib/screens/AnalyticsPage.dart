import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  List<dynamic> _stores = [];
  int? selectedStoreId;

  double standardTotal = 0;
  double designerTotal = 0;

  bool _loading = false;
  DateTimeRange? selectedRange;

  String userRole = '';
  String userName = '';

  @override
  void initState() {
    super.initState();
    initUserRole();
  }

  Future<void> initUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');
    final storeId = prefs.getInt('store_id');
    final name = prefs.getString('name') ?? 'My Store';

    setState(() {
      userRole = role ?? '';
      userName = name;
    });

    if (role == "MAIN_STORE") {
      fetchStores(); // show all
    } else {
      selectedStoreId = storeId;
      _stores = [
        {'id': storeId, 'name': name}
      ];
      fetchOrders(storeId!);
      setState(() {});
    }
  }

  Future<void> fetchStores() async {
    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-stores'),
      headers: {'accept': 'application/json'},
    );
    if (response.statusCode == 200) {
      final List<dynamic> stores = jsonDecode(response.body);
      setState(() {
        _stores = stores;
        selectedStoreId = stores.first['id'];
      });
      fetchOrders(stores.first['id']);
    }
  }

  Future<void> fetchOrders(int storeId) async {
    setState(() {
      _loading = true;
      standardTotal = 0;
      designerTotal = 0;
    });

    final response = await http.get(
      Uri.parse(
          'http://backend.royalbakers.co.in:8004/orders/orders/combined-orders-public?store_id=$storeId'),
      headers: {'accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      for (final order in data['standard_orders']) {
        final createdAt = DateTime.parse(order['created_at']);
        if (_isWithinFilter(createdAt)) {
          final cakes = order['cakes'] ?? [];
          for (final cake in cakes) {
            if (cake['order_status'] == 'RECEIVED') {
              standardTotal +=
                  (cake['price'] ?? 0) * (cake['quantity'] ?? 0);
            }
          }
        }
      }

      for (final order in data['designer_orders']) {
        final createdAt = DateTime.parse(order['created_at']);
        if (_isWithinFilter(createdAt)) {
          if (order['order_status'] == 'RECEIVED') {
            designerTotal +=
                (order['price'] ?? 0) * (order['quantity'] ?? 0);
          }
        }
      }
    }

    setState(() {
      _loading = false;
    });
  }

  bool _isWithinFilter(DateTime createdAt) {
    if (selectedRange == null) return true;
    return createdAt.isAfter(selectedRange!.start.subtract(const Duration(days: 1))) &&
        createdAt.isBefore(selectedRange!.end.add(const Duration(days: 1)));
  }

  void setQuickRange(Duration duration) {
    final now = DateTime.now();
    setState(() {
      selectedRange = DateTimeRange(start: now.subtract(duration), end: now);
    });
    if (selectedStoreId != null) fetchOrders(selectedStoreId!);
  }

  void pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange: selectedRange ??
          DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    );
    if (picked != null) {
      setState(() {
        selectedRange = picked;
      });
      if (selectedStoreId != null) fetchOrders(selectedStoreId!);
    }
  }

  Widget buildStoreSlider() {
    if (_stores.length == 1) return const SizedBox(); // hide slider for STORE

    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _stores.length,
        itemBuilder: (context, index) {
          final store = _stores[index];
          final isSelected = store['id'] == selectedStoreId;
          return GestureDetector(
            onTap: () {
              setState(() {
                selectedStoreId = store['id'];
              });
              fetchOrders(store['id']);
            },
            child: Container(
              width: 160,
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isSelected
                      ? [Colors.blue.shade400, Colors.indigo.shade600]
                      : [Colors.grey.shade200, Colors.grey.shade100],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  if (isSelected)
                    const BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(2, 2),
                    ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.storefront, size: 36, color: Colors.white),
                  const SizedBox(height: 10),
                  Text(
                    store['name'],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        children: [
          FilterChip(
            label: const Text("🕐 1 Day"),
            selected: selectedRange?.duration == const Duration(days: 1),
            onSelected: (_) => setQuickRange(const Duration(days: 1)),
          ),
          FilterChip(
            label: const Text("📆 1 Week"),
            selected: selectedRange?.duration == const Duration(days: 7),
            onSelected: (_) => setQuickRange(const Duration(days: 7)),
          ),
          FilterChip(
            label: const Text("🗓️ 1 Month"),
            selected: selectedRange?.duration == const Duration(days: 30),
            onSelected: (_) => setQuickRange(const Duration(days: 30)),
          ),
          FilterChip(
            label: const Text("📅 1 Year"),
            selected: selectedRange?.duration == const Duration(days: 365),
            onSelected: (_) => setQuickRange(const Duration(days: 365)),
          ),
          ElevatedButton.icon(
            onPressed: pickCustomRange,
            icon: const Icon(Icons.date_range),
            label: const Text("Pick Range"),
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildGlassCard(String title, double value, Color color, IconData icon) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.2), Colors.white.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.7),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text("₹${value.toStringAsFixed(2)}",
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildStatCards() {
    return Column(
      children: [
        buildGlassCard("Standard Orders", standardTotal, Colors.green, Icons.cake_outlined),
        buildGlassCard("Designer Orders", designerTotal, Colors.pink, Icons.palette_outlined),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff0f2f5),
      appBar: AppBar(
        title: const Text("📊 Sales Analytics"),
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildStoreSlider(),
            const Divider(),
            buildFilterBar(),
            buildStatCards(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
