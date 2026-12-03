import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../notif.dart';
import '../widget.dart';
import 'barang.dart' show TabBarang, tampilBarang;
import 'detail.dart';
import 'katalog.dart' show LencanaStok;

// Beranda: deret produk Kuliner / Non-kuliner & barang bekas (masing-masing 5 item, bergilir tiap 2 jam),
// diakhiri kartu "Selengkapnya" yang membuka daftar lengkap produk katalog / barang bekas.

void _bukaUsaha(BuildContext context, ItemKatalog k) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => LayarDetail(id: k.usahaId)));

/// Judul deret di beranda dengan tombol "Selengkapnya".
class _JudulDeret extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String? keterangan;
  final VoidCallback onLihatSemua;
  const _JudulDeret({required this.ikon, required this.judul, this.keterangan, required this.onLihatSemua});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 2),
      child: Row(children: [
        Icon(ikon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(judul, style: teks.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (keterangan != null) Text(keterangan!, style: teks.labelSmall?.copyWith(color: Colors.black54)),
          ]),
        ),
        TextButton(onPressed: onLihatSemua, child: const Text('Selengkapnya')),
      ]),
    );
  }
}

/// Kartu kecil (geser ke samping) untuk satu produk / barang.
class _KartuKecil extends StatelessWidget {
  final String? gambar;
  final IconData ikon;
  final String judul;
  final String harga;
  final String bawah;
  final VoidCallback onTap;
  const _KartuKecil({this.gambar, required this.ikon, required this.judul, required this.harga, required this.bawah, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return SizedBox(
      width: 150,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GambarJaringan(gambar, lebar: 150, tinggi: 105, ikon: ikon),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
              child: Text(judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
            ),
            if (harga.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
                child: Text(harga, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: teks.labelMedium?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
              child: Text(bawah, maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.labelSmall?.copyWith(color: Colors.black54)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Kartu terakhir di deret: buka daftar lengkap.
class _KartuSelengkapnya extends StatelessWidget {
  final VoidCallback onTap;
  const _KartuSelengkapnya({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 110,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: warna.withValues(alpha: 0.06),
        child: InkWell(
          onTap: onTap,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            CircleAvatar(radius: 20, backgroundColor: warna, child: const Icon(Icons.arrow_forward, color: Colors.white)),
            const SizedBox(height: 8),
            Text('Selengkapnya', style: TextStyle(color: warna, fontWeight: FontWeight.bold)),
          ]),
        ),
      ),
    );
  }
}

Widget _deretGeser(List<Widget> kartu) => SizedBox(
      height: 205,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        itemCount: kartu.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => kartu[i],
      ),
    );

/// Deret produk katalog di beranda (Kuliner / Non-kuliner).
class DeretProduk extends StatelessWidget {
  final String kelompok; // kuliner | non_kuliner
  final List<ItemKatalog> item;
  const DeretProduk({super.key, required this.kelompok, required this.item});

  @override
  Widget build(BuildContext context) {
    if (item.isEmpty) return const SizedBox.shrink();
    final kuliner = kelompok == 'kuliner';
    void lengkap() => Navigator.push(context, MaterialPageRoute(builder: (_) => LayarSemuaProduk(kelompokAwal: kelompok)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _JudulDeret(
        ikon: kuliner ? Icons.restaurant : Icons.shopping_bag_outlined,
        judul: kuliner ? 'Kuliner anggota' : 'Produk & jasa non-kuliner',
        keterangan: 'Bergantian tiap 2 jam',
        onLihatSemua: lengkap,
      ),
      _deretGeser([
        for (final k in item)
          _KartuKecil(
            gambar: k.foto.isNotEmpty ? k.foto.first.url : null,
            ikon: kuliner ? Icons.restaurant_menu : Icons.inventory_2_outlined,
            judul: k.nama,
            harga: k.teksHarga,
            bawah: [k.namaBrand, if (k.kota.isNotEmpty) k.kota].join(' · '),
            onTap: () => _bukaUsaha(context, k),
          ),
        _KartuSelengkapnya(onTap: lengkap),
      ]),
    ]);
  }
}

/// Deret barang bekas di beranda (5 barang, bergilir tiap 2 jam).
class DeretBarang extends StatelessWidget {
  final List<BarangBekas> barang;
  const DeretBarang({super.key, required this.barang});

  @override
  Widget build(BuildContext context) {
    if (barang.isEmpty) return const SizedBox.shrink();
    void lengkap() => Navigator.push(context, MaterialPageRoute(builder: (_) => const LayarSemuaBarang()));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _JudulDeret(
        ikon: Icons.sell_outlined,
        judul: 'Barang bekas anggota',
        keterangan: 'Bergantian tiap 2 jam',
        onLihatSemua: lengkap,
      ),
      _deretGeser([
        for (final b in barang)
          _KartuKecil(
            gambar: b.gambar,
            ikon: Icons.sell_outlined,
            judul: b.judul,
            harga: b.teksHarga,
            bawah: b.kota,
            onTap: () => tampilBarang(context, b),
          ),
        _KartuSelengkapnya(onTap: lengkap),
      ]),
    ]);
  }
}

/// "Selengkapnya" barang bekas: isi tab Info → Barang Bekas dalam layar sendiri.
class LayarSemuaBarang extends StatelessWidget {
  const LayarSemuaBarang({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Barang Bekas')), body: const TabBarang());
}

// ================================================================ semua produk katalog

class LayarSemuaProduk extends StatefulWidget {
  final String kelompokAwal; // '' | kuliner | non_kuliner
  const LayarSemuaProduk({super.key, this.kelompokAwal = ''});

  @override
  State<LayarSemuaProduk> createState() => _LayarSemuaProdukState();
}

class _LayarSemuaProdukState extends State<LayarSemuaProduk> {
  final _q = TextEditingController();
  final _gulir = ScrollController();
  Timer? _tunda;
  late String _kelompok = widget.kelompokAwal;
  final List<ItemKatalog> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;
  int _nomor = 0;

  @override
  void initState() {
    super.initState();
    // Daftar produk dibuka: angka produk baru di menu Cari hilang.
    Notif.i.sudahLihat('produk');
    _gulir.addListener(() {
      if (_gulir.position.pixels > _gulir.position.maxScrollExtent - 300 && _adaLagi && !_memuat) _muat(lanjut: true);
    });
    _muat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _q.dispose();
    _gulir.dispose();
    super.dispose();
  }

  Future<void> _muat({bool lanjut = false}) async {
    final nomor = ++_nomor;
    final hal = lanjut ? _hal + 1 : 1;
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final (daftar, adaLagi) = await Api.i.produk(kelompok: _kelompok, q: _q.text.trim(), hal: hal);
      if (!mounted || nomor != _nomor) return;
      setState(() {
        if (!lanjut) _data.clear();
        _data.addAll(daftar);
        _hal = hal;
        _adaLagi = adaLagi;
      });
    } catch (e) {
      if (mounted && nomor == _nomor) setState(() => _galat = e.toString());
    } finally {
      if (mounted && nomor == _nomor) setState(() => _memuat = false);
    }
  }

  void _ketik(String _) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 400), _muat);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(switch (_kelompok) {
        'kuliner' => 'Semua kuliner',
        'non_kuliner' => 'Semua produk non-kuliner',
        _ => 'Semua produk & jasa',
      })),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: TextField(
            controller: _q,
            onChanged: _ketik,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _muat(),
            decoration: InputDecoration(
              hintText: 'Cari menu, produk, jasa, nama usaha…',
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
              for (final j in const [('kuliner', 'Kuliner'), ('non_kuliner', 'Non-kuliner'), ('', 'Semua')])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(j.$2),
                    selected: _kelompok == j.$1,
                    onSelected: (_) {
                      setState(() => _kelompok = j.$1);
                      _muat();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _isi()),
      ]),
    );
  }

  Widget _isi() {
    if (_data.isEmpty && _memuat) return const Center(child: CircularProgressIndicator());
    if (_data.isEmpty && _galat != null) {
      return PesanKosong(ikon: Icons.wifi_off, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')));
    }
    if (_data.isEmpty) {
      return const PesanKosong(ikon: Icons.search_off, judul: 'Belum ada produk yang cocok', keterangan: 'Coba kata kunci lain.');
    }
    final teks = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView.builder(
        controller: _gulir,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: _data.length + (_adaLagi ? 1 : 0),
        itemBuilder: (c, i) {
          if (i >= _data.length) {
            return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
          }
          final k = _data[i];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _bukaUsaha(context, k),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                GambarJaringan(k.foto.isNotEmpty ? k.foto.first.url : null, lebar: 96, tinggi: 96, ikon: Icons.inventory_2_outlined),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(k.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: teks.titleSmall),
                      if (k.teksHarga.isNotEmpty)
                        Text(k.teksHarga, style: teks.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                      Text([k.namaBrand, if (k.kecamatan.isNotEmpty) k.kecamatan, if (k.kota.isNotEmpty) k.kota].join(' · '),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
                      if (k.stok != 'tersedia') Padding(padding: const EdgeInsets.only(top: 4), child: LencanaStok(k.stok)),
                    ]),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}
