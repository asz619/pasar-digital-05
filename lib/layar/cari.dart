import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';

import '../widget.dart';
import 'detail.dart';
import 'produk.dart';
import 'promo.dart';

class LayarCari extends StatefulWidget {
  const LayarCari({super.key});

  @override
  State<LayarCari> createState() => _LayarCariState();
}

class _LayarCariState extends State<LayarCari> {
  final _q = TextEditingController();
  final _gulir = ScrollController();
  Timer? _tunda;

  DataAwal? _awal;
  String _jenis = '';
  Kategori? _kategori;
  String _provinsi = '';
  String _kota = '';
  bool _terdekat = false;
  bool _ratingTertinggi = false;
  double? _lat;
  double? _lng;

  final List<Usaha> _hasil = [];
  List<Promo> _promo = [];
  List<Kutipan> _kutipan = [];
  IsiBeranda _beranda = IsiBeranda.kosong;
  int _hal = 1;
  bool _adaLagi = false;
  bool _memuat = false;
  String? _galat;
  int _nomorPermintaan = 0;

  @override
  void initState() {
    super.initState();
    _gulir.addListener(() {
      if (_gulir.position.pixels > _gulir.position.maxScrollExtent - 300 && _adaLagi && !_memuat) {
        _muat(lanjut: true);
      }
    });
    Api.i.dataAwal().then((d) {
      if (mounted) setState(() => _awal = d);
    }).catchError((_) {});
    _muatPromo();
    _muat();
  }

  Future<void> _muatPromo() async {
    // Quotes & promo hanya pelengkap; pencarian tetap jalan walau gagal dimuat.
    await Future.wait([
      Api.i.promoBerjalan().then((p) {
        if (mounted) setState(() => _promo = p);
      }).catchError((Object _) {}),
      Api.i.kutipan().then((k) {
        if (mounted) setState(() => _kutipan = k);
      }).catchError((Object _) {}),
      Api.i.beranda().then((b) {
        if (mounted) setState(() => _beranda = b);
      }).catchError((Object _) {}),
    ]);
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _q.dispose();
    _gulir.dispose();
    super.dispose();
  }

  Future<void> _muat({bool lanjut = false}) async {
    final nomor = ++_nomorPermintaan;
    setState(() {
      _memuat = true;
      _galat = null;
      if (!lanjut) {
        _hal = 1;
        _hasil.clear();
      }
    });
    try {
      final r = await Api.i.cari(
        q: _q.text.trim(),
        jenis: _jenis,
        kategoriId: _kategori?.id,
        provinsi: _provinsi,
        kota: _kota,
        lat: _lat,
        lng: _lng,
        terdekat: _terdekat,
        ratingTertinggi: _ratingTertinggi,
        hal: lanjut ? _hal + 1 : 1,
      );
      if (!mounted || nomor != _nomorPermintaan) return;
      setState(() {
        if (lanjut) _hal++;
        _hasil.addAll(r.usaha);
        _adaLagi = r.adaLagi;
      });
    } catch (e) {
      if (mounted && nomor == _nomorPermintaan) setState(() => _galat = e.toString());
    } finally {
      if (mounted && nomor == _nomorPermintaan) setState(() => _memuat = false);
    }
  }

