// lib/widgets/order_group_tile.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Add this import for date formatting

class OrderGroupTile extends StatelessWidget {
  final int orderId;
  final int totalQty;
  final double totalPrice;
  final bool isExpanded;
  final VoidCallback onToggle;
  final List<Widget> cakeTiles;
  final VoidCallback onAcceptAll;
  final VoidCallback? onShipAll; // Nullable if not all conditions met
  final bool isAcceptAllLoading;
  final bool isShipAllLoading;
  final String createdAt; // Added createdAt

  const OrderGroupTile({
    super.key,
    required this.orderId,
    required this.totalQty,
    required this.totalPrice,
    required this.isExpanded,
    required this.onToggle,
    required this.cakeTiles,
    required this.onAcceptAll,
    this.onShipAll,
    required this.isAcceptAllLoading,
    required this.isShipAllLoading,
    required this.createdAt, // Required
  });

  String _formatDateTime(String dateTimeString) {
    try {
      final dateTime = DateTime.parse(dateTimeString).toLocal();
      // Example: 'Jul 16, 2025 - 06:30 PM'
      return DateFormat('MMM dd, yyyy - hh:mm a').format(dateTime);
    } catch (e) {
      return dateTimeString; // Return original if parsing fails
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6, // Slightly higher elevation
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), // More rounded
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Column(
        children: [
          ListTile(
            onTap: onToggle,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: CircleAvatar(
              backgroundColor: Colors.teal.shade50,
              child: Icon(Icons.group_work, color: Colors.teal.shade700),
            ),
            title: Text(
              "Order Group #$orderId",
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  "Items: $totalQty • Total: ₹${totalPrice.toStringAsFixed(2)}",
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
                const SizedBox(height: 2),
                Text(
                  "Placed: ${_formatDateTime(createdAt)}",
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
            trailing: Icon(
              isExpanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.teal,
              size: 30,
            ),
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Divider(height: 20, thickness: 1),
                  ...cakeTiles, // Display individual cake tiles
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isAcceptAllLoading ? null : onAcceptAll,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.lightGreen,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: isAcceptAllLoading
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                              : const Icon(Icons.check_circle_outline, color: Colors.white),
                          label: isAcceptAllLoading
                              ? const Text('')
                              : const Text("Accept All", style: TextStyle(color: Colors.white, fontSize: 15)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (onShipAll == null || isShipAllLoading) ? null : onShipAll,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange.shade400,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: isShipAllLoading
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                              : const Icon(Icons.local_shipping, color: Colors.white),
                          label: isShipAllLoading
                              ? const Text('')
                              : const Text("Ship All", style: TextStyle(color: Colors.white, fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}