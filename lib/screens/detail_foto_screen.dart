// lib/screens/detail_foto_screen.dart
// Pertemuan 12: tombol edit (UPDATE) dan hapus (DELETE baris + berkas).
// Tetap menerima dua argumen: foto dan pathFoto. Termasuk ekspor ke galeri (P11).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../services/ekspor_service.dart';
import '../utils/format_ukuran.dart';
import 'edit_dokumentasi_dialog.dart';

class DetailFotoScreen extends StatefulWidget {
  final FotoDokumentasi foto;
  final String pathFoto;

  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  final TransformationController _controller = TransformationController();
  late FotoDokumentasi _foto; // salinan lokal agar berubah setelah diedit
  bool _diperbesar = false;
  bool _sibuk = false;

  @override
  void initState() {
    super.initState();
    _foto = widget.foto;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _alihZoom() {
    setState(() {
      _diperbesar = !_diperbesar;
      _controller.value =
          _diperbesar ? (Matrix4.identity()..scale(2.5)) : Matrix4.identity();
    });
  }

  Future<void> _edit() async {
    final hasil = await showDialog<FotoDokumentasi>(
      context: context,
      builder: (_) => EditDokumentasiDialog(foto: _foto),
    );
    if (hasil != null && mounted) setState(() => _foto = hasil);
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Dokumentasi'),
        content: Text('Hapus "${_foto.judul}" beserta berkas fotonya?'),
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
    if (yakin != true || !mounted) return;

    final provider = context.read<DokumentasiProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final berhasil = await provider.hapus(_foto);
    if (berhasil) {
      navigator.pop();
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(provider.pesanError ?? 'Gagal menghapus')),
      );
    }
  }

  Future<void> _ekspor() async {
    setState(() => _sibuk = true);
    final galat = await eksporKeGaleri(_foto.pathPermanen);
    if (!mounted) return;
    setState(() => _sibuk = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(galat ?? 'Foto berhasil diekspor ke galeri perangkat.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final berkas = File(widget.pathFoto);
    final info = [
      if (_foto.namaKategori != null) 'Kategori: ${_foto.namaKategori}',
      if (_foto.lokasi != null && _foto.lokasi!.isNotEmpty)
        'Lokasi: ${_foto.lokasi}',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_foto.judul),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Ekspor ke galeri',
            onPressed: _sibuk ? null : _ekspor,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
            onPressed: _edit,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus',
            onPressed: _hapus,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onDoubleTap: _alihZoom,
              child: InteractiveViewer(
                transformationController: _controller,
                minScale: 1,
                maxScale: 4,
                child: Image.file(
                  berkas,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Text('Berkas foto tidak ditemukan di penyimpanan.'),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_foto.keterangan.isNotEmpty) Text(_foto.keterangan),
                for (final baris in info) Text(baris),
                Text('Diambil: ${formatTanggal(_foto.waktuAmbil)}'),
                const SizedBox(height: 8),
                Text(
                  'Path: ${widget.pathFoto}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
