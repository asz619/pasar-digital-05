import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'detail.dart';
import 'form_usaha.dart';
import 'katalog.dart';
import 'lowongan_saya.dart';
import 'promo.dart';

class LayarUsahaSaya extends StatefulWidget {
  final VoidCallback onJadiPengusaha;
  const LayarUsahaSaya({super.key, required this.onJadiPengusaha});

  @override
  State<LayarUsahaSaya> createState() => _LayarUsahaSayaState();
}

class _LayarUsahaSayaState extends State<LayarUsahaSaya> {
  Future<List<Usaha>>? _data;
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    if (Api.i.saya?.pengusaha ?? false) _data = Api.i.usahaSaya();
  }

  void _segarkan() => setState(() => _data = Api.i.usahaSaya());

  Future<void> _bukaForm([Usaha? u]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => FormUsaha(usahaId: u?.id)));
    if (ok == true) _segarkan();
  }

  void _bukaKatalog(Usaha u) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => LayarKatalogSaya(usaha: u)));

  Future<void> _jadiPengusaha() async {
    setState(() => _proses = true);
    try {
      final s = Api.i.saya!;
      await Api.i.ubahProfil(nama: s.nama, email: s.email ?? '', peran: 'pengusaha');
      widget.onJadiPengusaha();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  Future<void> _hapus(Usaha u) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus usaha?'),
        content: Text('"${u.namaBrand}" beserta foto dan data perijinannya akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await Api.i.hapusUsaha(u.id);
      _segarkan();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pengusaha = Api.i.saya?.pengusaha ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usaha Saya'),
        actions: [
          if (pengusaha) ...[
            TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LayarPromoSaya())),
              icon: const Icon(Icons.local_offer_outlined),
              label: const Text('Promo'),
            ),
            TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LayarLowonganSaya())),
              icon: const Icon(Icons.work_outline),
              label: const Text('Loker'),
            ),
          ],
        ],
      ),
      floatingActionButton: pengusaha
          ? FloatingActionButton.extended(onPressed: () => _bukaForm(), icon: const Icon(Icons.add_business), label: const Text('Tambah usaha'))
          : null,
      body: !pengusaha
          ? PesanKosong(
              ikon: Icons.storefront_outlined,
              judul: 'Punya usaha produk atau jasa?',
              keterangan: 'Ubah akun Anda menjadi Pengusaha untuk mendaftarkan satu atau beberapa usaha. Setiap usaha akan direview admin sebelum tampil.',
              aksi: FilledButton(onPressed: _proses ? null : _jadiPengusaha, child: const Text('Saya pengusaha')),
            )
          : FutureBuilder<List<Usaha>>(
              future: _data,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (s.hasError) {
                  return PesanKosong(
                    ikon: Icons.wifi_off,
                    judul: s.error.toString(),
                    aksi: OutlinedButton(onPressed: _segarkan, child: const Text('Coba lagi')),
                  );
                }
                final daftar = s.data!;
                if (daftar.isEmpty) {
                  return PesanKosong(
                    ikon: Icons.add_business_outlined,
                    judul: 'Belum ada usaha',
                    keterangan: 'Daftarkan usaha pertama Anda: brand, perijinan, lokasi, dan foto.',
                    aksi: FilledButton(onPressed: () => _bukaForm(), child: const Text('Tambah usaha')),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => _segarkan(),
                  child: ListView(
                    padding: const EdgeInsets.only(top: 6, bottom: 90),
                    children: [
                      for (final u in daftar) ...[
                        KartuUsaha(
                          usaha: u,
                          tampilStatus: true,
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LayarDetail(id: u.id))),
                          ekor: PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'ubah') {
                                _bukaForm(u);
                              } else if (v == 'katalog') {
                                _bukaKatalog(u);
                              } else {
                                _hapus(u);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                              PopupMenuItem(value: 'katalog', child: Text('Katalog produk/jasa')),
                              PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: () => _bukaKatalog(u),
                              icon: const Icon(Icons.restaurant_menu, size: 18),
                              label: const Text('Katalog produk/jasa & harga'),
                            ),
                          ),
                        ),
                        if ((u.status == 'revisi' || u.status == 'ditolak') && (u.catatanReview ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                            child: Card(
                              color: const Color(0xFFFFF8E1),
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                dense: true,
                                leading: const Icon(Icons.feedback_outlined),
                                title: Text(u.catatanReview!),
                                subtitle: Text(u.status == 'revisi' ? 'Ketuk untuk memperbaiki lalu ajukan ulang' : 'Anda bisa memperbaiki dan mengajukan ulang'),
                                onTap: () => _bukaForm(u),
                              ),
                            ),
                          ),
                      ],
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Setiap perubahan data usaha akan direview ulang oleh admin sebelum tampil kembali di pencarian.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
