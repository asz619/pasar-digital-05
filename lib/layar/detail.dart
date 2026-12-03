import 'package:flutter/material.dart';

import '../api.dart';
import '../lokasi.dart';
import '../widget.dart';
import 'katalog.dart';
import 'ulasan.dart';

class LayarDetail extends StatefulWidget {
  final int id;
  const LayarDetail({super.key, required this.id});

  @override
  State<LayarDetail> createState() => _LayarDetailState();
}

class _LayarDetailState extends State<LayarDetail> {
  late Future<Usaha> _data;
  int _fotoKe = 0;

  @override
  void initState() {
    super.initState();
    _data = Api.i.detail(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Usaha>(
        future: _data,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            return Scaffold(
              appBar: AppBar(),
              body: PesanKosong(
                ikon: Icons.error_outline,
                judul: s.error.toString(),
                aksi: OutlinedButton(
                  onPressed: () => setState(() => _data = Api.i.detail(widget.id)),
                  child: const Text('Coba lagi'),
                ),
              ),
            );
          }
          return _isi(s.data!);
        },
      ),
    );
  }

  Widget _isi(Usaha u) {
    final teks = Theme.of(context).textTheme;
    // Sampul: foto produk (bila tidak ada: foto tempat, lalu logo). Foto tempat usaha juga punya bagian sendiri.
    final fotoTempat = u.foto.where((f) => f.jenis == 'tempat').map((f) => f.url).toList();
    final gambar = u.foto.where((f) => f.jenis != 'tempat').map((f) => f.url).toList();
    if (gambar.isEmpty) gambar.addAll(fotoTempat);
    if (gambar.isEmpty && u.logo != null) gambar.add(u.logo!);
    final wilayah = [u.kelurahan, u.kecamatan, u.kota, u.provinsi].where((s) => s != null && s.isNotEmpty).join(', ');

    return Stack(children: [
      CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 260,
          flexibleSpace: FlexibleSpaceBar(
            background: gambar.isEmpty
                ? const GambarJaringan(null)
                : Stack(fit: StackFit.expand, children: [
                    PageView.builder(
                      itemCount: gambar.length,
                      onPageChanged: (i) => setState(() => _fotoKe = i),
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () => _lihatFoto(gambar, i),
                        child: GambarJaringan(gambar[i]),
                      ),
                    ),
                    if (gambar.length > 1)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                          child: Text('${_fotoKe + 1}/${gambar.length}', style: const TextStyle(color: Colors.white)),
                        ),
                      ),
                  ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          sliver: SliverList.list(children: [
            Row(children: [
              if (u.logo != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: GambarJaringan(u.logo, lebar: 56, tinggi: 56)),
                ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u.namaBrand, style: teks.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text(
                    '${labelJenis[u.jenis] ?? u.jenis}${u.kategori != null ? ' · ${u.kategori}' : ''}'
                    '${(u.usulanKategori ?? '').isNotEmpty ? ' (${u.usulanKategori})' : ''}',
                    style: teks.bodyMedium,
                  ),
                  if (u.ulasan != null && u.ulasan!.jumlah > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: LabelRating(rating: u.ulasan!.rata, jumlah: u.ulasan!.jumlah),
                    ),
                ]),
              ),
            ]),
            if (u.status != 'disetujui') ...[
              const SizedBox(height: 12),
              Row(children: [LencanaStatus(u.status)]),
              if ((u.catatanReview ?? '').isNotEmpty)
                Card(
                  color: const Color(0xFFFFF8E1),
                  child: Padding(padding: const EdgeInsets.all(12), child: Text('Catatan admin: ${u.catatanReview}')),
                ),
            ],
            if (u.izin.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final i in u.izin)
                  Chip(
                    avatar: const Icon(Icons.verified_outlined, size: 18, color: Color(0xFF0B6E4F)),
                    label: Text(i.jenis),
                    visualDensity: VisualDensity.compact,
                  ),
              ]),
            ],
            if (u.deskripsi.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Tentang usaha', style: teks.titleMedium),
              const SizedBox(height: 4),
              Text(u.deskripsi, style: teks.bodyMedium),
            ],
            if (u.katalog.isNotEmpty) ...[
              const SizedBox(height: 16),
              BagianKatalog(item: u.katalog, namaBrand: u.namaBrand, jenisUsaha: u.jenis, noWa: u.noWa),
            ],
            if (u.ulasan != null && u.status == 'disetujui') ...[
              const SizedBox(height: 16),
              BagianUlasan(usahaId: u.id, namaBrand: u.namaBrand, ringkasan: u.ulasan!, bolehMenilai: u.bolehMenilai),
            ],
            const SizedBox(height: 16),
            Text('Informasi', style: teks.titleMedium),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined),
              title: Text(u.alamat),
              subtitle: Text(wilayah),
            ),
            // Lokasi peta tidak ditampilkan: pencari memintanya langsung ke pengusaha lewat WhatsApp.
            if (u.adaMaps && (u.noWa ?? '').isNotEmpty)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.map_outlined, color: Color(0xFF0B6E4F)),
                title: const Text('Lokasi tersedia di Google Maps'),
                subtitle: const Text('Ketuk untuk minta lokasinya lewat WhatsApp'),
                trailing: const Icon(Icons.chat_outlined, color: Color(0xFF25D366)),
                onTap: () {
                  Api.i.catatKlikWa('lokasi', u.id);
                  bukaWa(u.noWa!, 'Halo ${u.namaBrand}, saya lihat usaha Anda di aplikasi Pasar Digital 05. Boleh minta lokasi Google Maps-nya?');
                },
              ),
            if ((u.jamBuka ?? '').isNotEmpty)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.schedule), title: Text(u.jamBuka!)),
            if (u.pemilik != null)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.person_outline), title: Text('Pemilik: ${u.pemilik}')),
            if (fotoTempat.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Tempat usaha', style: teks.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: fotoTempat.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _lihatFoto(fotoTempat, i),
                    child: ClipRRect(borderRadius: BorderRadius.circular(10), child: GambarJaringan(fotoTempat[i], lebar: 140, tinggi: 110)),
                  ),
                ),
              ),
            ],
            if (u.izin.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Perijinan yang sudah dimiliki', style: teks.titleMedium),
              for (final i in u.izin)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle_outline, color: Color(0xFF0B6E4F)),
                  title: Text(i.jenis),
                  subtitle: i.berlakuSampai == null ? null : Text('berlaku s/d ${_tgl(i.berlakuSampai!)}'),
                ),
            ],
          ]),
        ),
      ]),
      Positioned(
        left: 16,
        right: 16,
        bottom: 16,
        child: SafeArea(
          child: Row(children: [
            if ((u.noWa ?? '').isNotEmpty) ...[
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: const Color(0xFF25D366)),
                  onPressed: () {
                    Api.i.catatKlikWa('usaha', u.id);
                    bukaWa(u.noWa!, 'Halo ${u.namaBrand}, saya lihat usaha Anda di aplikasi Pasar Digital 05. ');
                  },
                  icon: const Icon(Icons.chat),
                  label: const Text('Chat WhatsApp'),
                ),
              ),
            ],
          ]),
        ),
      ),
    ]);
  }

  String _tgl(String ymd) {
    final p = ymd.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : ymd;
  }

  void _lihatFoto(List<String> gambar, int awal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: PageView.builder(
            controller: PageController(initialPage: awal),
            itemCount: gambar.length,
            itemBuilder: (_, i) => InteractiveViewer(child: Center(child: GambarPenuh(gambar[i]))),
          ),
        ),
      ),
    );
  }
}
