import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class FactoryPage extends StatefulWidget {
  @override
  State<FactoryPage> createState() => _FactoryPageState();
}

class _FactoryPageState extends State<FactoryPage> {
  List factories = [];
  bool loading = true;
  Set<int> expandedIndexes = {};

  @override
  void initState() {
    super.initState();
    fetchFactories();
  }

  Future<void> fetchFactories() async {
    setState(() => loading = true);
    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-factories'),
      headers: {'accept': 'application/json'},
    );
    if (response.statusCode == 200) {
      setState(() {
        factories = jsonDecode(response.body);
        loading = false;
      });
    } else {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text("Failed to load factories"),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> showAddFactoryDialog() async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    final addressController = TextEditingController();
    final dobController = TextEditingController();
    String role = "FACTORY";

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 24,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.factory, color: Colors.teal, size: 28),
                    SizedBox(width: 8),
                    Text(
                      "Add Factory",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.teal,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.person),
                    labelText: "Name",
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter name" : null,
                ),
                SizedBox(height: 10),
                TextFormField(
                  controller: phoneController,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.phone),
                    labelText: "Phone Number",
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter phone" : null,
                ),
                SizedBox(height: 10),
                TextFormField(
                  controller: emailController,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.email),
                    labelText: "Email",
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter email" : null,
                ),
                SizedBox(height: 10),
                TextFormField(
                  controller: addressController,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.location_on),
                    labelText: "Address",
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter address" : null,
                ),
                SizedBox(height: 10),
                TextFormField(
                  controller: dobController,
                  readOnly: true,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.cake),
                    labelText: "DOB (YYYY-MM-DD)",
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  onTap: () async {
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime(2000),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      dobController.text = picked.toIso8601String().substring(0, 10);
                    }
                  },
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter DOB" : null,
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        icon: Icon(Icons.cancel, color: Colors.grey),
                        label: Text("Cancel"),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: Icon(Icons.save),
                        label: Text("Save"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            Navigator.pop(context);
                            await addFactory(
                              name: nameController.text.trim(),
                              phone: phoneController.text.trim(),
                              email: emailController.text.trim(),
                              address: addressController.text.trim(),
                              dob: dobController.text.trim(),
                              role: role,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> addFactory({
    required String name,
    required String phone,
    required String email,
    required String address,
    required String dob,
    required String role,
  }) async {
    final response = await http.post(
      Uri.parse('http://backend.royalbakers.co.in:8004/auth/signup'),
      headers: {
        'accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        "name": name,
        "phone_number": phone,
        "email": email,
        "address": address,
        "dob": dob,
        "role": role,
      }),
    );
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text("Factory added successfully"),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
      fetchFactories();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text("Failed to add factory"),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.factory, color: Colors.white),
            SizedBox(width: 8),
            Text('All Factories'),
          ],
        ),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            tooltip: "Refresh",
            onPressed: fetchFactories,
          ),
        ],
      ),
      body: loading
          ? Center(child: CircularProgressIndicator())
          : factories.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.factory, size: 60, color: Colors.grey),
                      SizedBox(height: 12),
                      Text("No factories found", style: TextStyle(fontSize: 18, color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.only(top: 18, left: 12, right: 12, bottom: 80),
                  itemCount: factories.length,
                  separatorBuilder: (_, __) => Divider(),
                  itemBuilder: (context, i) {
                    final factory = factories[i];
                    final expanded = expandedIndexes.contains(i);
                    return Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          setState(() {
                            if (expanded) {
                              expandedIndexes.remove(i);
                            } else {
                              expandedIndexes.add(i);
                            }
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.teal[100],
                                    child: Icon(Icons.factory, color: Colors.teal),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      factory['name'],
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    expanded ? Icons.expand_less : Icons.expand_more,
                                    color: Colors.teal,
                                  ),
                                ],
                              ),
                              if (expanded) ...[
                                SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                                    SizedBox(width: 4),
                                    Text(factory['phone_number']),
                                  ],
                                ),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.email, size: 16, color: Colors.grey[600]),
                                    SizedBox(width: 4),
                                    Text(factory['email']),
                                  ],
                                ),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                                    SizedBox(width: 4),
                                    Expanded(child: Text(factory['address'])),
                                  ],
                                ),
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(Icons.verified_user, size: 16, color: Colors.grey[600]),
                                    SizedBox(width: 4),
                                    Text(factory['role']),
                                  ],
                                ),
                              ]
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        icon: Icon(Icons.add_business),
        label: Text("Add Factory"),
        backgroundColor: Colors.teal,
        onPressed: showAddFactoryDialog,
      ),
    );
  }
}