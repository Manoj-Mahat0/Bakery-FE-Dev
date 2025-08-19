import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

class EditDesignerCakeOrdersPage extends StatefulWidget {
  const EditDesignerCakeOrdersPage({super.key});

  @override
  State<EditDesignerCakeOrdersPage> createState() => _EditDesignerCakeOrdersPageState();
}

class _EditDesignerCakeOrdersPageState extends State<EditDesignerCakeOrdersPage> {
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
    final role = prefs.getString('role') ?? '';
    final userId = prefs.getInt('store_id');

    if (token.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ Not authenticated. Please log in.")),
        );
      }
      setState(() => _loading = false);
      return;
    }

    if (role != 'MAIN_STORE' && userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ Store ID missing. Please login again.")),
        );
      }
      setState(() => _loading = false);
      return;
    }

    print('DEBUG: Fetching orders with token: $token');
    try {
      final response = await http.get(
        Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders'),
        headers: {
          'Authorization': 'Bearer $token',
          'accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> allOrders = json.decode(response.body);
        final filteredOrders = allOrders.where((order) => order['user_id'] == userId).toList();


        // Sort by designer_order_id in descending order
        filteredOrders.sort((a, b) => (b['designer_order_id'] as int? ?? 0).compareTo(a['designer_order_id'] as int? ?? 0));


        setState(() {
          _orders = filteredOrders;
          _loading = false;
        });
      } else {
        print('DEBUG: Failed to fetch orders. Status: ${response.statusCode}, Body: ${response.body}');
        setState(() => _loading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("❌ Failed to load orders: ${response.statusCode}")),
          );
        }
      }
    } catch (e) {
      print('DEBUG: Exception during fetch orders: $e');
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Network error while fetching orders: $e")),
        );
      }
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
      print('DEBUG: Audio playback error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ Audio playback error")),
        );
      }
    }
  }

  String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return "N/A";
    final dateTime = DateTime.tryParse(dateStr);
    if (dateTime == null) return "Invalid date";
    return DateFormat('dd MMM yyyy').format(dateTime);
  }

  Future<void> editOrderDialog(Map<String, dynamic> order) async {
    final themeController = TextEditingController(text: order['theme']);
    final weightController = TextEditingController(text: order['weight']?.toString() ?? '');
    final priceController = TextEditingController(text: order['price']?.toString() ?? '');
    final qtyController = TextEditingController(text: order['quantity']?.toString() ?? '');
    final msgController = TextEditingController(text: order['message_on_cake']);

    File? designImage;
    File? printImage;
    File? audioFile;

    bool uploading = false;

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("✏️ Edit Order", style: TextStyle(color: Colors.black)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: themeController, decoration: const InputDecoration(labelText: "Theme")),
                TextField(controller: weightController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Weight (kg)")),
                TextField(controller: priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Price (₹)")),
                TextField(controller: qtyController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Quantity")),
                TextField(controller: msgController, decoration: const InputDecoration(labelText: "Message on Cake")),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                        if (picked != null) setStateDialog(() => designImage = File(picked.path));
                      },
                      icon: const Icon(Icons.image),
                      label: const Text("Design Image"),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                        if (picked != null) setStateDialog(() => printImage = File(picked.path));
                      },
                      icon: const Icon(Icons.print),
                      label: const Text("Print Image"),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final picked = await FilePicker.platform.pickFiles(type: FileType.audio);
                        if (picked != null && picked.files.isNotEmpty) {
                          final filePath = picked.files.first.path;
                          if (filePath != null) {
                            setStateDialog(() => audioFile = File(filePath));
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("⚠️ Audio file path is null. Please try again.")),
                              );
                            }
                          }
                        } else {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("⚠️ No audio file selected.")),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.audiotrack),
                      label: const Text("Audio Instruction"),
                    ),
                  ],
                ),
                if (designImage != null) Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Image.file(designImage!, height: 60),
                ),
                if (printImage != null) Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Image.file(printImage!, height: 60),
                ),
                if (audioFile != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text("🎧 ${audioFile?.path.split('/').last ?? 'Unknown Audio'}", style: const TextStyle(fontStyle: FontStyle.italic)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: uploading
                  ? null
                  : () async {
                if (themeController.text.isEmpty || weightController.text.isEmpty || priceController.text.isEmpty || qtyController.text.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Please fill all required fields")));
                  }
                  return;
                }

                setStateDialog(() => uploading = true);

                // FIX: Ensure order['id'] is an int. Use null coalescing if it might be null.
                // The API example shows 'designer_order_id' as the ID field.
                // Assuming 'id' in your `order` map corresponds to 'designer_order_id' from the API.
                final int orderId = order['designer_order_id'] as int? ?? 0;
                if (orderId == 0) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("❌ Invalid order ID. Cannot update.")));
                  }
                  setStateDialog(() => uploading = false);
                  return;
                }

                await updateOrder(
                  orderId, // Pass the safely extracted int ID
                  themeController.text,
                  weightController.text,
                  priceController.text,
                  qtyController.text,
                  msgController.text,
                  designImage,
                  printImage,
                  audioFile,
                );
                setStateDialog(() => uploading = false);
                if (mounted) Navigator.pop(context);
              },
              child: uploading ? const CircularProgressIndicator() : const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> updateOrder(int id, String theme, String weight, String price, String qty, String message, File? design, File? printFile, File? audio) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';

    final uri = Uri.parse("http://backend.royalbakers.co.in:8004/designer/designer-cake/orders/$id/update");
    final request = http.MultipartRequest('PUT', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['theme'] = theme
      ..fields['weight'] = weight
      ..fields['price'] = price
      ..fields['quantity'] = qty
      ..fields['message_on_cake'] = message;

    if (design != null) {
      request.files.add(await http.MultipartFile.fromPath('design_image', design.path));
    }
    if (printFile != null) {
      request.files.add(await http.MultipartFile.fromPath('print_image', printFile.path));
    }
    if (audio != null) {
      request.files.add(await http.MultipartFile.fromPath('audio_instruction', audio.path));
    }

    // --- Print API Call Request ---
    print('API Request:');
    print('  Method: ${request.method}');
    print('  URL: ${request.url}');
    print('  Headers: ${request.headers}');
    print('  Fields: ${request.fields}');
    if (request.files.isNotEmpty) {
      print('  Files:');
      for (var file in request.files) {
        print('    - Field Name: ${file.field}');
        print('      Filename: ${file.filename ?? "N/A"}');
        print('      Content Type: ${file.contentType}');
      }
    }
    // --- End Print API Call Request ---

    try {
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      // --- Print API Call Response ---
      print('API Response:');
      print('  Status Code: ${response.statusCode}');
      print('  Response Body: $responseBody');
      // --- End Print API Call Response ---

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Order updated successfully!")));
        }
        fetchOrders(); // Refresh orders after successful update
      } else {
        if (mounted) {
          // Show a more user-friendly error message, with details in print for debugging
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("❌ Failed to update order. Status: ${response.statusCode}")),
          );
        }
      }
    } catch (e) {
      // Keep print for detailed exception, show general network error to user via SnackBar
      print('Network error during order update: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Network error during order update: $e")),
        );
      }
    }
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
          title: Text("Order ID: ${order['designer_order_id'] ?? 'N/A'}", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text("Theme: ${order['theme'] ?? 'N/A'}"),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                Text("Weight: ${order['weight'] ?? 'N/A'} kg"),
                Text("Price: ₹${order['price'] ?? 'N/A'}"),
                Text("Qty: ${order['quantity'] ?? 'N/A'}"),
                Text("Status: ${order['order_status'] ?? 'N/A'}", style: const TextStyle(color: Colors.blue)),
                Text("Date: ${formatDate(order['created_at'])}"),
              ],
            ),
            const SizedBox(height: 10),
            if (order['design_image'] != null)
              Image.network(
                Uri.encodeFull("http://backend.royalbakers.co.in:8004/${order['design_image']}"),
                height: 100,
                errorBuilder: (_, __, ___) => const Text("Image not found"),
              ),
            if (order['print_image'] != null)
              Image.network(
                Uri.encodeFull("http://backend.royalbakers.co.in:8004/${order['print_image']}"),
                height: 100,
                errorBuilder: (_, __, ___) => const Text("Image not found"),
              ),
            const SizedBox(height: 10),
            if (order['audio_instruction'] != null)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                onPressed: () => _playAudio(order['audio_instruction']),
                icon: Icon(_currentAudio == order['audio_instruction'] ? Icons.stop_circle : Icons.play_circle_fill),
                label: const Text("Play Audio Instruction"),
              ),
            const SizedBox(height: 10),
            order['order_status'] == 'PLACED'
                ? ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
              onPressed: () => editOrderDialog(order),
              icon: const Icon(Icons.edit),
              label: const Text("Edit Order"),
            )
                : Tooltip(
              message: "Only orders with status PLACED can be edited",
              child: ElevatedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline),
                label: const Text("Edit Locked"),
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
        title: const Text('📝 Edit Designer Cake Orders', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.deepOrange,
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

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}