  void _ketik(String _) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 500), _muat);
  }


  Future<void> _pilihKategori() async {
    final awal = _awal;
    if (awal == null) return;
    // Kategori utama, masing-masing diikuti subkategorinya (menjorok).
    final daftar = awal.utama(_jenis);
    final hasil = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: const Text('Semua kategori'), onTap: () => Navigator.pop(c, 'semua')),
          for (final k in daftar) ...[
            ListTile(
              title: Text(k.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: awal.subDari(k.id).isEmpty ? null : const Text('Semua subkategori'),
              trailing: _kategori?.id == k.id ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, k),
            ),
            for (final s in awal.subDari(k.id))
              ListTile(
                contentPadding: const EdgeInsets.only(left: 40, right: 16),
                dense: true,
                title: Text(s.nama),
                trailing: _kategori?.id == s.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, s),
              ),
          ],
        ],
      ),
    );
    if (hasil == null) return;
    setState(() => _kategori = hasil is Kategori ? hasil : null);
    _muat();
  }

  Future<void> _pilihWilayah() async {
    final awal = _awal;
    if (awal == null) return;
    final hasil = await pilihWilayah(context, awal, (provinsi: _provinsi, kota: _kota));
    if (hasil == null) return;
    setState(() {
      _provinsi = hasil.provinsi;
      _kota = hasil.kota;
    });
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Produk & Jasa')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: TextField(
              controller: _q,
              onChanged: _ketik,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _muat(),
              decoration: InputDecoration(
                hintText: 'Cari nama usaha, produk, jasa, kecamatan…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _q.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _q.clear();
                          _muat();
                        }),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final j in const [('', 'Semua'), ('produk', 'Produk'), ('jasa', 'Jasa')])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(j.$2),
                      selected: _jenis == j.$1,
                      onSelected: (_) {
                        setState(() => _jenis = j.$1);
                        _muat();
                      },
                    ),
                  ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.category_outlined, size: 18),
                  label: Text(_kategori?.nama ?? 'Kategori'),
                  onPressed: _pilihKategori,
                ),
                const SizedBox(width: 6),
                ActionChip(
                  avatar: const Icon(Icons.location_city, size: 18),
                  label: Text(labelWilayah((provinsi: _provinsi, kota: _kota))),
                  onPressed: _pilihWilayah,
                ),
                const SizedBox(width: 6),
                FilterChip(
                  avatar: const Icon(Icons.star_outline, size: 18),
                  label: const Text('Rating tertinggi'),
                  selected: _ratingTertinggi,
                  onSelected: (v) {
                    setState(() => _ratingTertinggi = v);
                    _muat();
                  },
                ),

              ],
            ),
          ),
          Expanded(child: _isi()),
        ],
      ),
    );
  }

  /// Quotes, promo, deret produk & barang bekas tampil di atas hasil hanya saat belum ada kata kunci/saringan
  /// (tampilan beranda).
  bool get _tampilPromo =>
      (_promo.isNotEmpty || _kutipan.isNotEmpty || _beranda.kuliner.isNotEmpty || _beranda.nonKuliner.isNotEmpty || _beranda.barang.isNotEmpty) &&
      _q.text.trim().isEmpty &&
      _jenis.isEmpty &&
      _kategori == null &&
      _provinsi.isEmpty &&
      _kota.isEmpty &&
      !_terdekat &&
      !_ratingTertinggi;

  Widget _kepala() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PitaKutipan(kutipan: _kutipan),
        PitaPromo(promo: _promo),
        DeretProduk(kelompok: 'kuliner', item: _beranda.kuliner),
        DeretProduk(kelompok: 'non_kuliner', item: _beranda.nonKuliner),
        DeretBarang(barang: _beranda.barang),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: Text('Usaha anggota', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ]);

  Future<void> _segarkanSemua() async {
    await Future.wait([_muatPromo(), _muat()]);
  }

  Widget _isi() {
    Widget? keadaan;
    if (_hasil.isEmpty && _memuat) {
      keadaan = const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    } else if (_hasil.isEmpty && _galat != null) {
      keadaan = PesanKosong(
        ikon: Icons.wifi_off,
        judul: _galat!,
        aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')),
      );
    } else if (_hasil.isEmpty) {
      keadaan = const PesanKosong(
        ikon: Icons.search_off,
        judul: 'Belum ada usaha yang cocok',
        keterangan: 'Coba kata kunci lain atau hapus filter.',
      );
    }
    final atas = _tampilPromo ? 1 : 0;
    if (keadaan != null) {
      return RefreshIndicator(
        onRefresh: _segarkanSemua,
        child: ListView(children: [if (atas == 1) _kepala(), keadaan]),
      );
    }
    return RefreshIndicator(
      onRefresh: _segarkanSemua,
      child: ListView.builder(
        controller: _gulir,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: atas + _hasil.length + (_adaLagi ? 1 : 0),
        itemBuilder: (c, n) {
          if (n < atas) return _kepala();
          final i = n - atas;
          if (i >= _hasil.length) {
            return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
          }
          final u = _hasil[i];
          return KartuUsaha(
            usaha: u,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LayarDetail(id: u.id))),
          );
        },
      ),
    );
  }
}
