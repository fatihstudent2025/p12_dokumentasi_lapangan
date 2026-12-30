// lib/services/penyimpanan_service.dart
// Satu-satunya lapisan yang memakai path_provider dan dart:io untuk berkas foto.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

import '../models/foto_dokumentasi.dart';

/// Hasil kompresi foto (Latihan 4).
class HasilKompresi {
  final String path;
  final int ukuranAsli;
  final int ukuranKompres;
  const HasilKompresi(this.path, this.ukuranAsli, this.ukuranKompres);
}

class PenyimpananService {
  static const String namaFolder = 'dokumentasi_lapangan';
  static const String namaCatatan = 'catatan_dokumentasi.json';
  static const List<String> ekstensiFoto = ['.jpg', '.jpeg', '.png'];

  /// Direktori permanen khusus aplikasi untuk foto dokumentasi.
  Future<Directory> direktoriPermanen() async {
    final dokumen = await getApplicationDocumentsDirectory();
    final dir = Directory('${dokumen.path}/$namaFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Direktori cache/sementara (foto image_picker umumnya di sini).
  Future<Directory> direktoriSementara() => getTemporaryDirectory();

  /// Direktori eksternal khusus aplikasi (Android saja, bisa null).
  Future<String?> pathEksternal() async {
    final dir = await getExternalStorageDirectory();
    return dir?.path;
  }

  String _ekstensi(String path) {
    final titik = path.lastIndexOf('.');
    if (titik < 0) return '';
    return path.substring(titik).toLowerCase();
  }

  /// Latihan 4: kompres foto sebelum disalin ke penyimpanan permanen.
  /// Bila kompresi gagal atau tidak mengecilkan berkas, berkas asli dipakai.
  Future<HasilKompresi> kompresFoto(String pathSumber, String id) async {
    final asli = await File(pathSumber).length();
    final sama = HasilKompresi(pathSumber, asli, asli);
    try {
      final tmp = await getTemporaryDirectory();
      final target = '${tmp.path}/kompres_$id.jpg';
      final hasil = await FlutterImageCompress.compressAndGetFile(
        pathSumber,
        target,
        quality: 70,
        minWidth: 1280,
        minHeight: 1280,
      );
      if (hasil == null) return sama;
      final baru = await File(hasil.path).length();
      if (baru >= asli) return sama;
      return HasilKompresi(hasil.path, asli, baru);
    } catch (_) {
      return sama;
    }
  }

  /// Menyalin foto dari cache ke penyimpanan permanen.
  /// Mengembalikan path permanen berkas hasil salinan.
  Future<String> salinKePermanen(String pathSumber, String id) async {
    final ekstensi = _ekstensi(pathSumber);
    if (!ekstensiFoto.contains(ekstensi)) {
      throw FormatException('Ekstensi berkas tidak didukung: $ekstensi');
    }
    final sumber = File(pathSumber);
    if (!await sumber.exists()) {
      throw FileSystemException('Berkas sumber tidak ditemukan', pathSumber);
    }
    final dir = await direktoriPermanen();
    if (pathSumber.startsWith('${dir.path}/')) return pathSumber;
    final tujuan = File('${dir.path}/foto_$id$ekstensi');
    final hasil = await sumber.copy(tujuan.path);
    return hasil.path;
  }

  /// Mendaftar berkas di direktori permanen, terbaru lebih dulu.
  Future<List<File>> daftarBerkas() async {
    final dir = await direktoriPermanen();
    final berkas = <File>[];
    await for (final entitas in dir.list()) {
      if (entitas is File) berkas.add(entitas);
    }
    final stat = <File, DateTime>{};
    for (final b in berkas) {
      stat[b] = (await b.stat()).modified;
    }
    berkas.sort((a, b) => stat[b]!.compareTo(stat[a]!));
    return berkas;
  }

  /// Menghapus berkas, hanya bila berada di direktori aplikasi.
  /// Catatan utama tidak boleh dihapus agar metadata tidak hilang.
  Future<void> hapusBerkas(String path) async {
    final dir = await direktoriPermanen();
    if (!path.startsWith('${dir.path}/') || path.contains('..')) {
      throw ArgumentError('Berkas di luar direktori aplikasi tidak boleh dihapus.');
    }
    if (path.split('/').last == namaCatatan) {
      throw ArgumentError('Catatan utama tidak boleh dihapus.');
    }
    final berkas = File(path);
    if (await berkas.exists()) await berkas.delete();
  }

  /// Menghapus berkas cache (path asal image_picker) bila memang berada
  /// di direktori sementara aplikasi. Path lain diabaikan demi keamanan.
  Future<void> hapusBerkasCache(String path) async {
    if (path.isEmpty || path.contains('..')) return;
    final tmp = await direktoriSementara();
    if (!path.startsWith('${tmp.path}/')) return;
    final berkas = File(path);
    if (await berkas.exists()) await berkas.delete();
  }

  // ---------------- Catatan JSON pendamping ----------------

  Future<File> _berkasCatatan() async {
    final dir = await direktoriPermanen();
    return File('${dir.path}/$namaCatatan');
  }

  /// Menulis metadata seluruh foto ke catatan JSON pendamping.
  Future<void> simpanCatatanJson(List<FotoDokumentasi> daftar) async {
    final berkas = await _berkasCatatan();
    final isi = jsonEncode(daftar.map((f) => f.toJson()).toList());
    await berkas.writeAsString(isi, flush: true);
  }

  /// Membaca metadata foto dari catatan JSON.
  /// Mengembalikan daftar kosong bila catatan belum ada atau rusak.
  Future<List<FotoDokumentasi>> bacaCatatanJson() async {
    final berkas = await _berkasCatatan();
    if (!await berkas.exists()) return [];
    try {
      final isi = await berkas.readAsString();
      if (isi.trim().isEmpty) return [];
      final data = jsonDecode(isi) as List<dynamic>;
      return data
          .map((e) => FotoDokumentasi.fromJson(e as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }
}
