import 'package:flutter/material.dart';

class OrderActionButtons extends StatelessWidget {
  final String orderStatus;
  final VoidCallback? onAccept;
  final VoidCallback? onShip;

  const OrderActionButtons({
    super.key,
    required this.orderStatus,
    this.onAccept,
    this.onShip,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onAccept != null)
          ElevatedButton(
            onPressed: onAccept,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple, // 🔵 Change to your desired color
              foregroundColor: Colors.white,  // 🟢 Text/Icon color
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text("Accept"),
          ),
        if (onShip != null)
          ElevatedButton(
            onPressed: onShip,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple, // 🔵 Change to your desired color
              foregroundColor: Colors.white,  // 🟢 Text/Icon color
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text("Ship"),
          ),
        if (orderStatus == "SHIPPED")
          ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
            child: const Text("Shipped"),
          ),
      ],
    );
  }

}
