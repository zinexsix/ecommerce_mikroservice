import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'order.dart';

final orderApi = OrderApi();

class OrderApi {
  static const userId = 'user-1'; // sementara, karena belum ada login

  static String get baseUrl {
    const override = String.fromEnvironment('ORDER_API_URL');
    if (override.isNotEmpty) return override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3001';
    }
    return 'http://localhost:3001';
  }

  static const _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  dynamic _handle(http.Response r) {
    final body = jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body['data'];
    throw Exception(body['message'] ?? 'Error ${r.statusCode}');
  }

  // POST /orders
  Future<Order> create(int productId, int quantity) async {
    final r = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: _headers,
      body: jsonEncode({
        'user_id': userId,
        'items': [
          {'product_id': productId, 'quantity': quantity}
        ],
      }),
    );
    return Order.fromJson(_handle(r));
  }

  // GET /orders?user_id=user-1
  Future<List<Order>> getAll() async {
    final r = await http.get(Uri.parse('$baseUrl/orders?user_id=$userId'),
        headers: _headers);
    return (_handle(r) as List).map((e) => Order.fromJson(e)).toList();
  }

  // GET /orders/:id
  Future<Order> getOne(int id) async {
    final r =
        await http.get(Uri.parse('$baseUrl/orders/$id'), headers: _headers);
    return Order.fromJson(_handle(r));
  }
}