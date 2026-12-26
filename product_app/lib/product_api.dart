import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'product.dart';

/// Base URL ke product-service yang jalan di Docker (port 8500).
/// - Web / Windows / iOS sim : localhost
/// - Android emulator        : 10.0.2.2 (alias host mesin)
/// - HP fisik                : ganti ke IP LAN laptop, atau
///   jalankan dengan --dart-define=API_URL=http://192.168.x.x:8500/api
class ProductApi {
  static String get baseUrl {
    const override = String.fromEnvironment('API_URL');
    if (override.isNotEmpty) return override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8500/api';
    }
    return 'http://localhost:8500/api';
  }

  static const _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Uri _u(String path, [Map<String, String>? q]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: q);

  dynamic _handle(http.Response r) {
    final body = r.body.isEmpty ? {} : jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body['data'];
    throw Exception(body['message'] ?? 'Error ${r.statusCode}');
  }

  Future<List<Product>> getAll() async {
    final data = _handle(await http.get(_u('/products', {'limit': '100'}),
        headers: _headers));
    return (data['items'] as List).map((e) => Product.fromJson(e)).toList();
  }

  Future<Product> getOne(int id) async =>
      Product.fromJson(_handle(await http.get(_u('/products/$id'), headers: _headers)));

  Future<Product> create(Product p) async => Product.fromJson(_handle(
      await http.post(_u('/products'), headers: _headers, body: jsonEncode(p.toJson()))));

  Future<Product> update(int id, Product p) async => Product.fromJson(_handle(
      await http.patch(_u('/products/$id'), headers: _headers, body: jsonEncode(p.toJson()))));

  Future<void> delete(int id) async {
    _handle(await http.delete(_u('/products/$id'), headers: _headers));
  }
}
