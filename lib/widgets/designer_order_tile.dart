import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class DesignerOrderTile extends StatelessWidget {
  final int orderId;
  final String status;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget cakeTile;
  final String? designImage;
  final String? printImage;
  final String? createdAt;

  const DesignerOrderTile({
    super.key,
    required this.orderId,
    required this.status,
    required this.isExpanded,
    required this.onToggle,
    required this.cakeTile,
    this.designImage,
    this.printImage,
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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isExpanded ? Colors.purple.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isExpanded ? Colors.purple.withOpacity(0.25) : Colors.grey.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              tileColor: isExpanded
                  ? Colors.deepPurple.shade100.withOpacity(0.2)
                  : Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              title: Text(
                "🎨 Designer Order #$orderId",
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text("Status: $status", style: TextStyle(fontSize: 13, color: Colors.grey.shade800)),
                  if (createdAt != null)
                    Text("📅 Date: ${_formatDate(createdAt!)}",
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              trailing: IconButton(
                icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                onPressed: onToggle,
              ),
            ),
            if (isExpanded) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: cakeTile,
              ),
              const SizedBox(height: 10),
              if (designImage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("🎨 Design Image", style: TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: designImage!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
                          errorWidget: (_, __, ___) => const Center(child: Icon(Icons.broken_image)),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              if (printImage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("🖨️ Print Image", style: TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: printImage!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
                          errorWidget: (_, __, ___) => const Center(child: Icon(Icons.broken_image)),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
