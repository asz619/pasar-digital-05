import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../widget.dart';
import 'detail.dart';

/// "2026-12-05" -> "5/12/2026"
String tglPendek(String s) {
  final d = DateTime.tryParse(s);
  return d == null ? s : '${d.day}/${d.month}/${d.year}';
}

/// Pita promo berjalan di bagian atas beranda (tab Cari). Tidak tampil bila belum ada promo.
class PitaPromo extends StatelessWidget {
  final List<Promo> promo;
  const PitaPromo({super.key, required this.promo});

  @override
  Widget build(BuildContext context) {
    if (promo.isEmpty) return const SizedBox.shrink();
    final teks = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Row(children: [
          Icon(Icons.local_offer, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 6),
          Text('Promo anggota', style: teks.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        ]),
      ),
      SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: promo.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (c, i) => _KartuPromo(promo[i]),
        ),
      ),
      const SizedBox(height: 4),
    ]);
  }
}

class _KartuPromo extends StatelessWidget {
  final Promo p;
  const _KartuPromo(this.p);

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return SizedBox(
      width: 260,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => tampilPromo(context, p),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GambarJaringan(p.gambar ?? p.logo, lebar: 260, tinggi: 110, ikon: Icons.local_offer_outlined),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              child: Text(p.judul, maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.titleSmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
              child: Text('${p.namaBrand} · ${p.kota}', maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
              child: Text('s.d. ${tglPendek(p.selesai)}', style: teks.labelSmall?.copyWith(color: Colors.red.shade700)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Lembar detail promo, dengan tombol ke halaman usaha.
Future<void> tampilPromo(BuildContext context, Promo p, {bool tombolUsaha = true}) {
  final teks = Theme.of(context).textTheme;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (p.gambar != null)
            ClipRRect(borderRadius: BorderRadius.circular(12), child: GambarJaringan(p.gambar, tinggi: 200, ikon: Icons.local_offer_outlined)),
          const SizedBox(height: 12),
          Text(p.judul, style: teks.titleLarge),
          const SizedBox(height: 4),
          Text('${p.namaBrand} · ${p.kota}', style: teks.bodyMedium),
          const SizedBox(height: 4),
          Text('Berlaku ${tglPendek(p.mulai)} – ${tglPendek(p.selesai)}', style: teks.bodySmall?.copyWith(color: Colors.red.shade700)),
          if (p.deskripsi.isNotEmpty) ...[const SizedBox(height: 12), Text(p.deskripsi)],
          if (tombolUsaha) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(c);
                Navigator.push(context, MaterialPageRoute(builder: (_) => LayarDetail(id: p.usahaId)));
              },
              icon: const Icon(Icons.storefront),
              label: const Text('Lihat usaha'),
            ),
          ],
        ]),
      ),
    ),
  );
}

class LencanaPromo extends StatelessWidget {
  final String keadaan;
  const LencanaPromo(this.keadaan, {super.key});

  @override
  Widget build(BuildContext context) {
    final warna = switch (keadaan) {
      'berjalan' => (const Color(0xFFD4F4E2), const Color(0xFF0B6E4F)),
      'terjadwal' || 'menunggu_usaha' => (const Color(0xFFFFF3CD), const Color(0xFF7A5A00)),
      'diturunkan' => (const Color(0xFFFDE2E1), const Color(0xFFB42318)),
      _ => (const Color(0xFFE5E7EB), const Color(0xFF4B5563)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: warna.$1, borderRadius: BorderRadius.circular(10)),
      child: Text(labelKeadaanPromo[keadaan] ?? keadaan, style: TextStyle(color: warna.$2, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Baris promo untuk daftar milik sendiri / daftar kelompok.
class BarisPromo extends StatelessWidget {
  final Promo p;
  final VoidCallback onTap;
  final Widget? ekor;
  const BarisPromo({super.key, required this.p, required this.onTap, this.ekor});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GambarJaringan(p.gambar ?? p.logo, lebar: 96, tinggi: 96, ikon: Icons.local_offer_outlined),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.judul, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                Text(p.namaBrand, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                Text('${tglPendek(p.mulai)} – ${tglPendek(p.selesai)}', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                LencanaPromo(p.keadaan),
                if ((p.catatan ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(p.catatan!, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
                ],
              ]),
            ),
          ),
          if (ekor != null) ekor!,
        ]),
      ),
    );
  }
}

