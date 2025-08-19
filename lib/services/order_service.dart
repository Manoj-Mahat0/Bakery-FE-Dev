import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OrderService {
  static const String _baseUrl = 'http://backend.royalbakers.co.in:8004';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, List<Map<String, dynamic>>>> fetchAllOrders() async {
    final token = await _getToken();
    if (token == null) {
      throw Exception("Authentication token not found. Please log in again.");
    }

    final headers = {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };

    print("➡️ GET $_baseUrl/designer/designer-cake/orders");
    print("Headers: $headers");

    http.Response designerRes;
    http.Response regularRes;

    try {
      designerRes = await http.get(
        Uri.parse('$_baseUrl/designer/designer-cake/orders'),
        headers: headers,
      );
      print("⬅️ Designer Response: ${designerRes.statusCode} - ${designerRes.body}");

      regularRes = await http.get(
        Uri.parse('$_baseUrl/orders/orders'),
        headers: headers,
      );
      print("⬅️ Regular Response: ${regularRes.statusCode} - ${regularRes.body}");
    } catch (e) {
      throw Exception("Network error: Could not connect to the server. ($e)");
    }

    List<Map<String, dynamic>> designerOrders = [];
    if (designerRes.statusCode == 200) {
      try {
        final List<dynamic> rawDesignerList = jsonDecode(designerRes.body);
        designerOrders = rawDesignerList.cast<Map<String, dynamic>>();
      } catch (e) {
        throw Exception("Failed to parse designer orders data: $e");
      }
    } else {
      String msg = "Failed to fetch designer orders (Status: ${designerRes.statusCode}).";
      try {
        msg += " ${jsonDecode(designerRes.body)['message']}";
      } catch (_) {}
      throw Exception(msg);
    }

    List<Map<String, dynamic>> regularOrders = [];
    if (regularRes.statusCode == 200) {
      try {
        final List<dynamic> rawRegularList = jsonDecode(regularRes.body);
        regularOrders = rawRegularList.cast<Map<String, dynamic>>();
      } catch (e) {
        throw Exception("Failed to parse regular orders data: $e");
      }
    } else {
      String msg = "Failed to fetch regular orders (Status: ${regularRes.statusCode}).";
      try {
        msg += " ${jsonDecode(regularRes.body)['message']}";
      } catch (_) {}
      throw Exception(msg);
    }

    return {
      'designerOrders': designerOrders,
      'regularOrders': regularOrders,
    };
  }

  Future<String> updateOrderStatus({
    required String type,
    required int id,
    required String action,
    required int? mainOrderId,
  }) async {
    final token = await _getToken();
    if (token == null) {
      throw Exception("Authentication token not found. Please log in again.");
    }

    late String url;
    if (type == 'designer') {
      url = '$_baseUrl/designer/designer-cake/orders/$id/$action';
    } else if (type == 'regular') {
      if (action == 'accept' || action == 'reject') {
        url = '$_baseUrl/orders/orders/$id/$action';
      } else {
        url = '$_baseUrl/orders/orders/$mainOrderId/$action';
      }
    } else {
      throw Exception("Invalid order type: $type");
    }

    print("➡️ PUT $url");
    print("Headers: {Authorization: Bearer $token}");

    http.Response res;
    try {
      res = await http.put(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );
      print("⬅️ Response Status: ${res.statusCode}");
      print("⬅️ Response Body: ${res.body}");
    } catch (e) {
      throw Exception("Network error: Could not connect to the server. ($e)");
    }

    if (res.statusCode == 200) {
      try {
        final data = jsonDecode(res.body);
        return data['message'] ?? "Order updated successfully.";
      } catch (_) {
        return "Order updated (no message)";
      }
    } else {
      String errorMessage = "Failed to update order status (Status: ${res.statusCode}).";
      try {
        final data = jsonDecode(res.body);
        errorMessage = data['message'] ?? data['detail'] ?? errorMessage;
      } catch (e) {
        print("⚠️ Error parsing error message: $e");
      }
      print("❌ Full Error Response: ${res.body}");
      throw Exception(errorMessage);
    }
  }


  Future<String> updateOrderQuantity(int cakeOrderId, int newQty) async {
    final token = await _getToken();
    if (token == null) {
      throw Exception("Authentication token not found. Please log in again.");
    }

    final url = '$_baseUrl/orders/orders/$cakeOrderId/update-quantity';
    final body = jsonEncode({"new_quantity": newQty});

    print("➡️ PUT $url");
    print("Headers: {Authorization: Bearer $token, Content-Type: application/json}");
    print("Body: $body");

    http.Response res;
    try {
      res = await http.put(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: body,
      );
      print("⬅️ Response Status: ${res.statusCode}");
      print("⬅️ Response Body: ${res.body}");
    } catch (e) {
      throw Exception("Network error: Could not connect to the server. ($e)");
    }

    if (res.statusCode == 200) {
      try {
        final data = jsonDecode(res.body);
        return data['message'] ?? "Quantity updated successfully.";
      } catch (e) {
        return "Quantity updated (no message)";
      }
    } else {
      String errorMessage = "Failed to update quantity (Status: ${res.statusCode}).";
      try {
        final data = jsonDecode(res.body);
        errorMessage = data['message'] ?? data['detail'] ?? errorMessage;
      } catch (e) {
        print("⚠️ Error parsing error message: $e");
      }
      // print("❌ Full Error Response: ${res.body}");
      throw Exception(errorMessage);
    }
  }
}
