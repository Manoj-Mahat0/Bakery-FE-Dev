import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/cake_form_widget.dart';
import '../widgets/cake_form_widget.dart';
import '../widgets/cake_list_section.dart';
import '../widgets/bulk_upload_button.dart';

class AddCakePage extends StatefulWidget {
  @override
  _AddCakePageState createState() => _AddCakePageState();
}

class _AddCakePageState extends State<AddCakePage> {
  final _formKey = GlobalKey<FormState>();
  String _cakeName = '';
  double _price = 0;
  String _weight = ''; // instead of int _weight = 1;
  String _category = 'Cake';

  List<dynamic> _cakes = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _submitting = false;

  late String baseUrl;
  late String addCakeUrl;
  late String getCakesUrl;
  late String bulkUploadUrl;

  @override
  void initState() {
    super.initState();
    baseUrl = 'http://backend.royalbakers.co.in:8004';
    addCakeUrl = '$baseUrl/orders/add-cake';
    getCakesUrl = '$baseUrl/orders/cakes';
    bulkUploadUrl = '$baseUrl/orders/bulk-upload-cakes';
    _fetchCakes();
  }

  Map<String, List<dynamic>> _groupCakesByCategory() {
    Map<String, List<dynamic>> grouped = {};
    for (var cake in _cakes) {
      String category = cake['category'] ?? 'Uncategorized';
      grouped.putIfAbsent(category, () => []).add(cake);
    }
    return grouped;
  }

  Future<void> _fetchCakes() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse(getCakesUrl),
        headers: {
          'accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
      );

      print('🔍 Status: ${response.statusCode}');
      print('📦 Response Body: ${response.body}');

      if (response.statusCode == 200) {
        List<dynamic> fetched = jsonDecode(response.body);
        fetched.sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
        setState(() {
          _cakes = fetched;
          _isLoading = false;
        });
      } else {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error while fetching cakes: $e');
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _submitCake() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Authorization token not found.')));
      return;
    }

    setState(() => _submitting = true);

    final response = await http.post(
      Uri.parse(addCakeUrl),
      headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        "name": _cakeName,
        "weight": _weight,
        "price": _price,
        "category": _category,
      }),
    );

    setState(() => _submitting = false);

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? 'Cake added')));
      _formKey.currentState?.reset();
      _fetchCakes();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to add cake')));
    }
  }

  Future<void> _uploadCsvFile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Authorization token not found.')));
      return;
    }

    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv']);

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final request = http.MultipartRequest('POST', Uri.parse(bulkUploadUrl))
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath('file', file.path, contentType: MediaType('text', 'csv')));

      final response = await request.send();

      if (response.statusCode == 200) {
        final body = await response.stream.bytesToString();
        final decoded = jsonDecode(body);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(decoded['message'] ?? 'CSV Uploaded')));
        _fetchCakes();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bulk upload failed.')));
      }
    }
  }

  Future<void> _deleteCake(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Delete Cake"),
        content: Text("Are you sure you want to delete this cake?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancel")),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text("Delete")),
        ],
      ),
    );

    if (confirmed == true) {
      final url = '$baseUrl/orders/cake/$id/delete';
      final res = await http.delete(Uri.parse(url), headers: {
        'accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

      if (res.statusCode == 200) {
        final msg = jsonDecode(res.body)['message'];
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        _fetchCakes();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to delete.")));
      }
    }
  }

  Future<void> _editCakePrice(int id, String name) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    String? newCategoryStr;
    String? newPriceStr = await showDialog<String>(
      context: context,
      builder: (_) {
        final priceController = TextEditingController();
        final categoryController = TextEditingController();
        return AlertDialog(
          title: Text("Update Cake"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(hintText: "Enter price"),
              ),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(hintText: "Enter category"),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text("Cancel")),
            ElevatedButton(
              onPressed: () {
                newCategoryStr = categoryController.text;
                Navigator.pop(context, priceController.text);
              },
              child: Text("Update"),
            ),
          ],
        );
      },
    );

    if (newPriceStr != null && double.tryParse(newPriceStr) != null && newCategoryStr != null) {
      final url = '$baseUrl/orders/cake/$id/update-price';
      final res = await http.put(
        Uri.parse(url),
        headers: {
          'accept': 'application/json',
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "new_price": double.parse(newPriceStr),
          "new_category": newCategoryStr
        }),
      );

      if (res.statusCode == 200) {
        final msg = jsonDecode(res.body)['message'];
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        _fetchCakes();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update price.")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupedCakes = _groupCakesByCategory();

    return Scaffold(
      appBar: AppBar(
        title: Text('Cake Manager'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: Icon(Icons.refresh), onPressed: _fetchCakes)],
      ),
      floatingActionButton: BulkUploadButton(onPressed: _uploadCsvFile),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            CakeFormWidget(
              formKey: _formKey,
              submitting: _submitting,
              weight: _weight,
              category: _category,
              onNameSaved: (val) => _cakeName = val,
              onPriceSaved: (val) => _price = val,
              onWeightChanged: (val) => setState(() => _weight = val),
              onCategorySaved: (val) => _category = val,
              onSubmit: _submitCake,
            ),
            SizedBox(height: 30),
            _isLoading
                ? Center(child: CircularProgressIndicator())
                : _hasError
                ? Center(child: Text('❌ Failed to load Products.'))
                : DefaultTabController(
              length: groupedCakes.length,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TabBar(
                    isScrollable: true,
                    labelColor: Colors.pink,
                    unselectedLabelColor: Colors.grey,
                    tabs: groupedCakes.keys
                        .map((category) => Tab(text: category))
                        .toList(),
                  ),
                  SizedBox(
                    height: 500, // adjust if needed
                    child: TabBarView(
                      children: groupedCakes.keys.map((category) {
                        return CakeListSection(
                          cakes: groupedCakes[category]!,
                          onEdit: _editCakePrice,
                          onDelete: _deleteCake,
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
