import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CakeSelectorWidget extends StatefulWidget {
  const CakeSelectorWidget({super.key});

  @override
  State<CakeSelectorWidget> createState() => _CakeSelectorWidgetState();
}

class _CakeSelectorWidgetState extends State<CakeSelectorWidget> {
  List<dynamic> allProducts = [];
  List<String> categories = [];
  String? selectedCategory;
  String? selectedProduct;
  String? selectedWeight;
  double? selectedPrice;

  Map<String, Set<String>> productsByCategory = {};
  Map<String, Set<String>> weightMap = {};
  Map<String, Map<String, double>> priceMap = {}; // product -> weight -> price

  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    final res = await http.get(Uri.parse("http://backend.royalbakers.co.in:8004/orders/cakes"));
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      setState(() {
        allProducts = data;
        loading = false;
        parseData(data);
      });
    }
  }

  void parseData(List<dynamic> data) {
    productsByCategory.clear();
    weightMap.clear();
    priceMap.clear();

    for (var item in data) {
      final category = item['category'];
      final name = item['name'];
      final weight = item['weight'];
      final price = (item['price'] as num).toDouble();

      productsByCategory.putIfAbsent(category, () => {}).add(name);
      weightMap.putIfAbsent(name, () => {}).add(weight);
      priceMap.putIfAbsent(name, () => {})[weight] = price;
    }

    categories = productsByCategory.keys.toList();
  }

  @override
  Widget build(BuildContext context) {
    return loading
        ? const Center(child: CircularProgressIndicator())
        : Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Select Category", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            value: selectedCategory,
            items: categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (val) {
              setState(() {
                selectedCategory = val;
                selectedProduct = null;
                selectedWeight = null;
                selectedPrice = null;
              });
            },
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 15),

          if (selectedCategory != null) ...[
            const Text("Select Product", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            DropdownButtonFormField<String>(
              value: selectedProduct,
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
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
          const SizedBox(height: 15),

          if (selectedProduct != null) ...[
            const Text("Select Weight", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            DropdownButtonFormField<String>(
              value: selectedWeight,
              items: weightMap[selectedProduct]!
                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                  .toList(),
              onChanged: (val) {
                setState(() {
                  selectedWeight = val;
                  selectedPrice = priceMap[selectedProduct]?[val] ?? 0;
                });
              },
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
          ],
          const SizedBox(height: 15),

          if (selectedPrice != null)
            Text("Price: ₹${selectedPrice!.toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
