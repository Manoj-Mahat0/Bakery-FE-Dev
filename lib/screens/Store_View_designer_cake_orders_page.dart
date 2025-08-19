import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart';
import 'package:http_parser/http_parser.dart';

class DesignerCakeOrdersPage extends StatefulWidget {
  const DesignerCakeOrdersPage({super.key});

  @override
  State<DesignerCakeOrdersPage> createState() => _DesignerCakeOrdersPageState();
}

class _DesignerCakeOrdersPageState extends State<DesignerCakeOrdersPage> {
  List<dynamic> _orders = [];
  Set<int> _expanded = {};
  final AudioPlayer _player = AudioPlayer();
  bool _loading = true;
  String? _currentAudio;

  @override
  void initState() {
    super.initState();
    fetchOrders();
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        setState(() => _currentAudio = null);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> fetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final role = prefs.getString('role');
    final storeId = prefs.getInt('store_id');

    final res = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (res.statusCode == 200) {
      List<dynamic> fetched = jsonDecode(res.body);

      // Filter for STORE role based on user_id
      if (role?.toLowerCase() == 'store' && storeId != null) {
        fetched = fetched.where((order) => order['user_id'] == storeId).toList();
      }

      // Sort descending
      fetched.sort((a, b) {
        final aDate = a['created_at'];
        final bDate = b['created_at'];
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return DateTime.parse(bDate).compareTo(DateTime.parse(aDate));
      });

      final updated = fetched.map<Map<String, dynamic>>((dynamic order) {
        final map = Map<String, dynamic>.from(order as Map);
        String replaceBase(String url) {
          url = url.replaceFirst('https://new-backery.onrender.com', 'http://backend.royalbakers.co.in:8004');
          return url.replaceFirst('http://backend.royalbakers.co.in:8004media/', 'http://backend.royalbakers.co.in:8004/media/');
        }

        map['design_image'] = replaceBase(map['design_image'] ?? '');
        map['print_image'] = replaceBase(map['print_image'] ?? '');
        map['audio_instruction'] = replaceBase(map['audio_instruction'] ?? '');
        return map;
      }).toList();

      setState(() {
        _orders = updated;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
        SnackBar(content: Text("Failed to fetch orders: ${res.statusCode}")),
      );
    }
  }

  String formatDate(dynamic dateStr) {
    if (dateStr == null) return "Not Available";
    try {
      final dateTime = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
    } catch (_) {
      return "Invalid date";
    }
  }

  Future<void> _updateOrder(int orderId, String theme, double weight, double price, int quantity,
      String message, File? designImage, File? printImage, File? audioFile) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final uri = Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/orders/$orderId/update');
    final request = http.MultipartRequest('PUT', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['theme'] = theme;
    request.fields['weight'] = weight.toString();
    request.fields['price'] = price.toString();
    request.fields['quantity'] = quantity.toString();
    request.fields['message_on_cake'] = message;

    if (designImage != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'design_image', designImage.path,
        contentType: MediaType('image', 'jpeg'),
        filename: basename(designImage.path),
      ));
    }
    if (printImage != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'print_image', printImage.path,
        contentType: MediaType('image', 'jpeg'),
        filename: basename(printImage.path),
      ));
    }
    if (audioFile != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'audio_instruction', audioFile.path,
        contentType: MediaType('audio', 'mpeg'),
        filename: basename(audioFile.path),
      ));
    }

    final response = await request.send();
    final respStr = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      if (!mounted) return;
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
          const SnackBar(content: Text("Order updated successfully!")));
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
          SnackBar(content: Text("Update failed: $respStr")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("🎨 Designer Orders"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
          ? const Center(child: Text("No orders found"))
          : ListView.builder(
        itemCount: _orders.length,
        itemBuilder: (_, index) {
          final order = _orders[index];
          return _EditableOrderCard(
            order: order,
            formatDate: formatDate,
            player: _player,
            currentAudio: _currentAudio,
            onRefresh: fetchOrders,
            updateAudio: (audio) => setState(() => _currentAudio = audio),
            updateOrder: _updateOrder,
          );
        },
      ),
    );
  }
}

class _EditableOrderCard extends StatefulWidget {
  final Map<String, dynamic> order;
  final String Function(dynamic) formatDate;
  final AudioPlayer player;
  final String? currentAudio;
  final VoidCallback onRefresh;
  final Function(String?) updateAudio;
  final Future<void> Function(int, String, double, double, int, String, File?, File?, File?) updateOrder;

  const _EditableOrderCard({
    required this.order,
    required this.formatDate,
    required this.player,
    required this.currentAudio,
    required this.onRefresh,
    required this.updateAudio,
    required this.updateOrder,
  });

  @override
  State<_EditableOrderCard> createState() => _EditableOrderCardState();
}

