import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../services/api_service.dart';

class ProductFormPage extends StatefulWidget {
  final String token;
  final Product? product;

  const ProductFormPage({
    super.key,
    required this.token,
    this.product,
  });

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _stokController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  List<Category> categories = [];
  int? selectedCategory;
  XFile? selectedImage;

  bool isLoading = false;
  bool isSaving = false;

  bool get isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      _namaController.text = widget.product!.nama;
      _hargaController.text = widget.product!.harga.toString();
      _stokController.text = widget.product!.stok.toString();
      selectedCategory = widget.product!.categoryId;
    }

    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() {
      isLoading = true;
    });

    try {
      final result = await ApiService.getCategories(widget.token);

      if (!mounted) return;

      setState(() {
        categories = result;

        if (selectedCategory != null &&
            !categories.any((category) => category.id == selectedCategory)) {
          selectedCategory = null;
        }

        if (selectedCategory == null && categories.isNotEmpty) {
          selectedCategory = categories.first.id;
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil kategori: $e')),
      );
    }
  }

  Future<void> pickImage() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null && mounted) {
      setState(() {
        selectedImage = image;
      });
    }
  }

  Future<void> saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori produk terlebih dahulu')),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final uri = isEditing
          ? Uri.parse('${ApiConfig.products}/${widget.product!.id}')
          : Uri.parse(ApiConfig.products);

      final request = http.MultipartRequest(
        isEditing ? 'PUT' : 'POST',
        uri,
      );

      request.headers['Authorization'] = 'Bearer ${widget.token}';

      request.fields['nama'] = _namaController.text.trim();
      request.fields['harga'] = _hargaController.text.trim();
      request.fields['stok'] = _stokController.text.trim();
      request.fields['category_id'] = selectedCategory.toString();

      if (selectedImage != null) {
        final imageBytes = await selectedImage!.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'gambar',
            imageBytes,
            filename: selectedImage!.name,
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final result = jsonDecode(response.body);

      if (!mounted) return;

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'Produk berhasil diperbarui'
                  : 'Produk berhasil ditambahkan',
            ),
          ),
        );

        Navigator.pop(context, true);
      } else {
        throw Exception(result['message'] ?? 'Gagal menyimpan produk');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Produk' : 'Tambah Produk'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : categories.isEmpty
              ? const Center(
                  child: Text('Belum ada kategori. Tambahkan kategori dahulu.'),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GestureDetector(
                          onTap: pickImage,
                          child: Container(
                            height: 190,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: selectedImage != null
                                ? FutureBuilder(
                                    future: selectedImage!.readAsBytes(),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasData) {
                                        return ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Image.memory(
                                            snapshot.data!,
                                            fit: BoxFit.cover,
                                          ),
                                        );
                                      }

                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    },
                                  )
                                : product?.gambar != null &&
                                        product!.gambar!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          ApiConfig.productImage(product.gambar),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) {
                                            return const Icon(
                                              Icons.broken_image,
                                              size: 60,
                                            );
                                          },
                                        ),
                                      )
                                    : const Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate,
                                            size: 55,
                                          ),
                                          SizedBox(height: 8),
                                          Text('Pilih Gambar Produk'),
                                        ],
                                      ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _namaController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Produk',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.inventory_2),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama produk wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _hargaController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.payments),
                          ),
                          validator: (value) {
                            final harga = double.tryParse(value ?? '');

                            if (harga == null || harga <= 0) {
                              return 'Masukkan harga yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _stokController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stok',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.numbers),
                          ),
                          validator: (value) {
                            final stok = int.tryParse(value ?? '');

                            if (stok == null || stok < 0) {
                              return 'Masukkan stok yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          value: selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Kategori',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.category),
                          ),
                          items: categories.map((category) {
                            return DropdownMenuItem<int>(
                              value: category.id,
                              child: Text(category.nama),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              selectedCategory = value;
                            });
                          },
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: isSaving ? null : saveProduct,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: isSaving
                              ? const CircularProgressIndicator()
                              : Text(
                                  isEditing
                                      ? 'Simpan Perubahan'
                                      : 'Tambah Produk',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}