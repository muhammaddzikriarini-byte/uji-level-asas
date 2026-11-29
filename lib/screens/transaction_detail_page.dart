
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class TransactionDetailPage extends StatefulWidget {
  final String token;
  final int transactionId;

  const TransactionDetailPage({
    super.key,
    required this.token,
    required this.transactionId,
  });

  @override
  State<TransactionDetailPage> createState() =>
      _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  late Future<Map<String, dynamic>> transactionFuture;

  @override
  void initState() {
    super.initState();
    transactionFuture = getTransactionDetail();
  }

  Future<Map<String, dynamic>> getTransactionDetail() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.transactions}/${widget.transactionId}'),
      headers: {
        'Authorization': 'Bearer ${widget.token}',
        'Content-Type': 'application/json',
      },
    );

    final result = jsonDecode(response.body);

    if (response.statusCode == 200 && result['success'] == true) {
      return Map<String, dynamic>.from(result['data']);
    }

    throw Exception(
      result['message'] ?? 'Gagal mengambil detail transaksi',
    );
  }

  String formatRupiah(dynamic value) {
    final amount = double.tryParse(value.toString()) ?? 0;
    final formatted = amount.toStringAsFixed(0);
    final result = formatted.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $result';
  }

  String paymentMethodLabel(dynamic method) {
    switch (method?.toString().toLowerCase()) {
      case 'tunai':
        return 'Tunai';
      case 'qris':
        return 'QRIS (Simulasi)';
      default:
        return '-';
    }
  }

  String paymentStatusLabel(dynamic status) {
    switch (status?.toString().toLowerCase()) {
      case 'paid':
        return 'Berhasil';
      case 'pending':
        return 'Menunggu';
      case 'failed':
        return 'Gagal';
      case 'expired':
        return 'Kedaluwarsa';
      default:
        return '-';
    }
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Transaksi #${widget.transactionId}'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: transactionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat data: ${snapshot.error}'),
            );
          }

          final transaction = snapshot.data!;
          final List items = transaction['items'] ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informasi Transaksi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(),
                      infoRow(
                        'Nomor Transaksi',
                        '#${transaction['id']}',
                      ),
                      infoRow(
                        'Nama Kasir',
                        transaction['nama_kasir']?.toString() ?? '-',
                      ),
                      infoRow(
                        'Tanggal',
                        transaction['created_at']?.toString() ?? '-',
                      ),
                      infoRow(
                        'Metode Pembayaran',
                        paymentMethodLabel(transaction['payment_method']),
                      ),
                      infoRow(
                        'Status Pembayaran',
                        paymentStatusLabel(transaction['payment_status']),
                      ),
                      if (transaction['payment_method'] == 'qris')
                        infoRow(
                          'Jenis QRIS',
                          'Simulasi (bukan pembayaran asli)',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Daftar Produk',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                const Card(
                  child: ListTile(
                    title: Text('Tidak ada produk'),
                  ),
                ),
              ...items.map((item) {
                final qty = int.tryParse(item['qty'].toString()) ?? 0;
                final subtotal =
                    double.tryParse(item['subtotal'].toString()) ?? 0;
                final hargaSatuan = qty > 0 ? subtotal / qty : 0;

                return Card(
                  child: ListTile(
                    title: Text(
                      item['nama_produk']?.toString() ?? 'Produk',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      '$qty x ${formatRupiah(hargaSatuan)}',
                    ),
                    trailing: Text(
                      formatRupiah(subtotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      infoRow(
                        'TOTAL PEMBAYARAN',
                        formatRupiah(transaction['total']),
                      ),
                      if (transaction['cash_received'] != null)
                        infoRow(
                          'Uang Diterima',
                          formatRupiah(transaction['cash_received']),
                        ),
                      if (transaction['change'] != null)
                        infoRow(
                          'Kembalian',
                          formatRupiah(transaction['change']),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Terima kasih telah berbelanja di ATK Store',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
