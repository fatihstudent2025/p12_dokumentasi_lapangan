// lib/repositories/dokumentasi_repository.dart
// Satu-satunya class yang menulis operasi basis data.
// Semua nilai dari pengguna diteruskan lewat whereArgs / argumen "?".
import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../models/foto_dokumentasi.dart';
import '../models/kategori.dart';

class DokumentasiRepository {
  final DatabaseHelper _databaseHelper;

  DokumentasiRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<Database> get _db => _databaseHelper.database;

  static const String _t = DatabaseHelper.tabelDokumentasi;
  static const String _k = DatabaseHelper.tabelKategori;

  // ---------------- CRUD (Langkah 4) ----------------

  Future<void> insert(FotoDokumentasi foto) async {
    final db = await _db;
    await db.insert(
      _t,
      foto.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FotoDokumentasi>> getAll() => cariLengkap();

  Future<FotoDokumentasi?> getById(String id) async {
    final db = await _db;
    final baris = await db.query(_t, where: 'id = ?', whereArgs: [id], limit: 1);
    if (baris.isEmpty) return null;
    return FotoDokumentasi.fromMap(baris.first);
  }

  /// Mencari baris berdasarkan path permanen (dipakai Daftar Berkas).
  Future<FotoDokumentasi?> getByPath(String pathPermanen) async {
    final db = await _db;
    final baris = await db.query(
      _t,
      where: 'path_permanen = ?',
      whereArgs: [pathPermanen],
      limit: 1,
    );
    if (baris.isEmpty) return null;
    return FotoDokumentasi.fromMap(baris.first);
  }

  Future<void> update(FotoDokumentasi foto) async {
    final db = await _db;
    await db.update(
      _t,
      foto.toMap(),
      where: 'id = ?',
      whereArgs: [foto.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete(_t, where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Pencarian dan pengurutan (Langkah 5) ----------------

  Future<List<FotoDokumentasi>> search(String kataKunci) =>
      cariLengkap(kataKunci: kataKunci);

  Future<List<FotoDokumentasi>> getAllTerurut({bool terbaruDulu = true}) =>
      cariLengkap(terbaruDulu: terbaruDulu);

  /// Query gabungan: pencarian LIKE, filter kategori (JOIN, Latihan 1),
  /// pengurutan, dan paginasi LIMIT/OFFSET (Latihan 5).
  /// Nilai dari pengguna selalu lewat argumen "?", tidak pernah digabung
  /// ke string SQL.
  Future<List<FotoDokumentasi>> cariLengkap({
    String kataKunci = '',
    String? kategoriId,
    bool terbaruDulu = true,
    int? limit,
    int offset = 0,
  }) async {
    final db = await _db;
    final kondisi = <String>[];
    final args = <Object?>[];

    final kata = kataKunci.trim();
    if (kata.isNotEmpty) {
      kondisi.add('(d.judul LIKE ? OR d.keterangan LIKE ?)');
      args
        ..add('%$kata%')
        ..add('%$kata%');
    }
    if (kategoriId != null) {
      kondisi.add('d.kategori_id = ?');
      args.add(kategoriId);
    }

    final where = kondisi.isEmpty ? '' : 'WHERE ${kondisi.join(' AND ')}';
    final arah = terbaruDulu ? 'DESC' : 'ASC'; // dari bool, bukan dari pengguna
    var sql = 'SELECT d.*, k.nama AS nama_kategori FROM $_t d '
        'LEFT JOIN $_k k ON k.id = d.kategori_id '
        '$where ORDER BY d.waktu_ambil $arah, d.id';
    if (limit != null) {
      sql += ' LIMIT ? OFFSET ?';
      args
        ..add(limit)
        ..add(offset);
    }

    final baris = await db.rawQuery(sql, args);
    return baris.map(FotoDokumentasi.fromMap).toList();
  }

  // ---------------- Transaksi batch (Langkah 6) ----------------

  /// Semua insert dalam satu transaksi: semua berhasil atau semua dibatalkan.
  Future<void> insertBatch(List<FotoDokumentasi> daftar) async {
    final db = await _db;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final foto in daftar) {
        batch.insert(
          _t,
          foto.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  // ---------------- Kategori dan statistik (Latihan 1 dan 2) ----------------

  Future<List<Kategori>> getKategori() async {
    final db = await _db;
    final baris = await db.query(_k, orderBy: 'nama ASC');
    return baris.map(Kategori.fromMap).toList();
  }

  /// COUNT + GROUP BY: jumlah dokumentasi per kategori.
  Future<List<StatistikKategori>> statistikPerKategori() async {
    final db = await _db;
    final baris = await db.rawQuery(
      "SELECT COALESCE(k.nama, 'Tanpa kategori') AS nama, "
      'COUNT(*) AS jumlah '
      'FROM $_t d LEFT JOIN $_k k ON k.id = d.kategori_id '
      'GROUP BY d.kategori_id ORDER BY jumlah DESC, nama ASC',
    );
    return baris
        .map((b) => StatistikKategori(
              nama: b['nama'] as String,
              jumlah: b['jumlah'] as int,
            ))
        .toList();
  }
}
