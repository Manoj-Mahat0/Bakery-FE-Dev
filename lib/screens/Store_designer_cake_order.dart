import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:cross_file/cross_file.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waveform_recorder/waveform_recorder.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_expandable_fab/flutter_expandable_fab.dart';
// import 'Store_View_designer_cake_orders_page.dart'; // This line is commented in your original code
import 'View_designer_cake_orders_page.dart';
import 'confirmation_screen.dart';
import 'edit_designer_cake_orders_page.dart';

final scaffoldKey = GlobalKey<ScaffoldMessengerState>();

class DesignerCakeOrderPage extends StatefulWidget {
  const DesignerCakeOrderPage({super.key});

  @override
  State<DesignerCakeOrderPage> createState() => _DesignerCakeOrderPageState();
}

class _DesignerCakeOrderPageState extends State<DesignerCakeOrderPage> {
  final _formKey = GlobalKey<FormState>();
  final GlobalKey<ExpandableFabState> _fabKey = GlobalKey<ExpandableFabState>();

  final themeController = TextEditingController();
  final messageController = TextEditingController();
  final priceController = TextEditingController();
  final quantityController = TextEditingController();
  final weightController = TextEditingController();

  File? designImage;
  File? printImage;
  XFile? audioInstruction;
  bool isRecording = false;
  final _waveController = WaveformRecorderController();
  final _audioPlayer = AudioPlayer();
  bool submitting = false;

  List<dynamic> factories = [];
  int? selectedFactoryId;

  @override
  void initState() {
    super.initState();
    fetchFactories();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _audioPlayer.dispose();
    themeController.dispose();
    messageController.dispose();
    priceController.dispose();
    quantityController.dispose();
    weightController.dispose();
    super.dispose();
  }

