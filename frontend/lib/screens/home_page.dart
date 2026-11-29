
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../services/session_service.dart';
import 'login_page.dart';
import 'product_page.dart';
import 'category_page.dart';
import 'transaction_page.dart';
import 'report_page.dart';

class HomePage extends StatefulWidget {
  final String token;
  final Map<String, dynamic> user;

  const HomePage({
    super.key,
    required this.token,
    required this.user,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<Map<String, dynamic>> dashboardFuture;

  bool get isAdmin => widget.user['role'] == 'admin';

  @override
  void initState() {
    super.initState();
    if (isAdmin) {
      dashboardFuture = getDashboard();
    }
  }

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/dashboard'),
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
      result['message'] ?? 'Gagal mengambil dashboard',
    );
  }

  Future<void> refreshDashboard() async {
    if (!isAdmin) return;

    setState(() {
      dashboardFuture = getDashboard();
    });

    try {
      await dashboardFuture;
    } catch (_) {}
  }

  Future<void> handleLogout() async {
    await SessionService.clearSession();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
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

  Widget dashboardCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDashboard() {
    return FutureBuilder<Map<String, dynamic>>(
      future: dashboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              title: const Text('Gagal memuat dashboard'),
              subtitle: Text('${snapshot.error}'),
              trailing: IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  setState(() {
                    dashboardFuture = getDashboard();
                  });
                },
              ),
            ),
          );
        }

        final data = snapshot.data!;

        return Column(
          children: [
            dashboardCard(
              'Total Produk',
              '${data['total_products'] ?? 0}',
              Icons.inventory_2,
            ),
            dashboardCard(
              'Total Kategori',
              '${data['total_categories'] ?? 0}',
              Icons.category,
            ),
            dashboardCard(
              'Total Transaksi',
              '${data['total_transactions'] ?? 0}',
              Icons.receipt_long,
            ),
            dashboardCard(
              'Total Penjualan',
              formatRupiah(data['total_value'] ?? 0),
              Icons.payments,
            ),
          ],
        );
      },
    );
  }

  Widget menuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  Future<void> openPage(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );

    if (!mounted) return;

    if (isAdmin) {
      refreshDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final String nama = widget.user['nama']?.toString() ?? 'Pengguna';
    final String role = widget.user['role']?.toString() ?? 'kasir';

    return Scaffold(
      appBar: AppBar(
        title: const Text('ATK Store'),
        actions: [
          if (isAdmin)
            IconButton(
              onPressed: refreshDashboard,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Dashboard',
            ),
          IconButton(
            onPressed: handleLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Halo, $nama!',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text('Role: ${role.toUpperCase()}'),
          const SizedBox(height: 24),

          if (isAdmin) ...[
            const Text(
              'Dashboard Admin',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            buildDashboard(),
            const SizedBox(height: 20),
          ],

          const Text(
            'Menu Utama',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          menuCard(
            title: 'Data Produk',
            subtitle: 'Lihat dan kelola produk ATK',
            icon: Icons.inventory_2,
            onTap: () {
              openPage(
                ProductPage(
                  token: widget.token,
                  isAdmin: isAdmin,
                ),
              );
            },
          ),

          const SizedBox(height: 8),

          menuCard(
            title: 'Kategori',
            subtitle: 'Lihat dan kelola kategori produk',
            icon: Icons.category,
            onTap: () {
              openPage(
                CategoryPage(
                  token: widget.token,
                  isAdmin: isAdmin,
                ),
              );
            },
          ),

          const SizedBox(height: 8),

          menuCard(
            title: 'Transaksi',
            subtitle: 'Lihat dan buat transaksi',
            icon: Icons.receipt_long,
            onTap: () {
              openPage(
                TransactionPage(
                  token: widget.token,
                  isAdmin: isAdmin,
                ),
              );
            },
          ),

          if (isAdmin) ...[
            const SizedBox(height: 8),
            menuCard(
              title: 'Laporan Penjualan',
              subtitle: 'Lihat rekap dan riwayat penjualan',
              icon: Icons.bar_chart,
              onTap: () {
                openPage(
                  ReportPage(
                    token: widget.token,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}