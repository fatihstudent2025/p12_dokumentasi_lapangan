// lib/data/database_helper.dart
// Singleton: hanya satu koneksi ke katalog_dokumentasi.db selama aplikasi jalan.
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String namaDatabase = 'katalog_dokumentasi.db';
  static const String tabelDokumentasi = 'dokumentasi';
  static const String tabelKategori = 'kategori';

  // Versi 1 = skema modul (tabel dokumentasi).
  // Versi 2 = Latihan 1 (tabel kategori + kategori_id) dan Latihan 3 (lokasi).
  static const int versiDatabase = 2;

  Database? _database;

  Future<Database> get database async {
    _database ??= await _bukaDatabase();
    return _database!;
  }

  Future<Database> _bukaDatabase() async {
    final direktori = await getDatabasesPath();
    final path = join(direktori, namaDatabase);
    return openDatabase(
      path,
      version: versiDatabase,
      onConfigure: _konfigurasi,
      onCreate: _buatTabel,
      onUpgrade: _migrasi,
    );
  }

  /// Latihan 1: aktifkan penegakan foreign key.
  Future<void> _konfigurasi(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Instalasi baru: langsung membuat skema versi terbaru.
  Future<void> _buatTabel(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tabelKategori (
        id TEXT PRIMARY KEY,
        nama TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE $tabelDokumentasi (
        id TEXT PRIMARY KEY,
        judul TEXT NOT NULL,
        path_foto TEXT NOT NULL,
        path_permanen TEXT,
        keterangan TEXT,
        waktu_ambil TEXT NOT NULL,
        kategori_id TEXT REFERENCES $tabelKategori(id),
        lokasi TEXT
      )
    ''');
    await _isiKategoriAwal(db);
  }

  /// Migrasi data lama: dijalankan bila versi di berkas < versiDatabase.
  /// Data versi 1 tetap ada (hanya tabel/kolom baru yang ditambahkan).
  Future<void> _migrasi(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tabelKategori (
          id TEXT PRIMARY KEY,
          nama TEXT NOT NULL
        )
      ''');
      await db.execute(
        'ALTER TABLE $tabelDokumentasi '
        'ADD COLUMN kategori_id TEXT REFERENCES $tabelKategori(id)',
      );
      await db.execute('ALTER TABLE $tabelDokumentasi ADD COLUMN lokasi TEXT');
      await _isiKategoriAwal(db);
    }
  }

  Future<void> _isiKategoriAwal(Database db) async {
    const awal = {
      'umum': 'Umum',
      'infrastruktur': 'Infrastruktur',
      'lingkungan': 'Lingkungan',
      'kegiatan': 'Kegiatan',
    };
    final batch = db.batch();
    awal.forEach((id, nama) {
      batch.insert(
        tabelKategori,
        {'id': id, 'nama': nama},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });
    await batch.commit(noResult: true);
  }
}
