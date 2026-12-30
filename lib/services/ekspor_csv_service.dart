// lib/services/ekspor_csv_service.dart  (Latihan 4)
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/foto_dokumentasi.dart';

/// Membungkus nilai CSV: bila berisi koma, kutip, atau baris baru maka
/// diberi tanda kutip ganda dan kutip di dalamnya digandakan.
String _sel(String? nilai) {
  var t = nilai ?? '';
  // Mencegah formula injection saat dibuka di spreadsheet.
  if (t.isNotEmpty && '=+-@'.contains(t[0])) t = "'$t";
  if (t.contains(',') || t.contains('"') || t.contains('\n') || t.contains('\r')) {
    return '"${t.replaceAll('"', '""')}"';
  }
  return t;
}

/// Menulis seluruh baris menjadi katalog.csv di direktori dokumen aplikasi.
/// Mengembalikan path berkas hasil ekspor.
Future<String> eksporCsv(List<FotoDokumentasi> daftar) async {
  final sb = StringBuffer(
    'id,judul,path_foto,path_permanen,keterangan,waktu_ambil\n',
  );
  for (final f in daftar) {
    sb.writeln([
      f.id,
      f.judul,
      f.pathFoto,
      f.pathPermanen,
      f.keterangan,
      f.waktuAmbil.toIso8601String(),
    ].map(_sel).join(','));
  }
  final dir = await getApplicationDocumentsDirectory();
  final berkas = File('${dir.path}/katalog.csv');
  await berkas.writeAsString(sb.toString(), flush: true);
  return berkas.path;
}
