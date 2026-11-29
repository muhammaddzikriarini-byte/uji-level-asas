import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/product.dart';
import '../models/category.dart';

class ApiService {
  static Future<List<Product>> getProducts(String token) async {
    final response = await http.get(
      Uri.parse(ApiConfig.products),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final List data = result['data'];

      return data.map((item) => Product.fromJson(item)).toList();
    }

    throw Exception('Gagal mengambil data produk');
  }

  static Future<List<Category>> getCategories(String token) async {
    final response = await http.get(
      Uri.parse(ApiConfig.categories),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      final List data = result['data'];

      return data.map((item) => Category.fromJson(item)).toList();
    }

    throw Exception('Gagal mengambil data kategori');
  }

  static Future<void> deleteProduct(String token, int id) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.products}/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 200 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Gagal menghapus produk');
    }
  }
}