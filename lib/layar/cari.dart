import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../lokasi.dart';
import '../widget.dart';
import 'detail.dart';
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
  String _kota = '';
  bool _terdekat = false;
  double? _lat;
  double? _lng;

  final List<Usaha> _hasil = [];
  List<Promo> _promo = [];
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
    try {
      final p = await Api.i.promoBerjalan();
      if (mounted) setState(() => _promo = p);
    } catch (_) {
      // Promo hanya pelengkap; pencarian tetap jalan walau promo gagal dimuat.
    }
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
        kota: _kota,
        lat: _lat,
        lng: _lng,
        terdekat: _terdekat,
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

  Future<void> _aturTerdekat(bool aktif) async {
    if (!aktif) {
      setState(() => _terdekat = false);
      _muat();
      return;
    }
    try {
      final p = await ambilLokasi();
      setState(() {
        _lat = p.latitude;
        _lng = p.longitude;
        _terdekat = true;
      });
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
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

  Future<void> _pilihKota() async {
    final awal = _awal;
    if (awal == null) return;
    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: const Text('Semua kota'), onTap: () => Navigator.pop(c, '')),
          for (final k in awal.kota)
            ListTile(
              title: Text(k),
              trailing: _kota == k ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, k),
            ),
        ],
      ),
    );
    if (hasil == null) return;
    setState(() => _kota = hasil);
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
                        setState(() {
                          _jenis = j.$1;
                          // Kategori tidak cocok dengan jenis baru -> lepaskan (subkategori ikut jenis induknya).
                          final k = _kategori;
                          if (k != null && _jenis.isNotEmpty && k.jenis != 'keduanya' && k.jenis != _jenis) _kategori = null;
                        });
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
                  label: Text(_kota.isEmpty ? 'Kota' : _kota),
                  onPressed: _pilihKota,
                ),
                const SizedBox(width: 6),
                FilterChip(
                  avatar: const Icon(Icons.near_me_outlined, size: 18),
                  label: const Text('Terdekat'),
                  selected: _terdekat,
                  onSelected: _aturTerdekat,
                ),
              ],
            ),
          ),
          Expanded(child: _isi()),
        ],
      ),
    );
  }

  /// Promo tampil di atas hasil hanya saat belum ada kata kunci/saringan (tampilan beranda).
  bool get _tampilPromo =>
      _promo.isNotEmpty && _q.text.trim().isEmpty && _jenis.isEmpty && _kategori == null && _kota.isEmpty && !_terdekat;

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
        child: ListView(children: [if (atas == 1) PitaPromo(promo: _promo), keadaan]),
      );
    }
    return RefreshIndicator(
      onRefresh: _segarkanSemua,
      child: ListView.builder(
        controller: _gulir,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: atas + _hasil.length + (_adaLagi ? 1 : 0),
        itemBuilder: (c, n) {
          if (n < atas) return PitaPromo(promo: _promo);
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
