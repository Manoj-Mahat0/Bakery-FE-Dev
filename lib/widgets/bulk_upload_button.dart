import 'package:flutter/material.dart';

class BulkUploadButton extends StatelessWidget {
  final VoidCallback onPressed;

  const BulkUploadButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      backgroundColor: Colors.pink,
      foregroundColor: Colors.white,
      icon: Icon(Icons.upload_file),
      label: Text("Bulk Upload"),
      onPressed: onPressed,
    );
  }
}
