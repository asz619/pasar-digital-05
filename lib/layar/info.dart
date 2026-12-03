import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../notif.dart';
import '../widget.dart';
import 'barang.dart' show TabBarang;
import 'detail.dart';
import 'instagram.dart';

/// Tab Info: informasi dari Admin (Pengumuman, Vokasi, Umum), lowongan pekerjaan dari pengusaha,
/// dan barang bekas yang dijual sesama anggota.
class LayarInfo extends StatefulWidget {
  /// true saat menu Info sedang dibuka (dipakai untuk menghapus angka notifikasi sub-tab yang sedang dilihat).
  final bool aktif;
  const LayarInfo({super.key, this.aktif = false});

  @override
  State<LayarInfo> createState() => _LayarInfoState();
}

class _LayarInfoState extends State<LayarInfo> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 5, vsync: this);

  @override
  void initState() {
    super.initState();
    _tab.addListener(() {
      if (!_tab.indexIsChanging) _tandai();
    });
    if (widget.aktif) _tandai();
  }

  @override
  void didUpdateWidget(LayarInfo lama) {
    super.didUpdateWidget(lama);
    if (widget.aktif && !lama.aktif) _tandai();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  /// Sub-tab yang sedang terlihat dianggap sudah dibaca.
  void _tandai() {
    if (widget.aktif) Notif.i.sudahLihat(Notif.jenisInfo[_tab.index]);
  }

  Tab _sub(IconData ikon, String teks, String jenis) {
    final n = Notif.i.baru(jenis);
    return Tab(icon: Badge(isLabelVisible: n > 0, label: Text(teksLencana(n)), child: Icon(ikon)), text: teks);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Info, Loker & Barang Bekas'),
        bottom: PreferredSize(
          // Tinggi TabBar ikon+teks (72) + garis penanda (2).
          preferredSize: const Size.fromHeight(kTextAndIconTabHeight + 2),
          child: ListenableBuilder(
            listenable: Notif.i,
            builder: (context, _) => TabBar(controller: _tab, isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
              _sub(Icons.campaign_outlined, 'Pengumuman', 'pengumuman'),
              _sub(Icons.school_outlined, 'Vokasi', 'vokasi'),
              _sub(Icons.storefront_outlined, 'Umum', 'umum'),
              _sub(Icons.work_outline, 'Lowongan', 'lowongan'),
              _sub(Icons.sell_outlined, 'Barang Bekas', 'barang'),
            ]),
          ),
        ),
      ),
      body: TabBarView(controller: _tab, children: const [
        _TabInformasi('pengumuman'),
        _TabInformasi('vokasi'),
        _TabInformasi('umum'),
        _TabLowongan(),
        TabBarang(),
      ]),
    );
  }
}

const Map<String, (IconData, String, String)> _kosongInfo = {
  'pengumuman': (Icons.campaign_outlined, 'Belum ada pengumuman', 'Pengumuman dari pengurus grup akan muncul di sini.'),
  'vokasi': (Icons.school_outlined, 'Belum ada info vokasi', 'Info pelatihan dan sertifikasi (mis. dari BPVP) akan muncul di sini.'),
  'umum': (Icons.storefront_outlined, 'Belum ada info umum', 'Info umum seperti sewa tempat usaha akan muncul di sini.'),
};

String tglInfo(String s) {
  final d = DateTime.tryParse(s);
  if (d == null) return s;
  const bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}

// ================================================================ informasi

class _TabInformasi extends StatefulWidget {
  final String kategori;
  const _TabInformasi(this.kategori);

  @override
  State<_TabInformasi> createState() => _TabInformasiState();
}

class _TabInformasiState extends State<_TabInformasi> with AutomaticKeepAliveClientMixin {
  final List<Informasi> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;

