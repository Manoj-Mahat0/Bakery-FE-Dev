import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FactoryProductManager extends StatefulWidget {
  const FactoryProductManager({super.key});

  @override
  State<FactoryProductManager> createState() => _FactoryProductManagerState();
}

class _FactoryProductManagerState extends State<FactoryProductManager> {
  String? selectedCategory;
  String? selectedProduct;
  String? selectedWeight;
  double? selectedPrice;
  int quantity = 1;
  int? editingId;

  List<dynamic> apiProducts = [];
  List<dynamic> products = [];

  Map<String, Set<String>> productsByCategory = {};
  Map<String, Set<String>> weightsByProduct = {};
  Map<String, Map<String, double>> priceMap = {};

  final String baseUrl = "http://backend.royalbakers.co.in:8004";
  bool loading = true;
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    fetchAPIProducts();
    fetchFactoryProducts();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> fetchAPIProducts() async {
    final res = await http.get(Uri.parse("$baseUrl/orders/cakes"));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      apiProducts = data;
      parseAPIData(data);
      setState(() => loading = false);
    }
  }

  void parseAPIData(List<dynamic> data) {
    for (var item in data) {
      final cat = item['category'];
      final name = item['name'];
      final weight = item['weight'];
      final price = (item['price'] as num).toDouble();

      productsByCategory.putIfAbsent(cat, () => {}).add(name);
      weightsByProduct.putIfAbsent(name, () => {}).add(weight);
      priceMap.putIfAbsent(name, () => {})[weight] = price;
    }
  }

  Future<void> fetchFactoryProducts() async {
    final token = await _getToken();
    final res = await http.get(
      Uri.parse("$baseUrl/factory/factory/products"),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      setState(() => products = jsonDecode(res.body));
    }
  }

  Future<void> addOrUpdateProduct() async {
    if (selectedCategory == null || selectedProduct == null || selectedWeight == null || selectedPrice == null) return;

    setState(() => submitting = true);
    final token = await _getToken();

    // Check if product already exists (same name, category, weight)
    final existingProduct = products.firstWhere(
      (p) => p['name'] == selectedProduct &&
              p['category'] == selectedCategory &&
              p['weight'] == selectedWeight,
      orElse: () => null,
    );

    int? mergedEditingId;
    int mergedQuantity = quantity;
    if (existingProduct != null) {
      // Merge quantities
      mergedEditingId = existingProduct['id'];
      mergedQuantity += ((existingProduct['quantity'] ?? 0) as num).toInt();
    }

    final uri = (editingId ?? mergedEditingId) == null
        ? "$baseUrl/factory/factory/product/add"
        : "$baseUrl/factory/factory/product/${editingId ?? mergedEditingId}/update";

    final response = await ((editingId ?? mergedEditingId) == null
        ? http.post
        : http.put)(
      Uri.parse(
        "$uri?name=$selectedProduct"
            "&category=$selectedCategory&weight=$selectedWeight"
            "&price= ${selectedPrice!.toInt()}&quantity=$mergedQuantity",
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      await fetchFactoryProducts();
      resetForm();
    }

    setState(() => submitting = false);
  }

  void resetForm() {
    setState(() {
      selectedCategory = null;
      selectedProduct = null;
      selectedWeight = null;
      selectedPrice = null;
      quantity = 1;
      editingId = null;
    });
  }

  Future<void> deleteProduct(int id) async {
    final token = await _getToken();
    final res = await http.delete(
      Uri.parse("$baseUrl/factory/factory/product/$id/delete"),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      await fetchFactoryProducts();
    }
  }

  void loadForEdit(Map product) {
    setState(() {
      editingId = product['id'];
      selectedCategory = product['category'];
      selectedProduct = product['name'];
      selectedWeight = product['weight'];
      selectedPrice = priceMap[selectedProduct]?[selectedWeight] ?? product['price'].toDouble();
      quantity = product['quantity'];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Factory Product Manager'),
        backgroundColor: Colors.pink,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: fetchFactoryProducts),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ✅ Add / Edit Form
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(editingId == null ? "Add Product" : "Edit Product",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: productsByCategory.keys
                          .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (val) {
                        setState(() {
                          selectedCategory = val;
                          selectedProduct = null;
                          selectedWeight = null;
                          selectedPrice = null;
                        });
                      },
                    ),
                    const SizedBox(height: 10),

                    if (selectedCategory != null)
                      DropdownButtonFormField<String>(
                        value: selectedProduct,
                        decoration: const InputDecoration(labelText: 'Product'),
                        items: productsByCategory[selectedCategory]!
                            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            selectedProduct = val;
                            selectedWeight = null;
                            selectedPrice = null;
                          });
                        },
                      ),
                    const SizedBox(height: 10),

                    if (selectedProduct != null)
                      DropdownButtonFormField<String>(
                        value: selectedWeight,
                        decoration: const InputDecoration(labelText: 'Weight'),
                        items: weightsByProduct[selectedProduct]!
                            .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                            .toList(),
                        onChanged: (val) {
                          setState(() {
                            selectedWeight = val;
                            selectedPrice = priceMap[selectedProduct]?[val] ?? 0;
                          });
                        },
                      ),
                    const SizedBox(height: 10),

                    TextFormField(
                      initialValue: quantity.toString(),
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      onChanged: (val) {
                        quantity = int.tryParse(val) ?? 1;
                      },
                    ),
                    const SizedBox(height: 10),

                    if (selectedPrice != null)
                      Text("Price: ₹${selectedPrice!.toInt()}",
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),

                    ElevatedButton.icon(
                      icon: submitting
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                          : Icon(editingId == null ? Icons.add : Icons.save),
                      label: Text(editingId == null ? 'Add Product' : 'Update Product'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
                      onPressed: submitting ? null : addOrUpdateProduct,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),

            // ✅ Product List with Swipe
            const Text("Your Products", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),

            ...products.map((p) {
              return Dismissible(
                key: Key(p['id'].toString()),
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                secondaryBackground: Container(
                  color: Colors.blue,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.edit, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.endToStart) {
                    loadForEdit(p);
                    return false;
                  } else {
                    await deleteProduct(p['id']);
                    return true;
                  }
                },
                child: Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    title: Text("${p['name']} (${p['weight']})"),
                    subtitle: Text("Category: ${p['category']} | Price: ₹${p['price']} | Qty: ${p['quantity']}"),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
