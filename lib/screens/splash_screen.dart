import 'package:bakers/screens/store_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'expired_screen.dart';
import 'login_screen.dart';
import 'main_store_dashboard.dart';
import 'factory_dashboard.dart';

class SplashScreen extends StatefulWidget {
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Future<void> checkLogin() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');
    String? role = prefs.getString('role');

    int? installTime = prefs.getInt('install_time');

    // Save install time on first launch
    if (installTime == null) {
      installTime = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('install_time', installTime);
    }

    // Check expiration
    DateTime installedOn = DateTime.fromMillisecondsSinceEpoch(installTime);
    DateTime expiryDate = installedOn.add(Duration(days: 3));
    DateTime now = DateTime.now();


    await Future.delayed(Duration(seconds: 2));

    if (token != null && role != null) {
      if (role == "MAIN_STORE") {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainStoreDashboard()));
      } else if (role == "STORE") {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => StoreDashboard()));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FactoryDashboard()));
      }
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => LoginScreen()));
    }
  }

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // optional: set a background
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 👇 Replace with your asset path
            Image.asset(
              'assets/images/logo.png',
              height: 120,
              width: 120,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