// ================================================================ promo milik pengusaha

class LayarPromoSaya extends StatefulWidget {
  const LayarPromoSaya({super.key});

  @override
  State<LayarPromoSaya> createState() => _LayarPromoSayaState();
}

class _LayarPromoSayaState extends State<LayarPromoSaya> {
  late Future<List<Promo>> _data = Api.i.promoSaya();

  void _segarkan() => setState(() => _data = Api.i.promoSaya());

  Future<void> _bukaForm([Promo? p]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => FormPromo(promo: p)));
    if (ok == true) _segarkan();
  }

  Future<void> _hapus(Promo p) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus promo?'),
        content: Text('"${p.judul}" akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await Api.i.hapusPromo(p.id);
      _segarkan();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Promo Saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Buat promo'),
      ),
      body: FutureBuilder<List<Promo>>(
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
              ikon: Icons.local_offer_outlined,
              judul: 'Belum ada promo',
              keterangan: 'Promo tampil di beranda semua anggota selama periodenya (maks. 30 hari), asalkan usahanya sudah disetujui.',
              aksi: FilledButton(onPressed: () => _bukaForm(), child: const Text('Buat promo')),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _segarkan(),
            child: ListView(
              padding: const EdgeInsets.only(top: 6, bottom: 90),
              children: [
                for (final p in daftar)
                  BarisPromo(
                    p: p,
                    onTap: () => tampilPromo(context, p),
                    ekor: PopupMenuButton<String>(
                      onSelected: (v) => v == 'ubah' ? _bukaForm(p) : _hapus(p),
                      itemBuilder: (_) => [
                        if (p.keadaan != 'selesai') const PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                        const PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Promo yang tidak pantas bisa diturunkan subadmin kelompok atau Admin.',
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

class FormPromo extends StatefulWidget {
  final Promo? promo;
  const FormPromo({super.key, this.promo});

  @override
  State<FormPromo> createState() => _FormPromoState();
}

class _FormPromoState extends State<FormPromo> {
  final _kunci = GlobalKey<FormState>();
  final _d = FormPromoData();
  late final _judul = TextEditingController(text: widget.promo?.judul ?? '');
  late final _deskripsi = TextEditingController(text: widget.promo?.deskripsi ?? '');
  List<Usaha>? _usaha;
  String? _galat;
  bool _simpan = false;

  @override
  void initState() {
    super.initState();
    final p = widget.promo;
    if (p != null) {
      _d
        ..id = p.id
        ..usahaId = p.usahaId
        ..mulai = DateTime.tryParse(p.mulai)
        ..selesai = DateTime.tryParse(p.selesai);
    } else {
      final h = DateTime.now();
      _d
        ..mulai = DateTime(h.year, h.month, h.day)
        ..selesai = DateTime(h.year, h.month, h.day + 6);
    }
    Api.i.usahaSaya().then((u) {
      if (!mounted) return;
      setState(() {
        _usaha = u;
        if (_d.usahaId == null && u.length == 1) _d.usahaId = u.first.id;
      });
    }).catchError((Object e) {
      if (mounted) setState(() => _galat = e.toString());
    });
  }

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  String _tgl(DateTime? t) => t == null ? '-' : '${t.day}/${t.month}/${t.year}';

  Future<void> _pilihTanggal() async {
    final h = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(h.year, h.month, h.day),
      lastDate: DateTime(h.year + 1, h.month, h.day),
      initialDateRange: _d.mulai != null && _d.selesai != null && !_d.selesai!.isBefore(DateTime(h.year, h.month, h.day))
          ? DateTimeRange(start: _d.mulai!.isBefore(h) ? DateTime(h.year, h.month, h.day) : _d.mulai!, end: _d.selesai!)
          : null,
      helpText: 'Periode promo (maks. 30 hari)',
    );
    if (r == null) return;
    if (r.end.difference(r.start).inDays + 1 > 30) {
      if (mounted) tampilPesan(context, 'Satu promo paling lama 30 hari.');
      return;
    }
    setState(() {
      _d.mulai = r.start;
      _d.selesai = r.end;
    });
  }

  Future<void> _pilihGambar() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
    if (x != null) {
      setState(() {
        _d.gambar = File(x.path);
        _d.hapusGambar = false;
      });
    }
  }

  Future<void> _kirim() async {
    if (!_kunci.currentState!.validate()) return;
    _d
      ..judul = _judul.text.trim()
      ..deskripsi = _deskripsi.text.trim();
    setState(() => _simpan = true);
    try {
      final pesan = await Api.i.simpanPromo(_d);
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _simpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usaha = _usaha;
    final gambarLama = widget.promo?.gambar;
    return Scaffold(
      appBar: AppBar(title: Text(widget.promo == null ? 'Buat promo' : 'Ubah promo')),
      body: _galat != null
          ? PesanKosong(ikon: Icons.wifi_off, judul: _galat!)
          : usaha == null
              ? const Center(child: CircularProgressIndicator())
              : usaha.isEmpty
                  ? const PesanKosong(
                      ikon: Icons.storefront_outlined,
                      judul: 'Daftarkan usaha dulu',
                      keterangan: 'Promo selalu terhubung ke salah satu usaha Anda.',
                    )
                  : Form(
                      key: _kunci,
                      child: ListView(padding: const EdgeInsets.all(16), children: [
                        DropdownButtonFormField<int>(
                          initialValue: usaha.any((u) => u.id == _d.usahaId) ? _d.usahaId : null,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Usaha *'),
                          items: [
                            for (final u in usaha)
                              DropdownMenuItem(
                                value: u.id,
                                child: Text(u.status == 'disetujui' ? u.namaBrand : '${u.namaBrand} (${labelStatus[u.status] ?? u.status})',
                                    overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: (v) => setState(() => _d.usahaId = v),
                          validator: (v) => v == null ? 'Pilih usaha' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _judul,
                          maxLength: 100,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(labelText: 'Judul promo *', hintText: 'mis. Diskon 20% semua snack'),
                          validator: (v) => (v ?? '').trim().length < 3 ? 'Minimal 3 huruf' : null,
                        ),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _deskripsi,
                          minLines: 3,
                          maxLines: 6,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(labelText: 'Keterangan', hintText: 'Syarat, cara klaim, dll.'),
                        ),
                        const SizedBox(height: 4),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.date_range),
                          title: Text('${_tgl(_d.mulai)} – ${_tgl(_d.selesai)}'),
                          subtitle: const Text('Periode promo (maks. 30 hari)'),
                          trailing: const Icon(Icons.edit_calendar_outlined),
                          onTap: _pilihTanggal,
                        ),
                        const SizedBox(height: 8),
                        Text('Gambar / banner (opsional)', style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _pilihGambar,
                          borderRadius: BorderRadius.circular(12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 160,
                              child: _d.gambar != null
                                  ? Image.file(_d.gambar!, fit: BoxFit.cover)
                                  : (gambarLama != null && !_d.hapusGambar)
                                      ? GambarJaringan(gambarLama)
                                      : Container(
                                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                            Icon(Icons.add_photo_alternate_outlined, size: 36),
                                            Text('Pilih gambar'),
                                          ]),
                                        ),
                            ),
                          ),
                        ),
                        if (_d.gambar != null || (gambarLama != null && !_d.hapusGambar))
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => setState(() {
                                _d.gambar = null;
                                _d.hapusGambar = gambarLama != null;
                              }),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Hapus gambar'),
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _simpan ? null : _kirim,
                          child: Text(_simpan ? 'Menyimpan…' : 'Simpan promo'),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Promo langsung tampil di beranda semua anggota selama periodenya bila usahanya sudah disetujui. '
                          'Satu usaha paling banyak 3 promo berjalan/terjadwal.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ]),
                    ),
    );
  }
}
