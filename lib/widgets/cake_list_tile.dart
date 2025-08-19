import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class CakeListTile extends StatelessWidget {
  final Map cake;
  final Function() onEdit;
  final Function() onDelete;

  const CakeListTile({
    required this.cake,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Slidable(
      key: ValueKey(cake['id']),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.blue,
            icon: Icons.edit,
            autoClose: true,
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.red,
            icon: Icons.delete,
            autoClose: true,
          ),
        ],
      ),
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: Color(0xFFFFF7F9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: Colors.pink.shade100,
            child: Icon(Icons.cake, color: Colors.pink, size: 28),
          ),
          title: Text(cake['name'], style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          subtitle: Text('Weight: ${cake['weight']}', style: TextStyle(color: Colors.grey[600])),
          trailing: Text(
            '₹${cake['price']}',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.green.shade700),
          ),
        ),
      ),
    );
  }
}
