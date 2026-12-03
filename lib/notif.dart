import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

/// Angka notifikasi di menu bawah: berapa informasi / lowongan / barang bekas / produk yang baru masuk sejak
/// terakhir dilihat. Id terbesar yang sudah dilihat per jenis disimpan di HP ("lihat_<jenis>"); server
/// (GET api/baru) menghitung yang lebih baru dari itu.
///
/// Angka hilang saat bagiannya dibuka: sub-tab Info (Pengumuman, Vokasi, Umum, Lowongan, Barang Bekas) atau
/// daftar produk "Selengkapnya" untuk produk.
class Notif extends ChangeNotifier {
  Notif._();
  static final Notif i = Notif._();

  static const jenisInfo = ['pengumuman', 'vokasi', 'umum', 'lowongan', 'barang'];
  static const semuaJenis = [...jenisInfo, 'produk'];

  final Map<String, int> _baru = {};
  final Map<String, int> _maks = {};
  final _muatUlang = StreamController<String>.broadcast();
  bool _memuat = false;

  int baru(String jenis) => _baru[jenis] ?? 0;
  int get totalInfo => jenisInfo.fold(0, (n, j) => n + baru(j));

  /// Dipancarkan saat bagian yang punya item baru dibuka: daftar bagian itu sebaiknya dimuat ulang
  /// supaya item barunya langsung terlihat.
  Stream<String> get muatUlang => _muatUlang.stream;

  /// Ambil hitungan terbaru dari server. Gagal (offline, belum disetujui) diabaikan: angka lama tetap.
  Future<void> segarkan() async {
    if (_memuat || Api.i.saya == null) return;
    _memuat = true;
    try {
      final p = await SharedPreferences.getInstance();
      final sejak = <String, int>{
        for (final j in semuaJenis)
          if (p.getInt('lihat_$j') != null) j: p.getInt('lihat_$j')!,
      };
      final hasil = await Api.i.hitungBaru(sejak);
      hasil.forEach((jenis, nilai) {
        _maks[jenis] = nilai.$2;
        // Pertama kali (baru pasang / baru masuk): anggap semua yang ada sudah dilihat.
        if (!sejak.containsKey(jenis)) p.setInt('lihat_$jenis', nilai.$2);
        _baru[jenis] = nilai.$1;
      });
      notifyListeners();
    } catch (_) {
      // abaikan
    } finally {
      _memuat = false;
    }
  }

  /// Bagian [jenis] sedang dibuka anggota: tandai semua item yang ada sudah dilihat.
  Future<void> sudahLihat(String jenis) async {
    final maks = _maks[jenis];
    if (maks == null) return;
    final adaBaru = baru(jenis) > 0;
    _baru[jenis] = 0;
    final p = await SharedPreferences.getInstance();
    await p.setInt('lihat_$jenis', maks);
    if (adaBaru) {
      notifyListeners();
      _muatUlang.add(jenis);
    }
  }

  /// Keluar akun (layar utama ditutup): lupakan angka; catatan "sudah dilihat" di HP tetap.
  /// Tidak memberi tahu pendengar karena layarnya sedang dibongkar.
  void kosongkan() {
    _baru.clear();
    _maks.clear();
  }
}

/// Teks angka di lencana: 1..99, lalu "99+".
String teksLencana(int n) => n > 99 ? '99+' : '$n';
