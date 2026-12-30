// lib/models/kategori.dart  (Latihan 1 dan 2)

/// Satu baris tabel kategori.
class Kategori {
  final String id;
  final String nama;
  const Kategori({required this.id, required this.nama});

  factory Kategori.fromMap(Map<String, Object?> map) {
    return Kategori(id: map['id'] as String, nama: map['nama'] as String);
  }
}

/// Hasil statistik jumlah dokumentasi per kategori (Latihan 2).
class StatistikKategori {
  final String nama;
  final int jumlah;
  const StatistikKategori({required this.nama, required this.jumlah});
}
