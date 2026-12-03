import 'package:intl/intl.dart';

/// Format jam dari backend menjadi `HH:mm WITA`.
///
/// Backend (Laravel) memakai timezone Asia/Makassar (WITA), jadi semua jam di
/// response sudah WITA. Namun serialisasi JSON Laravel menambahkan 'Z' (penanda
/// UTC) yang keliru. Info timezone dibuang dan jam dibaca apa adanya supaya
/// tidak terjadi pergeseran ganda.
String formatToWita(dynamic dateString) {
  if (dateString == null) return '--:-- WITA';
  try {
    String raw = dateString.toString();
    raw = raw.replaceAll(RegExp(r'[Zz]$'), '');
    raw = raw.replaceAll(RegExp(r'[+-]\d{2}:\d{2}$'), '');
    final dt = DateTime.parse(raw);
    return '${DateFormat('HH:mm').format(dt)} WITA';
  } catch (e) {
    if (dateString.toString().length >= 16) {
      return '${dateString.toString().substring(11, 16)} WITA';
    }
    return '--:-- WITA';
  }
}
