import 'package:bakers/screens/store_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'main_store_dashboard.dart';
import 'factory_dashboard.dart';

class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final phoneController = TextEditingController();
  final dobController = TextEditingController();
  bool loading = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);

    final url = Uri.parse('http://backend.royalbakers.co.in:8004/auth/login');
    final headers = {'Content-Type': 'application/json'};
    final body = {
      "phone_number": phoneController.text.trim(),
      "dob": dobController.text.trim(),
    };

    // 🔍 Print request details
    print("🔸 Sending POST request to: $url");
    print("🔸 Request Headers: $headers");
    print("🔸 Request Body: ${jsonEncode(body)}");

    final response = await http.post(
      url,
      headers: headers,
      body: jsonEncode(body),
    );

    // 🔍 Print response details
    print("🔹 Response Status Code: ${response.statusCode}");
    print("🔹 Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['access_token']);
      await prefs.setString('name', data['user']);
      await prefs.setString('role', data['role']);
      await prefs.setInt('store_id', data['id']);

      if (data['role'] == "MAIN_STORE") {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainStoreDashboard()));
      } else if (data['role'] == "STORE") {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => StoreDashboard()));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FactoryDashboard()));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text("Invalid credentials"),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }


    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      body: Center(
        child: SingleChildScrollView(
          child: Card(
            elevation: 12,
            margin: EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.blue[100],
                      child: Icon(Icons.lock, size: 48, color: Colors.blue[700]),
                    ).animate().fadeIn(duration: 600.ms),
                    SizedBox(height: 16),
                    Text(
                      'Welcome Back!',
                      style: GoogleFonts.poppins(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Login to your account',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.blueGrey[600],
                      ),
                    ),
                    SizedBox(height: 32),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.phone_android),
                        labelText: "Phone Number",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'Enter phone number';
                        if (!RegExp(r'^\d{10}$').hasMatch(value.trim())) return 'Enter valid 10-digit number';
                        return null;
                      },
                    ),
                    SizedBox(height: 18),
                    TextFormField(
                      controller: dobController,
                      readOnly: true,
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.cake),
                        labelText: "DOB (YYYY-MM-DD)",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return 'Enter DOB';
                        if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value.trim())) return 'Format: YYYY-MM-DD';
                        return null;
                      },
                    ),
                    SizedBox(height: 28),
                    loading
                        ? CircularProgressIndicator()
                        : ElevatedButton.icon(
                            icon: Icon(Icons.login),
                            label: Text("Login", style: GoogleFonts.poppins(fontSize: 18)),
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              backgroundColor: Colors.blue[700],
                              foregroundColor: Colors.white,
                            ),
                            onPressed: login,
                          ).animate().fadeIn(duration: 400.ms, delay: 200.ms),
                    SizedBox(height: 18),
                    TextButton.icon(
                      icon: Icon(Icons.help_outline, color: Colors.blueGrey),
                      label: Text("Need help?", style: GoogleFonts.poppins(color: Colors.blueGrey)),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.blue),
                                SizedBox(width: 8),
                                Text("Help"),
                              ],
                            ),
                            content: Text("Contact support at support@bakers.com"),
                            actions: [
                              TextButton(
                                child: Text("OK"),
                                onPressed: () => Navigator.pop(context),
                              )
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}