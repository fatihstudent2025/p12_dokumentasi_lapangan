// lib/screens/daftar_berkas_screen.dart
// Pertemuan 11 + Latihan 2 (pencarian) dan 3 (pengurutan).
// Pertemuan 12: foto dicari lewat basis data, bukan catatan JSON.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import 'detail_foto_screen.dart';

/// Urutan daftar berkas (Latihan 3).
enum UrutBerkas { terbaru, terlama, terbesar, terkecil }

typedef DataBerkas = (File, int, DateTime);

class DaftarBerkasScreen extends StatefulWidget {
  const DaftarBerkasScreen({super.key});

  @override
  State<DaftarBerkasScreen> createState() => _DaftarBerkasScreenState();
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<DataBerkas>> _berkasFuture;
  String _kataCari = ''; // Latihan 2
  UrutBerkas _urutan = UrutBerkas.terbaru; // Latihan 3

  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  Future<List<DataBerkas>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final hasil = <DataBerkas>[];
    for (final b in berkas) {
      final stat = await b.stat();
      hasil.add((b, stat.size, stat.modified));
    }
    return hasil;
  }

  void _segarkan() {
    setState(() {
      _berkasFuture = _muatBerkas();
    });
  }

  bool _berkasGambar(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  /// Latihan 2 dan 3: saring dan urutkan SALINAN daftar (tanpa muat ulang).
  List<DataBerkas> _olah(List<DataBerkas> sumber) {
    final kata = _kataCari.trim().toLowerCase();
    final hasil = sumber
        .where((d) => namaBerkas(d.$1.path).toLowerCase().contains(kata))
        .toList();
    switch (_urutan) {
      case UrutBerkas.terbaru:
        hasil.sort((a, b) => b.$3.compareTo(a.$3));
      case UrutBerkas.terlama:
        hasil.sort((a, b) => a.$3.compareTo(b.$3));
      case UrutBerkas.terbesar:
        hasil.sort((a, b) => b.$2.compareTo(a.$2));
      case UrutBerkas.terkecil:
        hasil.sort((a, b) => a.$2.compareTo(b.$2));
    }
    return hasil;
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _konfirmasiHapus(File berkas) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Berkas'),
        content: Text('Hapus ${namaBerkas(berkas.path)} dari penyimpanan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;

    try {
      await context.read<DokumentasiProvider>().hapusBerkasDariPath(berkas.path);
      if (!mounted) return;
      _pesan('Berkas dihapus dari penyimpanan.');
    } catch (e) {
      if (!mounted) return;
      _pesan('Berkas tidak dapat dihapus: $e');
    }
    _segarkan();
  }

  Future<void> _bukaDetail(File berkas) async {
    final provider = context.read<DokumentasiProvider>();
    final foto = await provider.cariBerdasarkanPath(berkas.path);
    if (!mounted) return;
    if (foto == null) {
      _pesan('Data foto tidak ditemukan di basis data.');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathTampil),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          // Latihan 3: menu pengurutan
          PopupMenuButton<UrutBerkas>(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan',
            initialValue: _urutan,
            onSelected: (v) => setState(() => _urutan = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: UrutBerkas.terbaru, child: Text('Tanggal terbaru')),
              PopupMenuItem(value: UrutBerkas.terlama, child: Text('Tanggal terlama')),
              PopupMenuItem(value: UrutBerkas.terbesar, child: Text('Ukuran terbesar')),
              PopupMenuItem(value: UrutBerkas.terkecil, child: Text('Ukuran terkecil')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
        ],
        // Latihan 2: kolom pencarian
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _kataCari = v),
              decoration: InputDecoration(
                hintText: 'Cari nama berkas...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<DataBerkas>>(
        future: _berkasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal membaca berkas: ${snapshot.error}'));
          }
          final semua = snapshot.data ?? [];
          if (semua.isEmpty) {
            return const Center(
              child: Text('Belum ada berkas di penyimpanan permanen.'),
            );
          }
          final daftar = _olah(semua);
          if (daftar.isEmpty) {
            return Center(child: Text('Tidak ada berkas yang cocok dengan "$_kataCari"'));
          }

          return ListView.builder(
            itemCount: daftar.length,
            itemBuilder: (context, indeks) {
              final (berkas, ukuran, diubah) = daftar[indeks];
              final gambar = _berkasGambar(berkas.path);
              return ListTile(
                leading: gambar
                    ? Image.file(berkas, width: 56, height: 56, fit: BoxFit.cover)
                    : const Icon(Icons.description, size: 40),
                title: Text(namaBerkas(berkas.path)),
                subtitle: Text('${formatUkuran(ukuran)} • ${formatTanggal(diubah)}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus berkas',
                  onPressed: () => _konfirmasiHapus(berkas),
                ),
                onTap: gambar ? () => _bukaDetail(berkas) : null,
              );
            },
          );
        },
      ),
    );
  }
}