  StreamSubscription<String>? _notif;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _muat();
    // Ada informasi baru dan tab ini dibuka: muat ulang supaya yang baru langsung tampil.
    _notif = Notif.i.muatUlang.listen((j) {
      if (j == widget.kategori && !_memuat) _muat();
    });
  }

  @override
  void dispose() {
    _notif?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool lanjut = false}) async {
    setState(() {
      _memuat = true;
      _galat = null;
      if (!lanjut) {
        _hal = 1;
        _data.clear();
      }
    });
    try {
      final (daftar, adaLagi) = await Api.i.informasi(kategori: widget.kategori, hal: _hal);
      if (!mounted) return;
      setState(() {
        _data.addAll(daftar);
        _adaLagi = adaLagi;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = e.toString());
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(onRefresh: _muat, child: _isi());
  }

  Widget _isi() {
    if (_memuat && _data.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data.isEmpty) {
      return ListView(children: [
        PesanKosong(ikon: Icons.wifi_off, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      final (ikon, judul, ket) = _kosongInfo[widget.kategori] ?? _kosongInfo['pengumuman']!;
      return ListView(children: [PesanKosong(ikon: ikon, judul: judul, keterangan: ket)]);
    }
    final teks = Theme.of(context).textTheme;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: _data.length + (_adaLagi ? 1 : 0),
      itemBuilder: (c, i) {
        if (i == _data.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton(
              onPressed: _memuat
                  ? null
                  : () {
                      _hal++;
                      _muat(lanjut: true);
                    },
              child: const Text('Muat lagi'),
            ),
          );
        }
        final info = _data[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _LayarBacaInfo(info))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (info.gambar != null) GambarJaringan(info.gambar, tinggi: 150, ikon: Icons.campaign_outlined),
              if (info.instagram != null)
                Container(
                  color: const Color(0xFFFCE8F1),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: const Row(children: [
                    Icon(Icons.photo_camera_outlined, color: Color(0xFFC13584)),
                    SizedBox(width: 8),
                    Expanded(child: Text('Postingan Instagram · ketuk untuk melihat', style: TextStyle(color: Color(0xFF8A1F5C)))),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    if (info.disematkan) ...[
                      Icon(Icons.push_pin, size: 16, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 4),
                    ],
                    Expanded(child: Text(info.judul, style: teks.titleMedium)),
                  ]),
                  if (info.isi.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(info.isi, maxLines: 3, overflow: TextOverflow.ellipsis, style: teks.bodyMedium),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '${tglInfo(info.waktu)}${info.kelompok != null ? ' · Kelompok ${info.kelompok}' : ''}',
                    style: teks.bodySmall,
                  ),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _LayarBacaInfo extends StatelessWidget {
  final Informasi info;
  const _LayarBacaInfo(this.info);

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Informasi')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Gambar utuh (tidak dipotong); ketuk untuk layar penuh yang bisa diperbesar.
        if (info.gambar != null)
          GestureDetector(
            onTap: () => bukaGambarPenuh(context, info.gambar!),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 120, maxHeight: 520),
                  child: Container(color: Colors.black12, width: double.infinity, child: GambarPenuh(info.gambar!)),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.zoom_in, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text('Ketuk untuk perbesar', style: TextStyle(color: Colors.white, fontSize: 12)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        const SizedBox(height: 12),
        Text(info.judul, style: teks.headlineSmall),
        const SizedBox(height: 4),
        Text('${tglInfo(info.waktu)}${info.kelompok != null ? ' · Khusus Kelompok ${info.kelompok}' : ''}', style: teks.bodySmall),
        if (info.instagram != null && info.instagramEmbed != null) ...[
          const SizedBox(height: 16),
          EmbedInstagram(embed: info.instagramEmbed!, tautan: info.instagram!),
        ],
        if (info.isi.isNotEmpty) ...[
          const SizedBox(height: 16),
          SelectableText(info.isi, style: teks.bodyLarge),
        ],
      ]),
    );
  }
}

// ================================================================ lowongan

class _TabLowongan extends StatefulWidget {
  const _TabLowongan();

  @override
  State<_TabLowongan> createState() => _TabLowonganState();
}

class _TabLowonganState extends State<_TabLowongan> with AutomaticKeepAliveClientMixin {
  final _q = TextEditingController();
  Timer? _tunda;
  String _tipe = '';
  Wilayah _wilayah = (provinsi: '', kota: '');
  DataAwal? _awal;
  final List<Lowongan> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;
  int _nomor = 0;
  StreamSubscription<String>? _notif;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Api.i.dataAwal().then((d) {
      if (mounted) setState(() => _awal = d);
    }).catchError((Object _) {});
    _muat();
    _notif = Notif.i.muatUlang.listen((j) {
      if (j == 'lowongan') _muat();
    });
  }

  Future<void> _pilihWilayah() async {
    final awal = _awal;
    if (awal == null) return;
    // Jumlah per wilayah di data awal adalah jumlah usaha, bukan lowongan: tidak ditampilkan di sini.
    final hasil = await pilihWilayah(context, awal, _wilayah, tampilJumlah: false);
    if (hasil == null) return;
    setState(() => _wilayah = hasil);
    _muat();
  }

  @override
  void dispose() {
    _notif?.cancel();
    _tunda?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<void> _muat({bool lanjut = false}) async {
    final nomor = ++_nomor;
    setState(() {
      _memuat = true;
      _galat = null;
      if (!lanjut) {
        _hal = 1;
        _data.clear();
      }
    });
    try {
      final (daftar, adaLagi) =
          await Api.i.lowongan(q: _q.text.trim(), tipe: _tipe, provinsi: _wilayah.provinsi, kota: _wilayah.kota, hal: _hal);
      if (!mounted || nomor != _nomor) return;
      setState(() {
        _data.addAll(daftar);
        _adaLagi = adaLagi;
      });
    } catch (e) {
      if (mounted && nomor == _nomor) setState(() => _galat = e.toString());
    } finally {
      if (mounted && nomor == _nomor) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: TextField(
          controller: _q,
          textInputAction: TextInputAction.search,
          onChanged: (_) {
            _tunda?.cancel();
            _tunda = Timer(const Duration(milliseconds: 500), _muat);
          },
          onSubmitted: (_) => _muat(),
          decoration: const InputDecoration(hintText: 'Cari posisi, usaha, kecamatan…', prefixIcon: Icon(Icons.search)),
        ),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                avatar: const Icon(Icons.location_city, size: 18),
                label: Text(labelWilayah(_wilayah)),
                onPressed: _pilihWilayah,
              ),
            ),
            for (final t in [('', 'Semua'), ...labelTipeLoker.entries.map((e) => (e.key, e.value))])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(t.$2),
                  selected: _tipe == t.$1,
                  onSelected: (_) {
                    setState(() => _tipe = t.$1);
                    _muat();
                  },
                ),
              ),
          ],
        ),
      ),
      Expanded(child: RefreshIndicator(onRefresh: _muat, child: _isi())),
    ]);
  }

  Widget _isi() {
    if (_memuat && _data.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data.isEmpty) {
      return ListView(children: [
        PesanKosong(ikon: Icons.wifi_off, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      return ListView(children: const [
        PesanKosong(
          ikon: Icons.work_off_outlined,
          judul: 'Belum ada lowongan',
          keterangan: 'Pengusaha anggota grup bisa memasang lowongan dari menu Usaha Saya → Loker.',
        ),
      ]);
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _data.length + (_adaLagi ? 1 : 0),
      itemBuilder: (c, i) {
        if (i == _data.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton(
              onPressed: _memuat
                  ? null
                  : () {
                      _hal++;
                      _muat(lanjut: true);
                    },
              child: const Text('Muat lagi'),
            ),
          );
        }
        final l = _data[i];
        return KartuLowongan(l: l, onTap: () => tampilLowongan(context, l));
      },
    );
  }
}

/// Kartu satu lowongan (dipakai di tab Lowongan, Loker Saya, dan Verifikasi).
class KartuLowongan extends StatelessWidget {
  final Lowongan l;
  final VoidCallback onTap;
  final Widget? ekor;
  final bool tampilKeadaan;
  const KartuLowongan({super.key, required this.l, required this.onTap, this.ekor, this.tampilKeadaan = false});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final w = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: GambarJaringan(l.logo, lebar: 48, tinggi: 48, ikon: Icons.work_outline)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.posisi, style: teks.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                Text('${l.namaBrand} · ${l.kota}', style: teks.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  _Pil(labelTipeLoker[l.tipe] ?? l.tipe, w.secondaryContainer, w.onSecondaryContainer),
                  if ((l.gaji ?? '').isNotEmpty) _Pil(l.gaji!, w.tertiaryContainer, w.onTertiaryContainer),
                  if (tampilKeadaan)
                    _Pil(labelKeadaanLoker[l.keadaan] ?? l.keadaan,
                        l.keadaan == 'berjalan' ? const Color(0xFFD4F4E2) : const Color(0xFFFFF3CD),
                        l.keadaan == 'berjalan' ? const Color(0xFF0B6E4F) : const Color(0xFF7A5A00)),
                ]),
                const SizedBox(height: 4),
                Text('Lamar sebelum ${tglInfo(l.batas)}', style: teks.labelSmall?.copyWith(color: Colors.red.shade700)),
                if ((l.catatan ?? '').isNotEmpty)
                  Text(l.catatan!, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
              ]),
            ),
            if (ekor != null) ekor!,
          ]),
        ),
      ),
    );
  }
}

