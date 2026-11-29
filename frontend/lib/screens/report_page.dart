
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'transaction_detail_page.dart';

class ReportPage extends StatefulWidget {
  final String token;

  const ReportPage({
    super.key,
    required this.token,
  });

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();

  bool isLoading = false;
  String? errorMessage;
  Map<String, dynamic>? reportData;

  @override
  void initState() {
    super.initState();
    fetchReport();
  }

  String formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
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

  Future<void> selectDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: isStart ? startDate : endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isStart) {
        startDate = selected;
        if (startDate.isAfter(endDate)) {
          endDate = startDate;
        }
      } else {
        endDate = selected;
        if (endDate.isBefore(startDate)) {
          startDate = endDate;
        }
      }
    });

    fetchReport();
  }

  Future<void> fetchReport() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final url = Uri.parse(
        '${ApiConfig.baseUrl}/api/reports'
        '?start_date=${formatDate(startDate)}'
        '&end_date=${formatDate(endDate)}',
      );

      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Content-Type': 'application/json',
        },
      );

      final result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        if (!mounted) return;

        setState(() {
          reportData = Map<String, dynamic>.from(result['data']);
        });
      } else {
        if (!mounted) return;

        setState(() {
          errorMessage = result['message'] ?? 'Gagal mengambil laporan';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Tidak dapat terhubung ke server';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget summaryCard(String title, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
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

  Widget buildTransactionCard(dynamic transaction) {
    final id = int.tryParse(transaction['id'].toString()) ?? 0;
    final method = paymentMethodLabel(transaction['payment_method']);

    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.receipt_long),
        ),
        title: Text(
          'Transaksi #$id',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Kasir: ${transaction['nama_kasir'] ?? '-'}\n'
          'Tanggal: ${transaction['created_at'] ?? '-'}\n'
          'Pembayaran: $method',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatRupiah(transaction['total']),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Icon(Icons.arrow_forward_ios, size: 14),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TransactionDetailPage(
                token: widget.token,
                transactionId: id,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions =
        reportData?['transactions'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        actions: [
          IconButton(
            onPressed: isLoading ? null : fetchReport,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetchReport,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Filter Periode',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => selectDate(true),
                    child: Text(
                      'Mulai\n${formatDate(startDate)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => selectDate(false),
                    child: Text(
                      'Akhir\n${formatDate(endDate)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

            if (errorMessage != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(errorMessage!),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: fetchReport,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),

            if (!isLoading && reportData != null) ...[
              const Text(
                'Ringkasan Penjualan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              summaryCard(
                'Total Transaksi',
                '${reportData!['total_transactions'] ?? 0}',
                Icons.receipt_long,
              ),
              summaryCard(
                'Total Penjualan',
                formatRupiah(reportData!['total_sales'] ?? 0),
                Icons.payments,
              ),
              const SizedBox(height: 16),
              const Text(
                'Riwayat Penjualan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              if (transactions.isEmpty)
                const Card(
                  child: ListTile(
                    title: Text(
                      'Belum ada transaksi pada periode ini.',
                    ),
                  ),
                ),

              ...transactions.map(buildTransactionCard),
            ],
          ],
        ),
      ),
    );
  }
}
