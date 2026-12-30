// lib/screens/katalog_screen.dart
// Layar utama: katalog dari SQLite dengan pencarian, pengurutan, filter
// kategori (Latihan 1), paginasi (Latihan 5), dan alur ambil foto.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import '../utils/izin_perangkat.dart';
import 'daftar_berkas_screen.dart';
import 'detail_foto_screen.dart';
import 'statistik_screen.dart';

class KatalogScreen extends StatefulWidget {
  const KatalogScreen({super.key});

  @override
  State<KatalogScreen> createState() => _KatalogScreenState();
}

class _KatalogScreenState extends State<KatalogScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // Latihan 5: muat halaman berikutnya saat mendekati akhir daftar
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
        context.read<DokumentasiProvider>().muatLagi();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DokumentasiProvider>().muat();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _ambilFoto(bool dariKamera) async {
    // Izin dulu (Pertemuan 10), baru buka kamera/galeri
    final status =
        dariKamera ? await mintaIzinKamera() : await mintaIzinGaleri();
    if (!mounted) return;
    if (status == StatusIzin.ditolak) {
      _pesan('Izin ditolak. Fitur ini tidak dapat digunakan.');
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _dialogPengaturan();
      return;
    }

    final provider = context.read<DokumentasiProvider>();
    final berhasil = await provider.ambilDanSimpanFoto(dariKamera: dariKamera);
    if (!mounted) return;
    _pesan(berhasil
        ? 'Foto tersimpan. ${provider.infoKompresi ?? ''}'
        : (provider.pesanError ?? 'Pengambilan foto dibatalkan.'));
  }

  Future<void> _dialogPengaturan() async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin ditolak permanen. Aktifkan melalui Pengaturan aplikasi. '
          'Data yang sudah tersimpan tetap dapat dibuka.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }

  Future<void> _menu(String pilihan) async {
    final provider = context.read<DokumentasiProvider>();
    try {
      switch (pilihan) {
        case 'contoh':
          await provider.imporDataContoh();
          if (mounted) _pesan('Data contoh diimpor (batch).');
        case 'json':
          final n = await provider.imporDariCatatanJson();
          if (mounted) _pesan('$n data dari catatan JSON diimpor.');
        case 'csv':
          final path = await provider.eksporKeCsv();
          if (mounted) _pesan('Diekspor ke: $path');
        case 'statistik':
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const StatistikScreen()));
        case 'berkas':
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DaftarBerkasScreen()));
      }
    } catch (e) {
      if (mounted) _pesan('Gagal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Dokumentasi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library),
            tooltip: 'Pilih dari Galeri',
            onPressed: provider.menyimpan ? null : () => _ambilFoto(false),
          ),
          IconButton(
            icon: Icon(provider.terbaruDulu
                ? Icons.arrow_downward
                : Icons.arrow_upward),
            tooltip: provider.terbaruDulu ? 'Terbaru dulu' : 'Terlama dulu',
            onPressed: () => provider.urutkan(terbaruDulu: !provider.terbaruDulu),
          ),
          PopupMenuButton<String>(
            onSelected: _menu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'contoh', child: Text('Impor data contoh')),
              PopupMenuItem(value: 'json', child: Text('Impor catatan JSON (P11)')),
              PopupMenuItem(value: 'statistik', child: Text('Statistik kategori')),
              PopupMenuItem(value: 'csv', child: Text('Ekspor CSV')),
              PopupMenuItem(value: 'berkas', child: Text('Daftar Berkas')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari judul atau keterangan',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: provider.cari,
            ),
          ),
          // Latihan 1: filter kategori
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String?>(
              isExpanded: true,
              value: provider.kategoriTerpilih,
              hint: const Text('Semua kategori'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua kategori'),
                ),
                for (final k in provider.kategori)
                  DropdownMenuItem<String?>(value: k.id, child: Text(k.nama)),
              ],
              onChanged: provider.filterKategori,
            ),
          ),
          Expanded(child: _daftar(provider)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.menyimpan ? null : () => _ambilFoto(true),
        tooltip: 'Ambil Foto',
        child: provider.menyimpan
            ? const CircularProgressIndicator()
            : const Icon(Icons.camera_alt),
      ),
    );
  }

  Widget _daftar(DokumentasiProvider provider) {
    if (provider.memuat && provider.daftar.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.daftar.isEmpty) {
      return const Center(child: Text('Belum ada data dokumentasi.'));
    }

    final tambahan = provider.masihAda ? 1 : 0; // baris "Muat Lagi"
    return ListView.builder(
      controller: _scroll,
      itemCount: provider.daftar.length + tambahan,
      itemBuilder: (context, index) {
        if (index == provider.daftar.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: provider.memuatLagi
                  ? const CircularProgressIndicator()
                  : TextButton(
                      onPressed: provider.muatLagi,
                      child: const Text('Muat Lagi'),
                    ),
            ),
          );
        }

        final foto = provider.daftar[index];
        final berkas = File(foto.pathTampil);
        final info = [
          if (foto.namaKategori != null) foto.namaKategori!,
          if (foto.lokasi != null && foto.lokasi!.isNotEmpty) foto.lokasi!,
        ].join(' • ');

        return ListTile(
          leading: foto.pathTampil.isNotEmpty && berkas.existsSync()
              ? Image.file(berkas, width: 56, height: 56, fit: BoxFit.cover)
              : const Icon(Icons.image_not_supported, size: 40),
          title: Text(foto.judul),
          subtitle: Text(
            '${info.isEmpty ? '' : '$info\n'}'
            '${foto.keterangan.isEmpty ? '' : '${foto.keterangan}\n'}'
            '${formatTanggal(foto.waktuAmbil)}',
          ),
          isThreeLine: true,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetailFotoScreen(
                  foto: foto,
                  pathFoto: foto.pathTampil,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
