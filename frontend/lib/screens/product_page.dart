
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../services/api_service.dart';
import '../config/api_config.dart';
import 'product_form_page.dart';

class ProductPage extends StatefulWidget {
  final String token;
  final bool isAdmin;

  const ProductPage({
    super.key,
    required this.token,
    this.isAdmin = false,
  });

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  late Future<List<Product>> productsFuture;
  late Future<List<Category>> categoriesFuture;

  final TextEditingController searchController = TextEditingController();

  String? selectedCategory;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadData();
  }

  void loadData() {
    productsFuture = ApiService.getProducts(widget.token);
    categoriesFuture = ApiService.getCategories(widget.token);
  }

  Future<void> refreshProducts() async {
    setState(() {
      loadData();
    });

    await Future.wait([
      productsFuture,
      categoriesFuture,
    ]);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> openProductForm({Product? product}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormPage(
          token: widget.token,
          product: product,
        ),
      ),
    );

    if (result == true && mounted) {
      await refreshProducts();
    }
  }

  Future<void> deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Yakin ingin menghapus ${product.nama}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ApiService.deleteProduct(
        widget.token,
        product.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus'),
        ),
      );

      await refreshProducts();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus produk: $e'),
        ),
      );
    }
  }

  String formatRupiah(double harga) {
    return 'Rp ${harga.toStringAsFixed(0)}';
  }

  List<Product> filterProducts(List<Product> products) {
    return products.where((product) {
      final matchesName = product.nama
          .toLowerCase()
          .contains(searchQuery.toLowerCase());

      final matchesCategory = selectedCategory == null ||
          selectedCategory == 'Semua Kategori' ||
          product.kategori == selectedCategory;

      return matchesName && matchesCategory;
    }).toList();
  }

  Widget buildProductList(List<Product> products) {
    final filteredProducts = filterProducts(products);

    if (filteredProducts.isEmpty) {
      return const Center(
        child: Text('Produk tidak ditemukan'),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: filteredProducts.length,
      itemBuilder: (context, index) {
        final product = filteredProducts[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(10),
            leading: SizedBox(
              width: 65,
              height: 65,
              child: product.gambar != null &&
                      product.gambar!.isNotEmpty
                  ? Image.network(
                      ApiConfig.productImage(product.gambar),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return const Icon(
                          Icons.broken_image,
                          size: 35,
                        );
                      },
                    )
                  : const Icon(
                      Icons.inventory_2,
                      size: 35,
                    ),
            ),
            title: Text(
              product.nama,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${formatRupiah(product.harga)}\n'
              'Stok: ${product.stok}\n'
              'Kategori: ${product.kategori ?? "-"}',
            ),
            isThreeLine: true,
            trailing: widget.isAdmin
                ? PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        openProductForm(product: product);
                      } else if (value == 'delete') {
                        deleteProduct(product);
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Produk'),
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton(
              onPressed: () => openProductForm(),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Cari nama produk...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          setState(() {
                            searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            child: FutureBuilder<List<Category>>(
              future: categoriesFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Gagal memuat kategori');
                }

                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }

                final categories = snapshot.data!;

                return DropdownButtonFormField<String>(
                  value: selectedCategory ?? 'Semua Kategori',
                  decoration: InputDecoration(
                    labelText: 'Filter Kategori',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Semua Kategori',
                      child: Text('Semua Kategori'),
                    ),
                    ...categories.map(
                      (category) => DropdownMenuItem(
                        value: category.nama,
                        child: Text(category.nama),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                    });
                  },
                );
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Gagal mengambil data produk',
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: refreshProducts,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                }

                final products = snapshot.data ?? [];

                if (products.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: refreshProducts,
                    child: ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 200),
                        Center(
                          child: Text('Belum ada produk'),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: refreshProducts,
                  child: buildProductList(products),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
