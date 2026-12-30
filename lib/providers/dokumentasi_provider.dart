// lib/providers/dokumentasi_provider.dart
// Pertemuan 12: sumber data kini SQLite lewat DokumentasiRepository.
// Alur kamera + kompres + salin permanen (Pertemuan 10-11) tetap dipakai.
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/foto_dokumentasi.dart';
import '../models/kategori.dart';
import '../repositories/dokumentasi_repository.dart';
import '../services/ekspor_csv_service.dart';
import '../services/kamera_service.dart';
import '../services/penyimpanan_service.dart';
import '../utils/format_ukuran.dart';

class DokumentasiProvider extends ChangeNotifier {
  DokumentasiProvider({
    DokumentasiRepository? repository,
    KameraService? kameraService,
    PenyimpananService? penyimpananService,
  })  : _repository = repository ?? DokumentasiRepository(),
        _kameraService = kameraService ?? KameraService(),
        _penyimpananService = penyimpananService ?? PenyimpananService();

  final DokumentasiRepository _repository;
  final KameraService _kameraService;
  final PenyimpananService _penyimpananService;

  /// Latihan 5: jumlah baris per halaman.
  static const int ukuranHalaman = 10;

  List<FotoDokumentasi> _daftar = [];
  List<Kategori> _kategori = [];

  bool _memuat = false; // memuat halaman pertama
  bool _memuatLagi = false; // memuat halaman berikutnya
  bool _masihAda = true; // masih ada halaman berikutnya
  bool _menyimpan = false; // sedang menyimpan foto
  String? _pesanError;
  String? _infoKompresi;

  // Kriteria tampilan katalog
  String _kataKunci = '';
  String? _kategoriId;
  bool _terbaruDulu = true;

  int _versiMuat = 0; // menolak hasil query lama yang datang terlambat

  List<FotoDokumentasi> get daftar => List.unmodifiable(_daftar);
  List<Kategori> get kategori => List.unmodifiable(_kategori);
  bool get memuat => _memuat;
  bool get memuatLagi => _memuatLagi;
  bool get masihAda => _masihAda;
  bool get menyimpan => _menyimpan;
  String? get pesanError => _pesanError;
  String? get infoKompresi => _infoKompresi;
  String? get kategoriTerpilih => _kategoriId;
  bool get terbaruDulu => _terbaruDulu;

  // ---------------- Memuat data ----------------

  /// Memuat kategori dan halaman pertama sesuai kriteria saat ini.
  Future<void> muat() async {
    try {
      _kategori = await _repository.getKategori();
    } catch (e) {
      _pesanError = 'Gagal memuat kategori: $e';
    }
    await _muatHalaman(ulang: true);
  }

  /// Latihan 5: muat 10 baris berikutnya.
  Future<void> muatLagi() => _muatHalaman(ulang: false);

  Future<void> _muatHalaman({required bool ulang}) async {
    if (!ulang && (_memuatLagi || _memuat || !_masihAda)) return;
    final versi = ++_versiMuat;
    if (ulang) {
      _memuat = true;
      _memuatLagi = false;
      _masihAda = true;
    } else {
      _memuatLagi = true;
    }
    notifyListeners();

    try {
      final hasil = await _repository.cariLengkap(
        kataKunci: _kataKunci,
        kategoriId: _kategoriId,
        terbaruDulu: _terbaruDulu,
        limit: ukuranHalaman,
        offset: ulang ? 0 : _daftar.length,
      );
      if (versi != _versiMuat) return;
      _daftar = ulang ? hasil : [..._daftar, ...hasil];
      // berhenti memuat bila baris yang kembali lebih sedikit dari limit
      _masihAda = hasil.length == ukuranHalaman;
    } catch (e) {
      if (versi == _versiMuat) _pesanError = 'Gagal memuat data: $e';
    } finally {
      if (versi == _versiMuat) {
        _memuat = false;
        _memuatLagi = false;
        notifyListeners();
      }
    }
  }

  Future<void> cari(String kataKunci) {
    _kataKunci = kataKunci;
    return _muatHalaman(ulang: true);
  }

  Future<void> urutkan({required bool terbaruDulu}) {
    _terbaruDulu = terbaruDulu;
    return _muatHalaman(ulang: true);
  }

  Future<void> filterKategori(String? kategoriId) {
    _kategoriId = kategoriId;
    return _muatHalaman(ulang: true);
  }

  // ---------------- Tambah foto (kamera/galeri) ----------------

  /// Mengambil foto lalu menyimpannya permanen dan ke basis data.
  Future<bool> ambilDanSimpanFoto({required bool dariKamera}) async {
    _pesanError = null;
    String? pathCache;
    try {
      pathCache = dariKamera
          ? await _kameraService.ambilDariKamera()
          : await _kameraService.pilihDariGaleri();
    } catch (e) {
      _pesanError = 'Gagal mengakses kamera/galeri: $e';
      notifyListeners();
      return false;
    }
    if (pathCache == null) return false; // pengguna membatalkan
    return tambahFotoDariCache(pathCache);
  }

