import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/category.dart';
import '../services/api_service.dart';

class CategoryPage extends StatefulWidget {
  final String token;
  final bool isAdmin;

  const CategoryPage({
    super.key,
    required this.token,
    this.isAdmin = false,
  });

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  late Future<List<Category>> categoriesFuture;

  @override
  void initState() {
    super.initState();
    categoriesFuture = ApiService.getCategories(widget.token);
  }

  Future<void> refreshCategories() async {
    final future = ApiService.getCategories(widget.token);

    setState(() {
      categoriesFuture = future;
    });

    await future;
  }

  Future<void> saveCategory({Category? category}) async {
    final controller = TextEditingController(
      text: category?.nama ?? '',
    );

    final nama = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          category == null ? 'Tambah Kategori' : 'Edit Kategori',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama Kategori',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (nama == null || nama.isEmpty) return;

    try {
      final uri = category == null
          ? Uri.parse(ApiConfig.categories)
          : Uri.parse('${ApiConfig.categories}/${category.id}');

      final response = await (category == null
          ? http.post(
              uri,
              headers: {
                'Authorization': 'Bearer ${widget.token}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'nama': nama}),
            )
          : http.put(
              uri,
              headers: {
                'Authorization': 'Bearer ${widget.token}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'nama': nama}),
            ));

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (result['success'] == true) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                category == null
                    ? 'Kategori berhasil ditambahkan'
                    : 'Kategori berhasil diperbarui',
              ),
            ),
          );

          await refreshCategories();
          return;
        }
      }

      throw Exception(result['message'] ?? 'Gagal menyimpan kategori');
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }
  }

  Future<void> deleteCategory(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Yakin ingin menghapus kategori ${category.nama}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.categories}/${category.id}'),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kategori berhasil dihapus')),
        );

        await refreshCategories();
      } else {
        throw Exception(result['message'] ?? 'Gagal menghapus kategori');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus kategori: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Kategori'),
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton(
              onPressed: () => saveCategory(),
              child: const Icon(Icons.add),
            )
          : null,
      body: FutureBuilder<List<Category>>(
        future: categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Gagal mengambil data kategori'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: refreshCategories,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final categories = snapshot.data ?? [];

          if (categories.isEmpty) {
            return const Center(
              child: Text('Belum ada kategori'),
            );
          }

          return RefreshIndicator(
            onRefresh: refreshCategories,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.category),
                    title: Text(
                      category.nama,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    trailing: widget.isAdmin
                        ? PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                saveCategory(category: category);
                              } else if (value == 'delete') {
                                deleteCategory(category);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus'),
                              ),
                            ],
                          )
                        : null,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}