class _EditableOrderCardState extends State<_EditableOrderCard> {
  bool isExpanded = false;
  bool isEdit = false;

  late TextEditingController themeCtrl;
  late TextEditingController priceCtrl;
  late TextEditingController weightCtrl;
  late TextEditingController quantityCtrl;
  late TextEditingController messageCtrl;

  File? designImage;
  File? printImage;
  File? audioFile;

   String baseUrl = 'http://backend.royalbakers.co.in:8004/';

  @override
  void initState() {
    super.initState();
    themeCtrl = TextEditingController(text: widget.order['theme']);
    priceCtrl = TextEditingController(text: widget.order['price'].toString());
    weightCtrl = TextEditingController(text: widget.order['weight'].toString());
    quantityCtrl = TextEditingController(text: widget.order['quantity'].toString());
    messageCtrl = TextEditingController(text: widget.order['message_on_cake']);
  }

  Future<void> pickFile(Function(File) onPick, {List<String>? allowed}) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: allowed);
    if (result != null && result.files.single.path != null) {
      onPick(File(result.files.single.path!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioUrl = widget.order['audio_instruction'];
    final isPlaying = widget.currentAudio == audioUrl;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(backgroundImage: NetworkImage(widget.order['design_image']), radius: 26),
            title: Text(widget.order['theme'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("₹${widget.order['price']} • ${widget.order['weight']} kg"),
                Text("Status: ${widget.order['order_status']}"),
                Text("📅 ${widget.formatDate(widget.order['created_at'])}",
                    style: TextStyle(fontSize: 12, color: Colors.grey[700])),
              ],
            ),
            trailing: IconButton(
              icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
              onPressed: () => setState(() => isExpanded = !isExpanded),
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  isEdit
                      ? Column(
                    children: [
                      _buildTextField("Theme", themeCtrl),
                      _buildTextField("Price", priceCtrl, isNumber: true),
                      _buildTextField("Weight", weightCtrl, isNumber: true),
                      _buildTextField("Quantity", quantityCtrl, isNumber: true),
                      _buildTextField("Message", messageCtrl),
                      Row(
                        children: [
                          ElevatedButton(
                              onPressed: () => pickFile((f) => designImage = f, allowed: ['jpg', 'png']),
                              child: const Text("Pick Design Image")),
                          const SizedBox(width: 10),
                          ElevatedButton(
                              onPressed: () => pickFile((f) => printImage = f, allowed: ['jpg', 'png']),
                              child: const Text("Pick Print Image")),
                        ],
                      ),
                      ElevatedButton(
                          onPressed: () => pickFile((f) => audioFile = f, allowed: ['mp3', 'm4a']),
                          child: const Text("Pick Audio")),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () async {
                              await widget.updateOrder(
                                widget.order['designer_order_id'],
                                themeCtrl.text,
                                double.parse(weightCtrl.text),
                                double.parse(priceCtrl.text),
                                int.parse(quantityCtrl.text),
                                messageCtrl.text,
                                designImage,
                                printImage,
                                audioFile,
                              );
                              widget.onRefresh();
                              setState(() => isEdit = false);
                            },
                            child: const Text("Save Changes"),
                          ),
                          const SizedBox(width: 12),
                          TextButton(onPressed: () => setState(() => isEdit = false), child: const Text("Cancel"))
                        ],
                      )
                    ],
                  )
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("🎂 Message: ${widget.order['message_on_cake']}"),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildImage("Design", widget.order['design_image']),
                          const SizedBox(width: 12),
                          _buildImage("Print", widget.order['print_image']),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: audioUrl == null || audioUrl.isEmpty
                            ? null
                            : () async {
                          try {
                            if (isPlaying) {
                              await widget.player.stop();
                              widget.updateAudio(null);
                            } else {
                              await widget.player.setUrl(audioUrl);
                              await widget.player.play();
                              widget.updateAudio(audioUrl);
                            }
                          } catch (_) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Error playing audio")));
                          }
                        },
                        icon: Icon(isPlaying ? Icons.pause_circle : Icons.play_circle),
                        label: const Text("Play Audio"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple,foregroundColor: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                          onPressed: () => setState(() => isEdit = true),
                          icon: const Icon(Icons.edit),
                          label: const Text("Edit")),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isNumber = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildImage(String label, String url) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: url.isNotEmpty
                ? Image.network(
              url.startsWith('http') ? url : '$baseUrl$url',
              height: 90,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 90,
                color: Colors.grey[300],
                alignment: Alignment.center,
                child: const Text("Image load failed"),
              ),
            )

                : Container(
              height: 90,
              color: Colors.grey[300],
              alignment: Alignment.center,
              child: const Text("No image"),
            ),
          )
        ],
      ),
    );
  }
}
