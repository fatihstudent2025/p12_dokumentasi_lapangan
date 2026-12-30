// lib/screens/statistik_screen.dart  (Latihan 2: COUNT + GROUP BY)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kategori.dart';
import '../providers/dokumentasi_provider.dart';

class StatistikScreen extends StatelessWidget {
  const StatistikScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<DokumentasiProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Statistik per Kategori')),
      body: FutureBuilder<List<StatistikKategori>>(
        future: provider.statistik(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat statistik: ${snapshot.error}'));
          }
          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return const Center(child: Text('Belum ada data dokumentasi.'));
          }
          final maks = data.map((e) => e.jumlah).reduce((a, b) => a > b ? a : b);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final s in data)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s.nama}: ${s.jumlah} dokumentasi'),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: s.jumlah / maks,
                        minHeight: 10,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
