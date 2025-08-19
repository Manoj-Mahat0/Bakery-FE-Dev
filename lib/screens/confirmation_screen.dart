// confirmation_screen.dart
import 'package:flutter/material.dart';

class ConfirmationScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const ConfirmationScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("✅ Order Confirmed"), backgroundColor: Colors.green),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("🎉 Your order has been placed!", style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            Text("Order ID: ${data['designer_order_id']}", style: const TextStyle(fontSize: 16)),
            Text("Theme: ${data['theme']}", style: const TextStyle(fontSize: 16)),
            Text("Price: ₹${data['price']}", style: const TextStyle(fontSize: 16)),
            Text("Quantity: ${data['quantity']}", style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 10),
            const Text("📷 Design Image:"),
            Image.network("http://backend.royalbakers.co.in:8004/${data['design_image']}", height: 100),
            const SizedBox(height: 10),
            const Text("🖨️ Print Image:"),
            Image.network("http://backend.royalbakers.co.in:8004/${data['print_image']}", height: 100),
            const SizedBox(height: 10),
            const Text("🎧 Instruction Audio: (link below)"),
            Text(
              "http://backend.royalbakers.co.in:8004/${data['audio_instruction']}",
              style: const TextStyle(color: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }
}
