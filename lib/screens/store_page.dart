import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class StorePage extends StatefulWidget {
  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  List stores = [];
  bool loading = true;
  Set<int> expandedIndexes = {}; // Track expanded cards

  @override
  void initState() {
    super.initState();
    fetchStores();
  }

  Future<void> fetchStores() async {
    setState(() => loading = true);
    final response = await http.get(
      Uri.parse('http://backend.royalbakers.co.in:8004/stores/all-stores'),
      headers: {'accept': 'application/json'},
    );
    if (response.statusCode == 200) {
      setState(() {
        stores = jsonDecode(response.body);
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
              Text("Failed to load stores"),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> updateStore({
    required int id,
    required String name,
    required String phone,
    required String address,
    required String dob, // <-- Added DOB
    required BuildContext context, // <-- Ensure context is passed
    required VoidCallback fetchStores, // <-- Make fetchStores passed if needed
  }) async {
    final response = await http.put(
      Uri.parse('http://backend.royalbakers.co.in:8004/stores/update-store/$id'),
      headers: {
        'accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'phone_number': phone,
        'address': address,
        'dob': dob, // <-- Include dob in request
      }),
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Store updated successfully"),
        backgroundColor: Colors.green,
      ));
      fetchStores(); // <-- Call only if needed
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Failed to update store"),
        backgroundColor: Colors.red,
      ));
    }
  }


  Future<void> deleteStore(int id) async {
    final url = Uri.parse('http://backend.royalbakers.co.in:8004/stores/delete-store/$id');

    print("🔗 DELETE Request to: $url");

    try {
      final response = await http.delete(
        url,
        headers: {'accept': 'application/json'},
      );

      print("📤 DELETE Request Headers: ${response.request?.headers}");
      print("📥 Response Status Code: ${response.statusCode}");
      print("📥 Response Body: ${response.body}");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Store deleted successfully"),
          backgroundColor: Colors.green,
        ));
        fetchStores();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Failed to delete store"),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      print("❌ Error during DELETE: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Network error"),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> showEditStoreDialog(Map store) async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: store['name']);
    final phoneController = TextEditingController(text: store['phone_number']);
    final addressController = TextEditingController(text: store['address']);
    final dobController = TextEditingController(text: store['dob'] ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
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
                    Icon(Icons.edit, color: Colors.deepPurple),
                    SizedBox(width: 8),
                    Text("Edit Store", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  ],
                ),
                SizedBox(height: 18),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(labelText: "Name", prefixIcon: Icon(Icons.store)),
                  validator: (v) => v!.isEmpty ? "Enter name" : null,
                ),
                SizedBox(height: 10),
                TextFormField(
                  controller: phoneController,
                  decoration: InputDecoration(labelText: "Phone Number", prefixIcon: Icon(Icons.phone)),
                  validator: (v) => v!.isEmpty ? "Enter phone number" : null,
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
                      initialDate: DateTime.tryParse(dobController.text) ?? DateTime(2000),
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      dobController.text = picked.toIso8601String().substring(0, 10);
                    }
                  },
                  validator: (v) => v == null || v.trim().isEmpty ? "Enter DOB" : null,
                ),

                SizedBox(height: 10),
                TextFormField(
                  controller: addressController,
                  decoration: InputDecoration(labelText: "Address", prefixIcon: Icon(Icons.location_on)),
                  validator: (v) => v!.isEmpty ? "Enter address" : null,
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
                        label: Text("Update"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            await updateStore(
                              id: store['id'],
                              name: nameController.text.trim(),
                              phone: phoneController.text.trim(),
                              address: addressController.text.trim(),
                              dob: dobController.text.trim(),
                              context: context,
                              fetchStores: fetchStores,
                            );
                            Navigator.pop(context); // ✅ Close bottom sheet after success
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.deepPurple, Colors.deepPurpleAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurple.withOpacity(0.2),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 16, left: 24, right: 24, bottom: 28),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 28,
                  child: Icon(Icons.store, color: Colors.deepPurple, size: 32),
                ),
                SizedBox(width: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "All Stores",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.list_alt, color: Colors.white70, size: 18),
                        SizedBox(width: 6),
                        Text(
                          "Manage and add stores",
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      ],
                    ),
                  ],
                ),
                Spacer(),
                IconButton(
                  icon: Icon(Icons.refresh, color: Colors.white),
                  tooltip: "Refresh",
                  onPressed: fetchStores,
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator())
                : stores.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.store_mall_directory, size: 60, color: Colors.grey),
                  SizedBox(height: 12),
                  Text("No stores found", style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            )
                : ListView.separated(
              padding: EdgeInsets.only(top: 18, left: 12, right: 12, bottom: 80),
              itemCount: stores.length,
              separatorBuilder: (_, __) => Divider(),
              itemBuilder: (context, i) {
                final store = stores[i];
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
                          expandedIndexes.clear();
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
                                backgroundColor: store['role'] == "MAIN_STORE"
                                    ? Colors.deepPurple[100]
                                    : Colors.orange[100],
                                child: Icon(
                                  store['role'] == "MAIN_STORE" ? Icons.home_work : Icons.store,
                                  color: store['role'] == "MAIN_STORE"
                                      ? Colors.deepPurple
                                      : Colors.orange,
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  store['name'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              Icon(
                                expanded ? Icons.expand_less : Icons.expand_more,
                                color: Colors.deepPurple,
                              ),
                            ],
                          ),
                          if (expanded) ...[
                            SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                                SizedBox(width: 4),
                                Text(store['phone_number']),
                              ],
                            ),
                            SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.email, size: 16, color: Colors.grey[600]),
                                SizedBox(width: 4),
                                Text(store['email']),
                              ],
                            ),
                            SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                                SizedBox(width: 4),
                                Expanded(child: Text(store['address'])),
                              ],
                            ),
                            SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.verified_user, size: 16, color: Colors.grey[600]),
                                SizedBox(width: 4),
                                Text(store['role']),
                              ],
                            ),
                            SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => showEditStoreDialog(store),
                                  icon: Icon(Icons.edit, color: Colors.deepPurple),
                                  label: Text("Edit"),
                                ),
                                SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () async {
                                    final confirm = await showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: Text("Delete Store"),
                                        content: Text("Are you sure you want to delete this store?"),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, false),
                                            child: Text("Cancel"),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx, true),
                                            child: Text("Delete", style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await deleteStore(store['id']);
                                    }
                                  },
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  label: Text("Delete", style: TextStyle(color: Colors.red)),
                                ),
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: Icon(Icons.add_business),
        label: Text("Add Store"),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        onPressed: () => showAddStoreDialog(),
      ),
    );
  }

  Future<void> showAddStoreDialog() async {
    final _formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    final addressController = TextEditingController();
    final dobController = TextEditingController();
    String role = "STORE";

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
                    Icon(Icons.add_business, color: Colors.deepPurple, size: 28),
                    SizedBox(width: 8),
                    Text(
                      "Add Store",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: Colors.deepPurple,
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
                SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.verified_user),
                    labelText: "Role",
                  ),
                  items: [
                    DropdownMenuItem(
                      child: Row(children: [Icon(Icons.store), SizedBox(width: 8), Text("STORE")]),
                      value: "STORE",
                    ),
                    DropdownMenuItem(
                      child: Row(children: [Icon(Icons.home_work), SizedBox(width: 8), Text("MAIN_STORE")]),
                      value: "MAIN_STORE",
                    ),
                  ],
                  onChanged: (v) => role = v ?? "STORE",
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
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple,foregroundColor: Colors.white),
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            Navigator.pop(context);
                            await addStore(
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

  Future<void> addStore({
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
              Text("Store added successfully"),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );
      fetchStores(); // reload list
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text("Failed to add store"),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