class _Pil extends StatelessWidget {
  final String teks;
  final Color latar;
  final Color warna;
  const _Pil(this.teks, this.latar, this.warna);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(10)),
        child: Text(teks, style: TextStyle(fontSize: 12, color: warna, fontWeight: FontWeight.w600)),
      );
}

/// Lembar detail lowongan dengan tombol lamar lewat WhatsApp.
Future<void> tampilLowongan(BuildContext context, Lowongan l, {bool tombol = true}) {
  final teks = Theme.of(context).textTheme;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, gulir) => ListView(
        controller: gulir,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(l.posisi, style: teks.headlineSmall),
          const SizedBox(height: 4),
          Text('${l.namaBrand} · ${[if ((l.kecamatan ?? '').isNotEmpty) l.kecamatan!, l.kota].join(', ')}', style: teks.bodyMedium),
          const SizedBox(height: 8),
          Text('${labelTipeLoker[l.tipe] ?? l.tipe}${(l.gaji ?? '').isNotEmpty ? ' · ${l.gaji}' : ''}', style: teks.titleSmall),
          Text('Lamar sebelum ${tglInfo(l.batas)}', style: teks.bodySmall?.copyWith(color: Colors.red.shade700)),
          const Divider(height: 24),
          SelectableText(l.deskripsi),
          if (tombol) ...[
            const SizedBox(height: 20),
            if ((l.wa ?? '').isNotEmpty)
              FilledButton.icon(
                onPressed: () {
                  Api.i.catatKlikWa('lowongan', l.id);
                  final pesan = 'Halo ${l.namaBrand}, saya melihat lowongan "${l.posisi}" di aplikasi Pasar Digital 05 dan ingin melamar.';
                  launchUrl(Uri.parse('https://wa.me/${l.wa}?text=${Uri.encodeComponent(pesan)}'), mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.chat),
                label: const Text('Lamar lewat WhatsApp'),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => LayarDetail(id: l.usahaId)));
              },
              icon: const Icon(Icons.storefront),
              label: const Text('Lihat usaha'),
            ),
          ],
        ],
      ),
    ),
  );
}

