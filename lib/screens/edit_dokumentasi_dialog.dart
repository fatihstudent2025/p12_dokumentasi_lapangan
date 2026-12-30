// lib/screens/edit_dokumentasi_dialog.dart
// Edit judul dan keterangan (Langkah 9) + kategori (Latihan 1) + lokasi (Latihan 3).
// Mengembalikan FotoDokumentasi hasil edit bila disimpan, atau null bila batal.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';

class EditDokumentasiDialog extends StatefulWidget {
  final FotoDokumentasi foto;
  const EditDokumentasiDialog({super.key, required this.foto});

  @override
  State<EditDokumentasiDialog> createState() => _EditDokumentasiDialogState();
}

class _EditDokumentasiDialogState extends State<EditDokumentasiDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judul;
  late final TextEditingController _keterangan;
  late final TextEditingController _lokasi;
  String? _kategoriId;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _judul = TextEditingController(text: widget.foto.judul);
    _keterangan = TextEditingController(text: widget.foto.keterangan);
    _lokasi = TextEditingController(text: widget.foto.lokasi ?? '');
    _kategoriId = widget.foto.kategoriId;
  }

  @override
  void dispose() {
    _judul.dispose();
    _keterangan.dispose();
    _lokasi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<DokumentasiProvider>();
    final navigator = Navigator.of(context);
    final lokasi = _lokasi.text.trim();
    final namaKategori = _kategoriId == null
        ? null
        : provider.kategori.firstWhere((k) => k.id == _kategoriId).nama;

    final hasil = widget.foto.copyWith(
      judul: _judul.text.trim(),
      keterangan: _keterangan.text.trim(),
      lokasi: lokasi,
      kosongkanLokasi: lokasi.isEmpty,
      kategoriId: _kategoriId,
      namaKategori: namaKategori,
      kosongkanKategori: _kategoriId == null,
    );

    setState(() => _menyimpan = true);
    final berhasil = await provider.perbarui(hasil); // UPDATE ... WHERE id = ?
    if (!mounted) return;
    if (berhasil) {
      navigator.pop(hasil);
    } else {
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.pesanError ?? 'Gagal menyimpan')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kategori = context.read<DokumentasiProvider>().kategori;

    return AlertDialog(
      title: const Text('Edit Dokumentasi'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _judul,
                decoration: const InputDecoration(labelText: 'Judul'),
                validator: (nilai) {
                  if (nilai == null || nilai.trim().length < 3) {
                    return 'Judul minimal 3 karakter';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _keterangan,
                decoration: const InputDecoration(labelText: 'Keterangan'),
                maxLines: 3,
              ),
              TextFormField(
                controller: _lokasi,
                decoration: const InputDecoration(labelText: 'Lokasi'),
              ),
              DropdownButtonFormField<String?>(
                initialValue: _kategoriId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tanpa kategori'),
                  ),
                  for (final k in kategori)
                    DropdownMenuItem<String?>(value: k.id, child: Text(k.nama)),
                ],
                onChanged: (v) => setState(() => _kategoriId = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _menyimpan ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _menyimpan ? null : _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
