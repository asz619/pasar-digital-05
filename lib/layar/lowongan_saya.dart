import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'info.dart';

/// Lowongan kerja milik pengusaha (menu Usaha Saya → Loker).
class LayarLowonganSaya extends StatefulWidget {
  const LayarLowonganSaya({super.key});

  @override
  State<LayarLowonganSaya> createState() => _LayarLowonganSayaState();
}

class _LayarLowonganSayaState extends State<LayarLowonganSaya> {
  late Future<List<Lowongan>> _data = Api.i.lowonganSaya();

  void _segarkan() => setState(() => _data = Api.i.lowonganSaya());

  Future<void> _bukaForm([Lowongan? l]) async {
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => FormLowongan(lowongan: l)));
    if (ok == true) _segarkan();
  }

  Future<void> _hapus(Lowongan l) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus lowongan?'),
        content: Text('"${l.posisi}" akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await Api.i.hapusLowongan(l.id);
      _segarkan();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lowongan Saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(),
        icon: const Icon(Icons.add),
        label: const Text('Pasang lowongan'),
      ),
      body: FutureBuilder<List<Lowongan>>(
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
              ikon: Icons.work_outline,
              judul: 'Belum ada lowongan',
              keterangan: 'Lowongan tampil di tab Info → Lowongan untuk semua anggota sampai tanggal batasnya (maks. 60 hari). Pelamar menghubungi Anda lewat WhatsApp.',
              aksi: FilledButton(onPressed: () => _bukaForm(), child: const Text('Pasang lowongan')),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _segarkan(),
            child: ListView(
              padding: const EdgeInsets.only(top: 6, bottom: 90),
              children: [
                for (final l in daftar)
                  KartuLowongan(
                    l: l,
                    tampilKeadaan: true,
                    onTap: () => tampilLowongan(context, l, tombol: false),
                    ekor: PopupMenuButton<String>(
                      onSelected: (v) => v == 'ubah' ? _bukaForm(l) : _hapus(l),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'ubah', child: Text('Ubah / perpanjang')),
                        PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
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

class FormLowongan extends StatefulWidget {
  final Lowongan? lowongan;
  const FormLowongan({super.key, this.lowongan});

  @override
  State<FormLowongan> createState() => _FormLowonganState();
}

class _FormLowonganState extends State<FormLowongan> {
  final _kunci = GlobalKey<FormState>();
  final _d = FormLowonganData();
  late final _posisi = TextEditingController(text: widget.lowongan?.posisi ?? '');
  late final _gaji = TextEditingController(text: widget.lowongan?.gaji ?? '');
  late final _deskripsi = TextEditingController(text: widget.lowongan?.deskripsi ?? '');
  late final _wa = TextEditingController(text: widget.lowongan?.noWa ?? '');
  List<Usaha>? _usaha;
  String? _galat;
  bool _simpan = false;

  @override
  void initState() {
    super.initState();
    final l = widget.lowongan;
    final h = DateTime.now();
    final batasLama = l != null ? DateTime.tryParse(l.batas) : null;
    _d
      ..id = l?.id
      ..usahaId = l?.usahaId
      ..tipe = l?.tipe ?? 'penuh_waktu'
      // Lowongan yang sudah lewat batas diperpanjang 14 hari bila diubah.
      ..batas = batasLama != null && !batasLama.isBefore(DateTime(h.year, h.month, h.day)) ? batasLama : DateTime(h.year, h.month, h.day + 14);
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
    _posisi.dispose();
    _gaji.dispose();
    _deskripsi.dispose();
    _wa.dispose();
    super.dispose();
  }

  Future<void> _pilihBatas() async {
    final h = DateTime.now();
    final awal = DateTime(h.year, h.month, h.day);
    final t = await showDatePicker(
      context: context,
      firstDate: awal,
      lastDate: awal.add(const Duration(days: 60)),
      initialDate: _d.batas != null && !_d.batas!.isBefore(awal) && !_d.batas!.isAfter(awal.add(const Duration(days: 60))) ? _d.batas! : awal,
      helpText: 'Lowongan dibuka sampai',
    );
    if (t != null) setState(() => _d.batas = t);
  }

  Future<void> _kirim() async {
    if (!_kunci.currentState!.validate()) return;
    _d
      ..posisi = _posisi.text.trim()
      ..gaji = _gaji.text.trim()
      ..deskripsi = _deskripsi.text.trim()
      ..noWa = _wa.text.trim();
    setState(() => _simpan = true);
    try {
      final pesan = await Api.i.simpanLowongan(_d);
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
    final b = _d.batas;
    return Scaffold(
      appBar: AppBar(title: Text(widget.lowongan == null ? 'Pasang lowongan' : 'Ubah lowongan')),
      body: _galat != null
          ? PesanKosong(ikon: Icons.wifi_off, judul: _galat!)
          : usaha == null
              ? const Center(child: CircularProgressIndicator())
              : usaha.isEmpty
                  ? const PesanKosong(
                      ikon: Icons.storefront_outlined,
                      judul: 'Daftarkan usaha dulu',
                      keterangan: 'Lowongan selalu terhubung ke salah satu usaha Anda.',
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
                          controller: _posisi,
                          maxLength: 100,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(labelText: 'Posisi / pekerjaan *', hintText: 'mis. Karyawan toko, Kurir, Tukang jahit'),
                          validator: (v) => (v ?? '').trim().length < 3 ? 'Minimal 3 huruf' : null,
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: _d.tipe,
                          decoration: const InputDecoration(labelText: 'Tipe pekerjaan *'),
                          items: [for (final e in labelTipeLoker.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                          onChanged: (v) => setState(() => _d.tipe = v ?? 'penuh_waktu'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _gaji,
                          maxLength: 80,
                          decoration: const InputDecoration(labelText: 'Gaji (opsional)', hintText: 'mis. Rp1,5–2 jt/bulan, Rp80rb/hari, nego'),
                        ),
                        TextFormField(
                          controller: _deskripsi,
                          minLines: 5,
                          maxLines: 12,
                          maxLength: 3000,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Tugas & syarat *',
                            hintText: 'Tugas, jam kerja, syarat (usia, pengalaman, domisili), cara melamar…',
                            alignLabelWithHint: true,
                          ),
                          validator: (v) => (v ?? '').trim().length < 10 ? 'Minimal 10 huruf' : null,
                        ),
                        TextFormField(
                          controller: _wa,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Nomor WhatsApp lamaran (opsional)',
                            helperText: 'Kosongkan untuk memakai WA usaha / nomor HP Anda.',
                          ),
                        ),
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_busy_outlined),
                          title: Text(b == null ? '-' : 'Dibuka sampai ${b.day}/${b.month}/${b.year}'),
                          subtitle: const Text('Maks. 60 hari dari hari ini'),
                          trailing: const Icon(Icons.edit_calendar_outlined),
                          onTap: _pilihBatas,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _simpan ? null : _kirim, child: Text(_simpan ? 'Menyimpan…' : 'Simpan lowongan')),
                        const SizedBox(height: 8),
                        const Text(
                          'Lowongan langsung tampil untuk semua anggota bila usahanya sudah disetujui. '
                          'Satu usaha paling banyak 5 lowongan yang dibuka. Lowongan yang tidak pantas bisa diturunkan subadmin.',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ]),
                    ),
    );
  }
}
