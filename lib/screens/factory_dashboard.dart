import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/CustomAppBar.dart';
import 'Factory_store_orders_page.dart';

class FactoryDashboard extends StatefulWidget {
  const FactoryDashboard({super.key});

  @override
  State<FactoryDashboard> createState() => _FactoryDashboardState();
}

class _FactoryDashboardState extends State<FactoryDashboard> {
  List<dynamic> stores = [];
  Map<int, int> placedOrderCount = {};
  Set<int> storesWithNewOrders = {};
  int _totalPlacedOrders = 0;
  bool _loading = true;
  bool _error = false;
  late Timer _timer;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    initData();
    _timer = Timer.periodic(Duration(seconds: 10), (_) => checkForNewOrders());
  }

  @override
  void dispose() {
    _timer.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> initData() async {
    await fetchStores();
    await fetchUserWiseOrderCounts(initial: true);
  }

  Future<void> checkForNewOrders() async {
    await fetchUserWiseOrderCounts();
  }

  Future<void> fetchUserWiseOrderCounts({bool initial = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      Map<int, int> newPlacedOrderCount = {};
      int newTotalPlaced = 0;

      final normalRes = await http.get(
        Uri.parse('http://backend.royalbakers.co.in:8004/orders/orders'),
        headers: {
          'accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (normalRes.statusCode == 200) {
        final orders = jsonDecode(normalRes.body);
        for (var order in orders) {
          for (var cake in order['cakes']) {
            if (cake['order_status'] == 'PLACED') {
              int userId = cake['user_id'];
              newPlacedOrderCount[userId] = (newPlacedOrderCount[userId] ?? 0) + 1;
              newTotalPlaced++;
            }
          }
        }
      }

      final designerRes = await http.get(
        Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders'),
        headers: {
          'accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (designerRes.statusCode == 200) {
        final designerOrders = jsonDecode(designerRes.body);
        for (var order in designerOrders) {
          if (order['order_status'] == 'PLACED') {
            int userId = order['user_id'];
            newPlacedOrderCount[userId] = (newPlacedOrderCount[userId] ?? 0) + 1;
            newTotalPlaced++;
          }
        }
      }

      Set<int> changedStores = {};
      bool hasNewOrder = false;

      newPlacedOrderCount.forEach((key, value) {
        int previousCount = placedOrderCount[key] ?? 0;
        if (value > previousCount) {
          changedStores.add(key);
          hasNewOrder = true;
        }
      });

      if (!initial && hasNewOrder) {
        await playBell();
      }

      setState(() {
        placedOrderCount = newPlacedOrderCount;
        _totalPlacedOrders = newTotalPlaced;
        storesWithNewOrders = changedStores;
      });
    } catch (e) {
      print("Error fetching user-wise orders: $e");
    }
  }

  Future<void> playBell() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/bell.mp3'));
    } catch (e) {
      print('Failed to play sound: $e');
    }
  }

  Future<void> fetchStores() async {
    try {
      final response = await http.get(
        Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-stores'),
        headers: {'accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        setState(() {
          stores = jsonDecode(response.body);
          _loading = false;
        });
      } else {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } catch (e) {
      print("Error fetching stores: $e");
      setState(() {
        _error = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FD),
      appBar: const CustomAppBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error
          ? const Center(
          child: Text("❌ Failed to load stores", style: TextStyle(color: Colors.red)))
          : Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "🏪 All Stores",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                itemCount: stores.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.4,
                ),
                itemBuilder: (context, index) {
                  final store = stores[index];
                  final userId = store['id'];
                  final count = placedOrderCount[userId] ?? 0;

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StoreOrdersPage(store: store),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.teal[700]!,
                                Colors.cyan[400]!,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.deepPurple.withOpacity(0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Icon(Icons.storefront,
                                      color: Colors.white, size: 28),
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(color: Colors.black26, blurRadius: 3),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$count',
                                      style: const TextStyle(
                                        color: Colors.deepPurple,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    store['name'],
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (storesWithNewOrders.contains(userId))
                          Positioned(
                            right: 10,
                            top: 10,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
