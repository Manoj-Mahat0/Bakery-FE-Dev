import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/CustomAppBar.dart';
import 'AddCakePage.dart';
import 'AnalyticsPage.dart';
import 'factory_page.dart';
import 'invoice_report_page.dart';
import 'order_page.dart';
import 'rejected_orders_page.dart';
import 'store_page.dart';

class MainStoreDashboard extends StatefulWidget {
  const MainStoreDashboard({super.key});

  @override
  State<MainStoreDashboard> createState() => _MainStoreDashboardState();
}

class _MainStoreDashboardState extends State<MainStoreDashboard> {
  final PageController _pageController = PageController(viewportFraction: 0.88);
  int _currentPage = 0;
  late Timer _timer;

  final List<Map<String, dynamic>> carouselCards = [
    {
      'icon': Icons.cake_rounded,
      'title': 'Welcome Owner',
      'subtitle': 'Bake. Manage. Grow.',
      'color': Colors.pink
    },
    {
      'icon': Icons.store_mall_directory_rounded,
      'title': 'Multi Outlet',
      'subtitle': 'Manage all stores',
      'color': Colors.deepPurple
    },
    {
      'icon': Icons.analytics_rounded,
      'title': 'Track Sales',
      'subtitle': 'Insightful reports',
      'color': Colors.indigo
    },
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_pageController.hasClients) {
        _currentPage = (_currentPage + 1) % carouselCards.length;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
        setState(() {}); // For indicator update
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _timer.cancel();
    super.dispose();
  }

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.pushReplacementNamed(context, '/');
  }

  Widget buildCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.15),
                radius: 30,
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildInfoCard(Map<String, dynamic> item) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: item['color'].withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: item['color'].withOpacity(0.1),
          child: Icon(item['icon'], color: item['color']),
        ),
        title: Text(
          item['title'],
          style: TextStyle(fontWeight: FontWeight.bold, color: item['color']),
        ),
        subtitle: Text(item['subtitle']),
      ),
    );
  }

  Widget buildCarouselIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(carouselCards.length, (index) {
        return Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _currentPage == index ? Colors.blueAccent : Colors.grey[400],
          ),
        );
      }),
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      appBar: const CustomAppBar(),  // ✅ This is fixed
      body: Column(
        children: [
          const SizedBox(height: 10),
          SizedBox(
            height: 130,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final item = carouselCards[index % carouselCards.length];
                return buildInfoCard(item);
              },
            ),
          ),
          const SizedBox(height: 8),
          buildCarouselIndicators(),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 18,
                mainAxisSpacing: 18,
                children: [
                  buildCard(
                    icon: Icons.add_business,
                    title: "Add Store",
                    color: Colors.deepPurple,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => StorePage())),
                  ),
                  buildCard(
                    icon: Icons.cake,
                    title: "Add Cake",
                    color: Colors.pink,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => AddCakePage())),
                  ),
                  buildCard(
                    icon: Icons.shopping_cart,
                    title: "Orders",
                    color: Colors.orange,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => OrderPage())),
                  ),
                  buildCard(
                    icon: Icons.analytics,
                    title: "Analytics",
                    color: Colors.blue,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const AnalyticsPage())),
                  ),
                  buildCard(
                    icon: Icons.cancel_outlined,
                    title: "Rejected",
                    color: Colors.red,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RejectedOrdersPage()),
                    ),
                  ),

                  buildCard(
                    icon: Icons.receipt_long,
                    title: "Invoice",
                    color: Colors.deepPurple,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const InvoiceReportPage()),
                    ),
                  ),

                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
