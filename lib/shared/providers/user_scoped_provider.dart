import 'package:flutter/foundation.dart';

/// Provider yang datanya milik satu akun.
///
/// Provider fitur dibuat sekali di atas [MaterialApp] (lihat `main.dart`) supaya
/// halaman yang dibuka lewat `Navigator.push` tetap bisa mengaksesnya. Akibatnya
/// provider tidak ikut dibuang saat logout, jadi datanya harus dikosongkan
/// setiap kali akun berganti agar data akun lama tidak tampil ke akun baru.
mixin UserScopedProvider on ChangeNotifier {
  Object? _boundUserId;
  bool _bound = false;
  int _scope = 0;

  /// Bertambah setiap akun berganti. Simpan nilainya sebelum `await`, lalu
  /// cek dengan [isStale] supaya hasil request akun lama tidak ditulis ke state.
  int get scope => _scope;
  bool isStale(int scopeAtStart) => scopeAtStart != _scope;

  /// Dipanggil oleh `ChangeNotifierProxyProvider` setiap [AuthProvider] berubah.
  void bindUser(Object? userId) {
    if (_bound && userId == _boundUserId) return;
    final changed = _bound;
    _bound = true;
    _boundUserId = userId;
    if (changed) {
      _scope++;
      reset();
      // bindUser dipanggil di tengah proses build, jadi pemberitahuan ke
      // listener ditunda sampai build selesai.
      Future.microtask(notifyListeners);
    }
  }

  /// Kembalikan semua state ke kondisi awal. Jangan panggil
  /// `notifyListeners()` di sini; [bindUser] yang memanggilnya.
  @protected
  void reset();
}
