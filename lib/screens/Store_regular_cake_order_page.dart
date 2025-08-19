import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'edit_orders_page.dart';
import 'view_orders_page.dart';

class RegularCakeOrderPage extends StatefulWidget {
  const RegularCakeOrderPage({super.key});

  @override
  State<RegularCakeOrderPage> createState() => _RegularCakeOrderPageState();
}

class _RegularCakeOrderPageState extends State<RegularCakeOrderPage> {
  List<dynamic> cakes = [];
  Map<int, int> selectedQuantities = {};
  List<dynamic> factories = [];
  int? selectedFactoryId;
  bool isLoading = true;
  bool showFabMenu = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    await Future.wait([fetchCakes(), fetchFactories()]);
    setState(() => isLoading = false);
  }
  Set<String> categories = {};

  Future<void> fetchCakes() async {
    final url = Uri.parse('http://backend.royalbakers.co.in:8004/orders/cakes');
    final response = await http.get(url, headers: {'accept': 'application/json'});
    if (response.statusCode == 200) {
      cakes = jsonDecode(response.body);
      categories = cakes.map<String>((c) => c['category']?.toString() ?? '').toSet();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to fetch cakes")));
    }
  }


  Future<void> fetchFactories() async {
    final url = Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-factories');
    final response = await http.get(url, headers: {'accept': 'application/json'});
    if (response.statusCode == 200) {
      factories = jsonDecode(response.body);
      if (factories.isNotEmpty) {
        selectedFactoryId = factories.first['id']; // Auto-select first factory
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to fetch factories")));
    }
  }

  Future<void> placeOrder() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("User not logged in")));
      return;
    }

    if (selectedFactoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Please select a factory")));
      return;
    }

    List<Map<String, dynamic>> orders = [];

    selectedQuantities.forEach((cakeId, qty) {
      if (qty > 0) {
        final cake = cakes.firstWhere((cake) => cake['id'] == cakeId);
        orders.add({
          "cake_name": cake['name'],
          "weight": cake['weight'],
          "quantity": qty,
          "factory_id": selectedFactoryId,
          "price": cake['price']
        });
      }
    });

    if (orders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("No cakes selected")));
      return;
    }

    final uri = Uri.parse('http://backend.royalbakers.co.in:8004/orders/order-cake');
    final body = jsonEncode({"orders": orders});

    print('📤 Sending POST request to: $uri');
    print('📝 Request Headers: Authorization: Bearer $token');
    print('📦 Request Body: $body');

    final response = await http.post(
      uri,
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: body,
    );

    print('📥 Response Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("🎉 Order placed! Order ID: ${data['main_order_id']}")),
      );
      setState(() {
        selectedQuantities.clear();
        selectedFactoryId = factories.isNotEmpty ? factories.first['id'] : null;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to place order")));
    }
  }

  Map<String, List<Map<String, dynamic>>> groupCakesByName(List<dynamic> cakesList) {
    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var cake in cakesList) {
      String name = cake['name'];
      if (!grouped.containsKey(name)) {
        grouped[name] = [];
      }
      grouped[name]!.add(cake);
    }
    return grouped;
  }

  int getTotalItems() {
    int total = 0;
    selectedQuantities.forEach((_, qty) {
      total += qty;
    });
    return total;
  }

  double getTotalPrice() {
    double total = 0;
    selectedQuantities.forEach((cakeId, qty) {
      if (qty > 0) {
        final cake = cakes.firstWhere((cake) => cake['id'] == cakeId, orElse: () => null);
        if (cake != null) {
          total += qty * (cake['price'] ?? 0);
        }
      }
    });
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: categories.length,
      child: Scaffold(
        body: Stack(
          children: [
            isLoading
                ? Center(child: CircularProgressIndicator())
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (selectedFactoryId != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.factory, color: Colors.orange),
                        SizedBox(width: 8),
                        Text(
                          "Factory: ${factories.firstWhere((f) => f['id'] == selectedFactoryId)['name']}",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                if (categories.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TabBar(
                      isScrollable: true,
                      labelColor: Colors.orange,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.orange,
                      tabs: categories.map((cat) => Tab(text: cat.toUpperCase())).toList(),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    children: categories.map((category) {
                      final filteredCakes =
                      cakes.where((c) => c['category'] == category).toList();
                      return buildCakeList(filteredCakes);
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Total Items: ${getTotalItems()}",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        "Total Price: ₹${getTotalPrice().toStringAsFixed(2)}",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.green[800],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 50),
                    ),
                    onPressed: placeOrder,
                    child: Text('Place Order', style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
            if (showFabMenu)
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => showFabMenu = false),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
                    child: Container(color: Colors.black.withOpacity(0.3)),
                  ),
                ),
              ),
          ],
        ),
        floatingActionButton: Stack(
          alignment: Alignment.bottomRight,
          children: [
            AnimatedSlide(
              duration: Duration(milliseconds: 300),
              offset: showFabMenu ? Offset(0, 0) : Offset(0, 0.5),
              child: AnimatedOpacity(
                duration: Duration(milliseconds: 300),
                opacity: showFabMenu ? 1.0 : 0.0,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10.0, bottom: 80.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FloatingActionButton.extended(
                        heroTag: 'view_orders',
                        onPressed: () {
                          setState(() => showFabMenu = false);
                          Navigator.push(context,
                              MaterialPageRoute(builder: (_) => ViewOrdersPage()));
                        },
                        icon: Icon(Icons.list_alt),
                        label: Text('View Orders'),
                        backgroundColor: Colors.orange.shade300,
                        foregroundColor: Colors.white,
                      ),
                      SizedBox(height: 10),
                      FloatingActionButton.extended(
                        heroTag: 'edit_orders',
                        onPressed: () {
                          setState(() => showFabMenu = false);
                          Navigator.push(context,
                              MaterialPageRoute(builder: (_) => EditOrdersPage()));
                        },
                        icon: Icon(Icons.edit_note),
                        label: Text('Edit Orders'),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FloatingActionButton(
              onPressed: () => setState(() => showFabMenu = !showFabMenu),
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              child: Icon(showFabMenu ? Icons.close : Icons.menu),
            ),
          ],
        ),
      ),
    );
  }


  Widget buildCakeList(List<dynamic> cakesList) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: groupCakesByName(cakesList).entries.map((entry) {
        String cakeName = entry.key;
        List<Map<String, dynamic>> variants = entry.value;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ExpansionTile(
              title: Text(
                cakeName,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              iconColor: Colors.orange,
              collapsedIconColor: Colors.orange,
              children: variants.map((cake) {
                final quantity = selectedQuantities[cake['id']] ?? 0;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.shade100,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      title: Text(
                        '${cake['weight']} • ₹${cake['price']}',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove_circle, color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                if (quantity > 0) {
                                  selectedQuantities[cake['id']] = quantity - 1;
                                }
                              });
                            },
                          ),
                          Text(quantity.toString(), style: TextStyle(fontSize: 16)),
                          IconButton(
                            icon: Icon(Icons.add_circle, color: Colors.green),
                            onPressed: () {
                              setState(() {
                                selectedQuantities[cake['id']] = quantity + 1;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }).toList(),
    );
  }

}
