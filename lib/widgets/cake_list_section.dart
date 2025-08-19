import 'package:flutter/material.dart';
import 'cake_list_tile.dart';

class CakeListSection extends StatelessWidget {
  final List cakes;
  final Function(int, String) onEdit;
  final Function(int) onDelete;

  const CakeListSection({
    super.key,
    required this.cakes,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        // const Text("Available Cakes", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Expanded(
          child: ListView.builder(
            itemCount: cakes.length,
            itemBuilder: (context, index) {
              final cake = cakes[index];
              return CakeListTile(
                cake: cake,
                onEdit: () => onEdit(cake['id'], cake['name']),
                onDelete: () => onDelete(cake['id']),
              );
            },
          ),
        ),
      ],
    );
  }
}
