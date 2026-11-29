
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'transaction_detail_page.dart';

class TransactionPage extends StatefulWidget {
  final String token;
  final bool isAdmin;

  const TransactionPage({
    super.key,
    required this.token,
    required this.isAdmin,
  });

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  late Future<List<dynamic>> transactionsFuture;

  @override
  void initState() {
    super.initState();
    refreshTransactions();
  }

  void refreshTransactions() {
    transactionsFuture = getTransactions();
  }

  Future<List<dynamic>> getTransactions() async {
    final response = await http.get(
      Uri.parse(ApiConfig.transactions),
      headers: {
        'Authorization': 'Bearer ${widget.token}',
        'Content-Type': 'application/json',
      },
    );

    final result = jsonDecode(response.body);

    if (response.statusCode == 200 && result['success'] == true) {
      return List<dynamic>.from(result['data']);
    }

    throw Exception(result['message'] ?? 'Gagal mengambil transaksi');
  }

  String formatRupiah(dynamic value) {
    final amount = double.tryParse(value.toString()) ?? 0;
    return 'Rp ${amount.toStringAsFixed(0)}';
  }

  Future<void> createTransaction() async {
    try {
      final products = await ApiService.getProducts(widget.token);

      if (!mounted) return;

      if (products.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada produk tersedia')),
        );
        return;
      }

      final Map<int, int> selectedQuantities = {};
      final cashController = TextEditingController();
      String paymentMethod = 'tunai';

      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              double total = 0;

              for (final product in products) {
                final qty = selectedQuantities[product.id] ?? 0;
                total += product.harga * qty;
              }

              final cashReceived =
                  double.tryParse(cashController.text) ?? 0;
              final change = cashReceived - total;

              return AlertDialog(
                title: const Text('Transaksi Baru'),
                content: SizedBox(
                  width: double.maxFinite,
                  height: 520,
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final Product product = products[index];
                            final qty =
                                selectedQuantities[product.id] ?? 0;

                            return Card(
                              child: ListTile(
                                title: Text(product.nama),
                                subtitle: Text(
                                  '${formatRupiah(product.harga)}\n'
                                  'Stok: ${product.stok}',
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      onPressed: qty > 0
                                          ? () {
                                              setDialogState(() {
                                                selectedQuantities[
                                                    product.id] = qty - 1;
                                              });
                                            }
                                          : null,
                                      icon: const Icon(Icons.remove),
                                    ),
                                    Text('$qty'),
                                    IconButton(
                                      onPressed: qty < product.stok
                                          ? () {
                                              setDialogState(() {
                                                selectedQuantities[
                                                    product.id] = qty + 1;
                                              });
                                            }
                                          : null,
                                      icon: const Icon(Icons.add),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const Divider(),
                      Text(
                        'Total: ${formatRupiah(total)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: paymentMethod,
                        decoration: const InputDecoration(
                          labelText: 'Metode Pembayaran',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'tunai',
                            child: Text('Tunai'),
                          ),
                          DropdownMenuItem(
                            value: 'qris',
                            child: Text('QRIS (Simulasi)'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            paymentMethod = value;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (paymentMethod == 'tunai') ...[
                        TextField(
                          controller: cashController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Uang Diterima',
                            prefixText: 'Rp ',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) {
                            setDialogState(() {});
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kembalian: ${formatRupiah(change > 0 ? change : 0)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                      if (paymentMethod == 'qris') ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.qr_code_2,
                                size: 75,
                              ),
                              SizedBox(height: 6),
                              Text(
                                'QRIS SIMULASI',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Bukan QR pembayaran asli',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pembayaran hanya untuk demonstrasi aplikasi',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Batal'),
                  ),
                  ElevatedButton(
                    onPressed: total > 0 &&
                            (paymentMethod == 'qris' ||
                                cashReceived >= total)
                        ? () {
                            final items = selectedQuantities.entries
                                .where((entry) => entry.value > 0)
                                .map((entry) => {
                                      'product_id': entry.key,
                                      'qty': entry.value,
                                    })
                                .toList();

                            Navigator.pop(dialogContext, {
                              'items': items,
                              'payment_method': paymentMethod,
                              'cash_received': cashReceived,
                            });
                          }
                        : null,
                    child: const Text('Bayar'),
                  ),
                ],
              );
            },
          );
        },
      );

      cashController.dispose();

      if (result == null) return;

      final Map<String, dynamic> requestBody = {
        'items': result['items'],
        'payment_method': result['payment_method'],
      };

      if (result['payment_method'] == 'tunai') {
        requestBody['cash_received'] = result['cash_received'];
      }

      final response = await http.post(
        Uri.parse(ApiConfig.transactions),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201 &&
          responseData['success'] == true) {
        if (!mounted) return;

        setState(() {
          refreshTransactions();
        });

        final change = responseData['change'];

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['payment_method'] == 'tunai'
                  ? 'Transaksi berhasil! Kembalian: ${formatRupiah(change ?? 0)}'
                  : 'Transaksi QRIS simulasi berhasil disimpan!',
            ),
          ),
        );
      } else {
        throw Exception(
          responseData['message'] ?? 'Transaksi gagal disimpan',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
      ),
      floatingActionButton: widget.isAdmin
          ? null
          : FloatingActionButton.extended(
              onPressed: createTransaction,
              icon: const Icon(Icons.add),
              label: const Text('Transaksi Baru'),
            ),
      body: FutureBuilder<List<dynamic>>(
        future: transactionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Gagal memuat transaksi: ${snapshot.error}'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        refreshTransactions();
                      });
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final transactions = snapshot.data ?? [];

          if (transactions.isEmpty) {
            return const Center(
              child: Text('Belum ada transaksi'),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                refreshTransactions();
              });
              await transactionsFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final transaction = transactions[index];

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.receipt_long),
                    ),
                    title: Text(
                      'Transaksi #${transaction['id']}',
                    ),
                    subtitle: Text(
                      'Kasir: ${transaction['nama_kasir'] ?? '-'}\n'
                      'Total: ${formatRupiah(transaction['total'])}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TransactionDetailPage(
                            token: widget.token,
                            transactionId: int.parse(
                              transaction['id'].toString(),
                            ),
                          ),
                        ),
                      );
                    },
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
