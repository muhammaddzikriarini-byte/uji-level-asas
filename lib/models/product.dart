class Product {
  final int id;
  final int categoryId;
  final String nama;
  final double harga;
  final int stok;
  final String? gambar;
  final String? kategori;

  Product({
    required this.id,
    required this.categoryId,
    required this.nama,
    required this.harga,
    required this.stok,
    this.gambar,
    this.kategori,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: int.parse(json['id'].toString()),
      categoryId: int.parse(json['category_id'].toString()),
      nama: json['nama'].toString(),
      harga: double.parse(json['harga'].toString()),
      stok: int.parse(json['stok'].toString()),
      gambar: json['gambar']?.toString(),
      kategori: json['kategori']?.toString(),
    );
  }
}