  /// Kompres, salin ke permanen, lalu INSERT ke tabel dokumentasi.
  Future<bool> tambahFotoDariCache(
    String pathCache, {
    String judul = '',
    String keterangan = '',
  }) async {
    _menyimpan = true;
    _pesanError = null;
    _infoKompresi = null;
    notifyListeners();
    try {
      final sekarang = DateTime.now();
      final id = sekarang.microsecondsSinceEpoch.toString();

      final k = await _penyimpananService.kompresFoto(pathCache, id);
      _infoKompresi = 'Ukuran ${formatUkuran(k.ukuranAsli)} '
          '-> ${formatUkuran(k.ukuranKompres)}';

      final pathPermanen =
          await _penyimpananService.salinKePermanen(k.path, id);
      await _repository.insert(FotoDokumentasi(
        id: id,
        pathFoto: pathCache,
        pathPermanen: pathPermanen,
        judul: judul.isEmpty ? 'Dokumentasi $id' : judul,
        keterangan: keterangan,
        waktuAmbil: sekarang,
      ));
      await _muatHalaman(ulang: true);
      return true;
    } catch (e) {
      _pesanError = 'Gagal menyimpan foto: $e';
      return false;
    } finally {
      _menyimpan = false;
      notifyListeners();
    }
  }

  // ---------------- Update dan hapus ----------------

  Future<bool> perbarui(FotoDokumentasi foto) async {
    try {
      await _repository.update(foto);
      await _muatHalaman(ulang: true);
      return true;
    } catch (e) {
      _pesanError = 'Gagal memperbarui data: $e';
      notifyListeners();
      return false;
    }
  }

  /// Menghapus baris basis data beserta berkas pathPermanen dan pathFoto.
  /// Berkas permanen hanya dihapus bila di direktori aplikasi; berkas asal
  /// hanya bila di direktori cache aplikasi.
  Future<bool> hapus(FotoDokumentasi foto) async {
    try {
      await _repository.delete(foto.id);
      if (foto.pathPermanen != null) {
        await _penyimpananService.hapusBerkas(foto.pathPermanen!);
      }
      await _penyimpananService.hapusBerkasCache(foto.pathFoto);
      await _muatHalaman(ulang: true);
      return true;
    } catch (e) {
      _pesanError = 'Gagal menghapus: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------- Daftar Berkas ----------------

  Future<List<File>> daftarBerkas() => _penyimpananService.daftarBerkas();

  Future<FotoDokumentasi?> cariBerdasarkanPath(String path) =>
      _repository.getByPath(path);

  /// Menghapus berkas dari Daftar Berkas; bila berkas itu foto yang tercatat,
  /// baris basis datanya ikut dihapus (berkas dan metadata tetap konsisten).
  Future<void> hapusBerkasDariPath(String path) async {
    final foto = await _repository.getByPath(path);
    if (foto != null) {
      if (!await hapus(foto)) throw Exception(_pesanError ?? 'Gagal menghapus');
      return;
    }
    await _penyimpananService.hapusBerkas(path);
  }

  // ---------------- Data contoh, impor JSON, statistik, CSV ----------------

  Future<void> imporDataContoh() async {
    final sekarang = DateTime.now();
    await _repository.insertBatch([
      FotoDokumentasi(
        id: 'contoh-1',
        pathFoto: '',
        judul: 'Contoh: Gerbang Kampus',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang,
        kategoriId: 'infrastruktur',
        lokasi: 'Yogyakarta',
      ),
      FotoDokumentasi(
        id: 'contoh-2',
        pathFoto: '',
        judul: 'Contoh: Ruang Praktikum',
        keterangan: 'Data contoh hasil impor batch',
        waktuAmbil: sekarang.subtract(const Duration(minutes: 5)),
        kategoriId: 'kegiatan',
      ),
    ]);
    await _muatHalaman(ulang: true);
  }

  /// Memindahkan data catatan JSON Pertemuan 11 ke basis data.
  /// Mengembalikan jumlah baris yang diimpor.
  Future<int> imporDariCatatanJson() async {
    final lama = await _penyimpananService.bacaCatatanJson();
    if (lama.isEmpty) return 0;
    await _repository.insertBatch(lama);
    await _muatHalaman(ulang: true);
    return lama.length;
  }

  Future<List<StatistikKategori>> statistik() =>
      _repository.statistikPerKategori();

  /// Latihan 4: ekspor seluruh tabel ke katalog.csv.
  Future<String> eksporKeCsv() async {
    final semua = await _repository.getAll();
    return eksporCsv(semua);
  }
}
