import 'package:flutter/material.dart';

class OrderGroupTile extends StatelessWidget {
  final int orderId;
  final int totalQty;
  final double totalPrice;
  final bool isExpanded;
  final VoidCallback onToggle;
  final VoidCallback? onAcceptAll;
  final VoidCallback? onShipAll;
  final List<Widget> cakeTiles;
  final List<Map<String, dynamic>> rawCakes;
  final String? createdAt;

  const OrderGroupTile({
    super.key,
    required this.orderId,
    required this.totalQty,
    required this.totalPrice,
    required this.isExpanded,
    required this.onToggle,
    this.onAcceptAll,
    this.onShipAll,
    required this.cakeTiles,
    required this.rawCakes,
    this.createdAt,
  });

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      return "${dt.day}/${dt.month}/${dt.year}";
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPlaced = rawCakes.any((c) => c['order_status'] == 'PLACED');
    final canShipAll = rawCakes.any((c) => c['order_status'] == 'ACCEPTED');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isExpanded ? Colors.teal.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isExpanded ? Colors.teal.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            ListTile(
              tileColor: isExpanded
                  ? Colors.teal.shade100.withOpacity(0.2)
                  : Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(
                "🧳 Regular Order #$orderId",
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "🛒 Total: ₹${totalPrice.toStringAsFixed(2)} | 📦 Qty: $totalQty",
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                  if (createdAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, size: 13, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(createdAt!),
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isExpanded && hasPlaced && onAcceptAll != null)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: onAcceptAll,
                      child: const Text("Accept All", style: TextStyle(fontSize: 12, color: Colors.white)),
                    ),
                  if (isExpanded && canShipAll && onShipAll != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: onShipAll,
                        child: const Text("Ship All", style: TextStyle(fontSize: 12, color: Colors.white)),
                      ),
                    ),
                  IconButton(
                    icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                    onPressed: onToggle,
                  ),
                ],
              ),
            ),
            if (isExpanded)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(children: cakeTiles),
              ),
          ],
        ),
      ),
    );
  }
}
