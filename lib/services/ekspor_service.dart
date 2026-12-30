// lib/services/ekspor_service.dart  (Latihan 1)
import 'dart:io';

import 'package:gal/gal.dart';

/// Mengekspor foto permanen ke galeri publik perangkat.
/// Mengembalikan null bila berhasil, atau pesan kegagalan.
Future<String?> eksporKeGaleri(String? pathPermanen) async {
  if (pathPermanen == null || !await File(pathPermanen).exists()) {
    return 'Berkas permanen tidak ditemukan.';
  }
  try {
    // Android 10+ tidak memerlukan izin penyimpanan umum untuk menyimpan
    // gambar ke galeri, jadi tidak ada WRITE_EXTERNAL_STORAGE.
    await Gal.putImage(pathPermanen);
    return null;
  } catch (e) {
    final teks = e.toString().toLowerCase();
    if (teks.contains('access') || teks.contains('permission')) {
      return 'Izin ditolak. Aktifkan izin foto di Pengaturan aplikasi.';
    }
    return 'Gagal mengekspor: $e';
  }
}