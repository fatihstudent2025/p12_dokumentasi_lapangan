// lib/models/foto_dokumentasi.dart
// Pertemuan 12: ditambah toMap/fromMap (pemetaan ke baris tabel SQLite).
// Latihan 1 menambah kategoriId/namaKategori, Latihan 3 menambah lokasi.

/// Data satu foto dokumentasi lapangan.
class FotoDokumentasi {
  final String id;
  final String pathFoto; // path asal (cache dari image_picker)
  final String? pathPermanen; // path permanen setelah disalin (Pertemuan 11)
  final String judul;
  final String keterangan;
  final DateTime waktuAmbil;
  final String? kategoriId; // Latihan 1
  final String? namaKategori; // hasil JOIN, tidak disimpan di tabel dokumentasi
  final String? lokasi; // Latihan 3

  const FotoDokumentasi({
    required this.id,
    required this.pathFoto,
    this.pathPermanen,
    required this.judul,
    this.keterangan = '',
    required this.waktuAmbil,
    this.kategoriId,
    this.namaKategori,
    this.lokasi,
  });

  /// Path yang ditampilkan UI: utamakan berkas permanen.
  String get pathTampil => pathPermanen ?? pathFoto;

  FotoDokumentasi copyWith({
    String? pathPermanen,
    String? judul,
    String? keterangan,
    String? kategoriId,
    String? namaKategori,
    String? lokasi,
    bool kosongkanKategori = false,
    bool kosongkanLokasi = false,
  }) {
    return FotoDokumentasi(
      id: id,
      pathFoto: pathFoto,
      pathPermanen: pathPermanen ?? this.pathPermanen,
      judul: judul ?? this.judul,
      keterangan: keterangan ?? this.keterangan,
      waktuAmbil: waktuAmbil,
      kategoriId: kosongkanKategori ? null : (kategoriId ?? this.kategoriId),
      namaKategori:
          kosongkanKategori ? null : (namaKategori ?? this.namaKategori),
      lokasi: kosongkanLokasi ? null : (lokasi ?? this.lokasi),
    );
  }

  // ---- JSON (catatan Pertemuan 11, dipakai untuk impor ke database) ----
  Map<String, dynamic> toJson() => {
        'id': id,
        'pathFoto': pathFoto,
        'pathPermanen': pathPermanen,
        'judul': judul,
        'keterangan': keterangan,
        'waktuAmbil': waktuAmbil.toIso8601String(),
      };

  factory FotoDokumentasi.fromJson(Map<String, dynamic> json) {
    return FotoDokumentasi(
      id: json['id'] as String,
      pathFoto: json['pathFoto'] as String,
      pathPermanen: json['pathPermanen'] as String?,
      judul: json['judul'] as String,
      keterangan: (json['keterangan'] as String?) ?? '',
      waktuAmbil: DateTime.parse(json['waktuAmbil'] as String),
    );
  }

  // ---- Pemetaan ke baris tabel (camelCase Dart -> snake_case SQL) ----
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'judul': judul,
      'path_foto': pathFoto,
      'path_permanen': pathPermanen,
      'keterangan': keterangan,
      'waktu_ambil': waktuAmbil.toIso8601String(),
      'kategori_id': kategoriId,
      'lokasi': lokasi,
    };
  }

  factory FotoDokumentasi.fromMap(Map<String, Object?> map) {
    return FotoDokumentasi(
      id: map['id'] as String,
      judul: map['judul'] as String,
      pathFoto: map['path_foto'] as String,
      pathPermanen: map['path_permanen'] as String?,
      keterangan: (map['keterangan'] as String?) ?? '',
      waktuAmbil: DateTime.parse(map['waktu_ambil'] as String),
      kategoriId: map['kategori_id'] as String?,
      namaKategori: map['nama_kategori'] as String?,
      lokasi: map['lokasi'] as String?,
    );
  }
}