  Future<void> fetchFactories() async {
    final response = await http.get(Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-factories'));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        factories = data;
        if (factories.isNotEmpty) {
          selectedFactoryId = factories.first['id'];
        }
      });
    }
  }

  Future<void> pickFile(Function(File) onPicked, List<String> allowedExts) async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: allowedExts);
    if (result != null && result.files.single.path != null) {
      onPicked(File(result.files.single.path!));
    }
  }

  Future<void> toggleRecording() async {
    if (_waveController.isRecording) {
      await _waveController.stopRecording();
      setState(() {
        isRecording = false;
        audioInstruction = _waveController.file;
      });
    } else {
      if (audioInstruction != null) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Replace existing recording?"),
            content: const Text("You already have a recorded instruction. Do you want to re-record?"),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Re-record")),
            ],
          ),
        );
        if (confirm != true) return;
      }

      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Microphone permission is required")),
        );
        return;
      }

      await _waveController.startRecording();
      setState(() => isRecording = true);
    }
  }

  // New function to clear all fields
  void _clearFormFields() {
    setState(() {
      themeController.clear();
      messageController.clear();
      priceController.clear();
      quantityController.clear();
      weightController.clear();
      designImage = null;
      printImage = null;
      audioInstruction = null;
      isRecording = false;
      // You might want to reset selectedFactoryId to its initial state or
      // keep the currently selected one based on your app's logic.
      // For now, let's assume it should reset to the first available factory.
      if (factories.isNotEmpty) {
        selectedFactoryId = factories.first['id'];
      } else {
        selectedFactoryId = null;
      }
    });
  }

  Future<void> submitOrder() async {
    if (!_formKey.currentState!.validate() ||
        designImage == null ||
        printImage == null ||
        audioInstruction == null ||
        selectedFactoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❗ Please complete all fields and upload all files")),
      );
      return;
    }

    setState(() => submitting = true);
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final uri = Uri.parse('http://backend.royalbakers.co.in:8004/designer/designer-cake/order');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';

    request.fields['theme'] = themeController.text;
    request.fields['message_on_cake'] = messageController.text;
    request.fields['price'] = priceController.text;
    request.fields['quantity'] = quantityController.text;
    request.fields['weight'] = weightController.text;
    request.fields['factory_id'] = selectedFactoryId.toString();

    request.files.add(await http.MultipartFile.fromPath('design_image', designImage!.path));
    request.files.add(await http.MultipartFile.fromPath('print_image', printImage!.path));
    request.files.add(await http.MultipartFile.fromPath('instruction_audio', audioInstruction!.path));

    try {
      final response = await request.send();
      setState(() => submitting = false);

      if (response.statusCode == 200) {
        final resBody = await response.stream.bytesToString();
        final data = jsonDecode(resBody);
        // Using `pushReplacement` to prevent going back to a pre-filled form
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ConfirmationScreen(data: data)));
        _clearFormFields(); // Call the clear function here
      } else {
        final error = await response.stream.bytesToString();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Failed: $error')));
      }
    } catch (e) {
      setState(() => submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('❌ Submission failed: $e')));
    }
  }

  Widget _buildTextField(TextEditingController controller, String label, bool required,
      [TextInputType keyboardType = TextInputType.text]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) => required && v!.isEmpty ? 'Required' : null,
      ),
    );
  }

  Widget fileCard(String title, File? file, IconData icon) {
    return Card(
      color: Colors.grey[100],
      child: ListTile(
        leading: Icon(icon, color: file != null ? Colors.green : Colors.grey),
        title: Text(title),
        subtitle: file != null ? Text(file.path.split('/').last) : const Text("No file selected"),
        trailing: file != null
            ? Image.file(file, width: 50, height: 50, fit: BoxFit.cover)
            : const Icon(Icons.upload_file),
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      key: scaffoldKey,
      floatingActionButtonLocation: ExpandableFab.location,
      floatingActionButton: ExpandableFab(
        key: _fabKey,
        overlayStyle: ExpandableFabOverlayStyle(
          blur: 5,
          color: Colors.black.withOpacity(0.4),
        ),
        children: [
          FloatingActionButton.small(
            heroTag: 'editOrder',
            tooltip: 'Edit Orders',
            child: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const EditDesignerCakeOrdersPage(),
                ),
              );
            },
          ),
          FloatingActionButton.small(
            heroTag: 'viewOrders',
            tooltip: 'View Orders',
            child: const Icon(Icons.list_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DesignerCakeOrdersPage(),
                ),
              );
            },
          ),
          // FloatingActionButton.small(
          //   heroTag: 'toggleFAB',
          //   tooltip: 'Toggle FAB',
          //   child: const Icon(Icons.share),
          //   onPressed: () {
          //     final state = _fabKey.currentState;
          //     if (state != null) {
          //       debugPrint('FAB isOpen: ${state.isOpen}');
          //       state.toggle();
          //     }
          //   },
          // ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.factory, color: Colors.deepPurple),
                const SizedBox(width: 8),
                if (selectedFactoryId != null)
                  Text(
                    "${factories.firstWhere((f) => f['id'] == selectedFactoryId)['name']} "
                        "(${factories.firstWhere((f) => f['id'] == selectedFactoryId)['phone_number']})",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  )
                else
                  const Text("Loading factory..."),
              ],
            ),
            const SizedBox(height: 12),
            _sectionCard("📋 Order Details", [
              _buildTextField(themeController, "🎨 Flavour", true),
              _buildTextField(weightController, "⚖️ Weight (lbs)", true, TextInputType.number),
              _buildTextField(quantityController, "🔢 Quantity", true, TextInputType.number),
              _buildTextField(priceController, "💰 Price", true, TextInputType.number),
              _buildTextField(messageController, "💌 Message on Cake", false),
            ]),
            _sectionCard("🖼 Upload Images", [
              ElevatedButton.icon(
                icon: const Icon(Icons.image),
                label: Text(designImage != null ? 'Change Design Image' : 'Upload Design Image'),
                onPressed: () => pickFile((f) => setState(() => designImage = f), ['png', 'jpg', 'jpeg']),
              ),
              fileCard("Design Image", designImage, Icons.image),
              ElevatedButton.icon(
                icon: const Icon(Icons.print),
                label: Text(printImage != null ? 'Change Print Image' : 'Upload Print Image'),
                onPressed: () => pickFile((f) => setState(() => printImage = f), ['png', 'jpg', 'jpeg']),
              ),
              fileCard("Print Image", printImage, Icons.print),
            ]),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "🎤 Voice Instruction",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: Icon(isRecording ? Icons.stop : Icons.mic),
              label: Text(isRecording ? 'Stop Recording' : 'Record Instruction'),
              onPressed: toggleRecording,
            ),
            if (audioInstruction != null) ...[
              const SizedBox(height: 10),
              const Text("🎧 Instruction Audio Recorded"),
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () async {
                    try {
                      await _audioPlayer.setFilePath(audioInstruction!.path);
                      _audioPlayer.play();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("⚠️ Playback error: $e")),
                      );
                    }
                  },
                ),
                const Text(
                  "Play Instruction",
                  style: TextStyle(color: Colors.blue ), // This text color is set to white, which might not be visible on a white background. Consider changing it if needed.
                )
              ]),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.send, color: Colors.white),
              label: submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                  : const Text("Submit Order"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: submitting ? null : submitOrder,
            ),
            const SizedBox(height: 30),
          ]),
        ),
      ),
    );
  }
}