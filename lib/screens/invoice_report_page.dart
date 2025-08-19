import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class InvoiceReportPage extends StatefulWidget {
  const InvoiceReportPage({super.key});

  @override
  State<InvoiceReportPage> createState() => _InvoiceReportPageState();
}

class _InvoiceReportPageState extends State<InvoiceReportPage> {
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  bool isLoading = false;
  Map<String, dynamic>? summary;

  final List<String> monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  List<int> yearList = [];

  @override
  void initState() {
    super.initState();
    generateYearList();
    fetchInvoiceReport();
  }

  void generateYearList() {
    final currentYear = DateTime.now().year;
    yearList = List.generate(20, (index) => currentYear - 5 + index); // [2020 - 2027]
  }


  Future<void> fetchInvoiceReport() async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse(
          'http://backend.royalbakers.co.in:8004/orders/invoice-report?month=$selectedMonth&year=$selectedYear');
      final response = await http.get(url, headers: {
        'accept': 'application/json',
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          summary = data['summary'];
          isLoading = false;
        });
      } else {
        throw Exception("Failed to load invoice report.");
      }
    } catch (e) {
      print("Error: $e");
      setState(() => isLoading = false);
    }
  }

  Widget buildOrderSection(String title, List<dynamic>? orders, Color color) {
    if (orders == null || orders.isEmpty) return const SizedBox();

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      child: ExpansionTile(
        leading: Icon(Icons.receipt, color: color),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        children: orders.map<Widget>((order) {
          final price = double.tryParse(order['total_price'].toString()) ?? 0;
          return ListTile(
            title: Text("📅 ${order['date']}"),
            subtitle: Text("🧾 Orders: ${order['count']}"),
            trailing: Text("₹${price.toStringAsFixed(2)}"),
          );
        }).toList(),
      ),
    );
  }

  Widget buildDropdowns() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "📅 Select Invoice Month and Year",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - 24, // Responsive width
                child: Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: DropdownButtonFormField<int>(
                      value: selectedMonth,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        labelText: "Month",
                        labelStyle: TextStyle(fontWeight: FontWeight.w600),
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      isExpanded: true,
                      items: List.generate(
                        12,
                            (index) => DropdownMenuItem(
                          value: index + 1,
                          child: Text(monthNames[index]),
                        ),
                      ),
                      onChanged: (val) {
                        setState(() => selectedMonth = val!);
                      },
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: MediaQuery.of(context).size.width / 2 - 24,
                child: Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: DropdownButtonFormField<int>(
                      value: selectedYear,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        labelText: "Year",
                        labelStyle: TextStyle(fontWeight: FontWeight.w600),
                        prefixIcon: Icon(Icons.date_range_outlined),
                      ),
                      isExpanded: true,
                      items: yearList
                          .map((year) => DropdownMenuItem(
                        value: year,
                        child: Text(year.toString()),
                      ))
                          .toList(),
                      onChanged: (val) {
                        setState(() => selectedYear = val!);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: fetchInvoiceReport,
              icon: const Icon(Icons.search,color: Colors.white,),
              label: const Text("Fetch Report"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget buildMiniStat(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text("₹${amount.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("📊 Invoice Report"),
        backgroundColor: Colors.deepPurple,
      ),
        body: Column(
          children: [
            buildDropdowns(),
            const Divider(),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : summary == null
                  ? const Center(child: Text("No data available"))
                  : ListView(
                children: [
                  buildOrderSection("🧾 Regular Orders", summary!['regular_orders'], Colors.blue),
                  buildOrderSection("🎨 Designer Orders", summary!['designer_orders'], Colors.pink),
                  buildOrderSection("🚫 Rejected Orders", summary!['rejected_orders'], Colors.red),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        )
    );
  }

}
