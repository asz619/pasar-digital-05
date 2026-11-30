import 'package:flutter/material.dart';

import '../api.dart';
import '../lokasi.dart';
import '../widget.dart';
import 'barang.dart' show TabBarangKelompok;
import 'katalog.dart';
import 'verifikasi_tambahan.dart';

/// Menu khusus subadmin: verifikasi pendaftar & usaha, awasi promo, urus anggota, dan log perubahan
/// — semuanya hanya untuk kelompoknya sendiri.
class LayarVerifikasi extends StatelessWidget {
  const LayarVerifikasi({super.key});

  @override
  Widget build(BuildContext context) {
    final kelompok = Api.i.saya?.kelompok ?? 0;
    return DefaultTabController(
      length: 8,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Verifikasi · Kelompok $kelompok'),
          bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            Tab(text: 'Pendaftar'),
            Tab(text: 'Usaha'),
            Tab(text: 'Promo'),
            Tab(text: 'Katalog'),
            Tab(text: 'Loker'),
            Tab(text: 'Barang'),
            Tab(text: 'Anggota'),
            Tab(text: 'Log'),
          ]),
        ),
        body: const TabBarView(children: [TabPendaftar(), _TabUsaha(), TabPromoKelompok(), TabKatalogKelompok(), TabLowonganKelompok(), TabBarangKelompok(), _TabAnggota(), _TabLog()]),
      ),
    );
  }
}

String tglJam(String s) {
  // "2026-11-27 14:05:00" -> "27/11/26 14:05"
  final d = DateTime.tryParse(s);
  if (d == null) return s;
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(d.day)}/${dua(d.month)}/${dua(d.year % 100)} ${dua(d.hour)}:${dua(d.minute)}';
}

// ================================================================ usaha

class _TabUsaha extends StatefulWidget {
  const _TabUsaha();

  @override
  State<_TabUsaha> createState() => _TabUsahaState();
}

class _TabUsahaState extends State<_TabUsaha> with AutomaticKeepAliveClientMixin {
  static const _pilihan = ['menunggu', 'revisi', 'disetujui', 'ditolak', 'nonaktif', ''];
  String _status = 'menunggu';
  Map<String, int> _jumlah = {};
  final List<Usaha> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _muat();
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
      final hasil = await Api.i.daftarVerifikasi(status: _status, hal: _hal);
      if (!lanjut) _jumlah = await Api.i.ringkasanVerifikasi();
      if (!mounted) return;
      setState(() {
        _data.addAll(hasil.usaha);
        _adaLagi = hasil.adaLagi;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = e.toString());
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  String _label(String s) {
    if (s.isEmpty) return 'Semua';
    final n = _jumlah[s];
    return '${labelStatus[s] ?? s}${n != null ? ' ($n)' : ''}';
  }

  Future<void> _buka(Usaha u) async {
    final berubah = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => LayarReview(id: u.id)));
    if (berubah == true) _muat();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          children: [
            for (final s in _pilihan)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(_label(s)),
                  selected: _status == s,
                  onSelected: (_) {
                    _status = s;
                    _muat();
                  },
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _muat,
          child: _isi(),
        ),
      ),
    ]);
  }

  Widget _isi() {
    if (_memuat && _data.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data.isEmpty) {
      return ListView(children: [
        PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      return ListView(children: [
        PesanKosong(
          ikon: Icons.task_alt,
          judul: _status == 'menunggu' ? 'Tidak ada usaha yang menunggu verifikasi' : 'Tidak ada data',
          keterangan: 'Usaha baru dari anggota kelompok Anda akan muncul di sini.',
        ),
      ]);
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _data.length + (_adaLagi ? 1 : 0),
      itemBuilder: (_, i) {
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
        final u = _data[i];
        return KartuUsaha(
          usaha: u,
          tampilStatus: true,
          onTap: () => _buka(u),
          ekor: Padding(
            padding: const EdgeInsets.fromLTRB(0, 10, 10, 0),
            child: u.milikSendiri
                ? const Tooltip(message: 'Usaha Anda sendiri', child: Icon(Icons.person, size: 18))
                : const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }
}

/// Detail usaha untuk diverifikasi subadmin.
class LayarReview extends StatefulWidget {
  final int id;
  const LayarReview({super.key, required this.id});

  @override
  State<LayarReview> createState() => _LayarReviewState();
}

class _LayarReviewState extends State<LayarReview> {
  late Future<DetailVerifikasi> _data;
  final _catatan = TextEditingController();
  bool _proses = false;
  bool _berubah = false;

  @override
  void initState() {
    super.initState();
    _data = Api.i.detailVerifikasi(widget.id);
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _putuskan(String aksi) async {
    final catatan = _catatan.text.trim();
    if ((aksi == 'revisi' || aksi == 'tolak') && catatan.isEmpty) {
      tampilPesan(context, 'Tulis catatan agar pemilik tahu apa yang harus diperbaiki.');
      return;
    }
    if (aksi == 'nonaktif' || aksi == 'tolak') {
      final yakin = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(aksi == 'tolak' ? 'Tolak usaha ini?' : 'Turunkan usaha ini?'),
          content: Text(aksi == 'tolak'
              ? 'Usaha tidak akan tampil di pencarian.'
              : 'Usaha akan hilang dari pencarian sampai disetujui lagi.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
          ],
        ),
      );
      if (yakin != true) return;
    }
    setState(() => _proses = true);
    try {
      final pesan = await Api.i.reviewUsaha(widget.id, aksi, catatan);
      if (!mounted) return;
      tampilPesan(context, pesan);
      _berubah = true;
      _catatan.clear();
      setState(() => _data = Api.i.detailVerifikasi(widget.id));
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  /// Pilih kategori baru dari daftar (kategori utama diikuti subkategorinya), lalu simpan.
  Future<void> _gantiKategori(Usaha u) async {
    DataAwal awal;
    try {
      awal = await Api.i.dataAwal();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
      return;
    }
    if (!mounted) return;
    final pilih = await showModalBottomSheet<Kategori>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, gulir) => ListView(controller: gulir, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Pilih kategori yang sesuai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          for (final k in awal.utama(u.jenis)) ...[
            ListTile(
              title: Text(k.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: u.kategoriId == k.id ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(c, k),
            ),
            for (final s in awal.subDari(k.id))
              ListTile(
                contentPadding: const EdgeInsets.only(left: 40, right: 16),
                dense: true,
                title: Text(s.nama),
                trailing: u.kategoriId == s.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(c, s),
              ),
          ],
        ]),
      ),
    );
    if (pilih == null || !mounted) return;
    final induk = pilih.indukId == null ? null : awal.cari(pilih.indukId);
    final nama = induk == null ? pilih.nama : '${induk.nama} › ${pilih.nama}';
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ganti kategori?'),
        content: Text('Kategori "${u.namaBrand}" diubah menjadi $nama. Perubahan tercatat di riwayat usaha.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ganti')),
        ],
      ),
    );
    if (yakin != true) return;
    setState(() => _proses = true);
    try {
      final pesan = await Api.i.ubahKategoriUsaha(widget.id, pilih.id);
      if (!mounted) return;
      tampilPesan(context, pesan);
      _berubah = true;
      setState(() => _data = Api.i.detailVerifikasi(widget.id));
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) Navigator.pop(context, _berubah);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Verifikasi usaha')),
        body: FutureBuilder<DetailVerifikasi>(
          future: _data,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) {
              return PesanKosong(
                ikon: Icons.error_outline,
                judul: s.error.toString(),
                aksi: OutlinedButton(
                  onPressed: () => setState(() => _data = Api.i.detailVerifikasi(widget.id)),
                  child: const Text('Coba lagi'),
                ),
              );
            }
            return _isi(s.data!);
          },
        ),
      ),
    );
  }

  Widget _isi(DetailVerifikasi d) {
    final u = d.usaha;
    final teks = Theme.of(context).textTheme;
    final wilayah = [u.kelurahan, u.kecamatan, u.kota, u.provinsi].where((s) => s != null && s.isNotEmpty).join(', ');
    // Urutan: logo, foto produk, foto tempat usaha (server sudah mengurutkan produk lalu tempat).
    final gambar = [if (u.logo != null) u.logo!, ...u.foto.map((f) => f.url)];
    final jmlTempat = u.foto.where((f) => f.jenis == 'tempat').length;

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Expanded(child: Text(u.namaBrand, style: teks.headlineSmall?.copyWith(fontWeight: FontWeight.bold))),
        LencanaStatus(u.status),
      ]),
      Row(children: [
        Expanded(
          child: Text('${labelJenis[u.jenis] ?? u.jenis} · ${u.kategori ?? 'Lainnya'}'
              '${(u.usulanKategori ?? '').isNotEmpty ? ' (usulan: ${u.usulanKategori})' : ''}', style: teks.bodyMedium),
        ),
        if (!d.milikSendiri)
          TextButton.icon(
            onPressed: _proses ? null : () => _gantiKategori(u),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Ganti kategori'),
          ),
      ]),
      if (gambar.isNotEmpty) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 110,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: gambar.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => bukaTautan(gambar[i]),
              child: ClipRRect(borderRadius: BorderRadius.circular(10), child: GambarJaringan(gambar[i], lebar: 110, tinggi: 110)),
            ),
          ),
        ),
      ],
      if (gambar.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${u.logo != null ? 'Logo · ' : 'Belum ada logo · '}${u.foto.length - jmlTempat} foto produk · $jmlTempat foto tempat usaha',
            style: teks.bodySmall,
          ),
        ),
      if (u.deskripsi.isNotEmpty) ...[const SizedBox(height: 12), Text(u.deskripsi)],
      const Divider(height: 28),
      Text('Pemilik', style: teks.titleMedium),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.person_outline),
        title: Text(u.pemilik ?? '-'),
        subtitle: Text(d.noHpPemilik ?? ''),
        trailing: d.noHpPemilik == null
            ? null
            : IconButton(
                icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                tooltip: 'Chat pemilik',
                onPressed: () => bukaWa(d.noHpPemilik!, 'Halo ${u.pemilik}, saya subadmin Pasar Digital 05 tentang usaha "${u.namaBrand}". '),
              ),
      ),
      if ((u.noWa ?? '').isNotEmpty)
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.storefront_outlined), title: Text('WA usaha: ${u.noWa}')),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.place_outlined),
        title: Text(u.alamat),
        subtitle: Text('$wilayah\nLokasi di Google Maps: ${u.adaMaps ? 'ada' : 'tidak ada'}'),
      ),
      if ((u.jamBuka ?? '').isNotEmpty)
        ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.schedule), title: Text(u.jamBuka!)),
      const Divider(height: 28),
      Text('Perijinan', style: teks.titleMedium),
      if (u.izin.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Pemilik belum menandai izin apa pun (belum punya).')),
      for (final i in u.izin)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline, color: Color(0xFF0B6E4F)),
          title: Text('${i.jenis} · sudah'),
          // Nomor & dokumen hanya ada pada data lama.
          subtitle: i.nomor.isEmpty ? null : Text(['No. ${i.nomor}', if (i.berlakuSampai != null) 's/d ${i.berlakuSampai}'].join(' · ')),
          trailing: i.dokumenUrl == null ? null : TextButton(onPressed: () => bukaTautan(i.dokumenUrl!), child: const Text('Lihat dokumen')),
        ),
      const Divider(height: 28),
      Text('Keputusan', style: teks.titleMedium),
      const SizedBox(height: 8),
      if (d.milikSendiri)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(12),
            child: Text('Ini usaha Anda sendiri. Verifikasinya dilakukan subadmin lain di kelompok ini atau Admin.'),
          ),
        )
      else ...[
        if ((u.catatanReview ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Catatan terakhir: ${u.catatanReview}', style: teks.bodySmall)),
        TextField(
          controller: _catatan,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Catatan untuk pemilik',
            helperText: 'Wajib bila minta revisi atau menolak',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: _proses ? null : () => _putuskan('setujui'),
            icon: const Icon(Icons.check),
            label: const Text('Setujui'),
          ),
          OutlinedButton.icon(
            onPressed: _proses ? null : () => _putuskan('revisi'),
            icon: const Icon(Icons.replay),
            label: const Text('Minta revisi'),
          ),
          OutlinedButton.icon(
            onPressed: _proses ? null : () => _putuskan('tolak'),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB42318)),
            icon: const Icon(Icons.close),
            label: const Text('Tolak'),
          ),
          if (u.status == 'disetujui')
            OutlinedButton.icon(
              onPressed: _proses ? null : () => _putuskan('nonaktif'),
              icon: const Icon(Icons.visibility_off_outlined),
              label: const Text('Nonaktifkan'),
            ),
        ]),
      ],
      const Divider(height: 28),
      Text('Riwayat', style: teks.titleMedium),
      for (final r in d.riwayat)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: LencanaStatus(r.status),
          title: Text(r.oleh),
          subtitle: Text([tglJam(r.waktu), if ((r.catatan ?? '').isNotEmpty) r.catatan!].join('\n')),
        ),
      const SizedBox(height: 24),
    ]);
  }
}

// ================================================================ anggota

class _TabAnggota extends StatefulWidget {
  const _TabAnggota();

  @override
  State<_TabAnggota> createState() => _TabAnggotaState();
}

class _TabAnggotaState extends State<_TabAnggota> with AutomaticKeepAliveClientMixin {
  final _cari = TextEditingController();
  final List<Anggota> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cari.dispose();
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
      final (daftar, adaLagi) = await Api.i.anggotaKelompok(q: _cari.text.trim(), hal: _hal);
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

  Future<void> _ubah(int i) async {
    final a = _data[i];
    if (a.id == Api.i.saya?.id) {
      tampilPesan(context, 'Ubah data Anda sendiri lewat menu Akun.');
      return;
    }
    if (a.subadmin) {
      tampilPesan(context, 'Data sesama subadmin hanya bisa diubah Admin.');
      return;
    }
    final baru = await showModalBottomSheet<Anggota>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormAnggota(anggota: a),
    );
    if (baru != null && mounted) setState(() => _data[i] = baru);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _cari,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _muat(),
          decoration: InputDecoration(
            hintText: 'Cari nama / no. HP / email',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            isDense: true,
            suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _muat),
          ),
        ),
      ),
      Expanded(child: RefreshIndicator(onRefresh: _muat, child: _isi())),
    ]);
  }

  Widget _isi() {
    if (_memuat && _data.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data.isEmpty) {
      return ListView(children: [
        PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      return ListView(children: const [PesanKosong(ikon: Icons.groups_outlined, judul: 'Belum ada anggota')]);
    }
    return ListView.builder(
      itemCount: _data.length + (_adaLagi ? 1 : 0),
      itemBuilder: (_, i) {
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
        final a = _data[i];
        final info = [
          a.noHp,
          a.pengusaha ? 'Pengusaha · ${a.jmlUsaha} usaha' : 'Umum',
          if (a.subadmin) 'Subadmin',
          if (!a.aktif) 'NONAKTIF',
          if (!a.disetujui) a.statusDaftar == 'ditolak' ? 'PENDAFTARAN DITOLAK' : 'BELUM DIVERIFIKASI',
        ].join(' · ');
        return ListTile(
          leading: CircleAvatar(child: Text(a.nama.isNotEmpty ? a.nama[0].toUpperCase() : '?')),
          title: Text(a.nama, style: TextStyle(decoration: a.aktif ? null : TextDecoration.lineThrough)),
          subtitle: Text(info),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _ubah(i),
        );
      },
    );
  }
}

class _FormAnggota extends StatefulWidget {
  final Anggota anggota;
  const _FormAnggota({required this.anggota});

  @override
  State<_FormAnggota> createState() => _FormAnggotaState();
}

class _FormAnggotaState extends State<_FormAnggota> {
  late final _nama = TextEditingController(text: widget.anggota.nama);
  late final _email = TextEditingController(text: widget.anggota.email ?? '');
  final _pass = TextEditingController();
  late String _peran = widget.anggota.peran;
  late bool _aktif = widget.anggota.aktif;
  bool _proses = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_nama.text.trim().length < 3) {
      tampilPesan(context, 'Nama minimal 3 huruf.');
      return;
    }
    if (_pass.text.isNotEmpty && _pass.text.length < 6) {
      tampilPesan(context, 'Password baru minimal 6 karakter.');
      return;
    }
    setState(() => _proses = true);
    try {
      final (baru, pesan) = await Api.i.ubahAnggotaKelompok(
        widget.anggota.id,
        nama: _nama.text.trim(),
        email: _email.text.trim(),
        peran: _peran,
        aktif: _aktif,
        passwordBaru: _pass.text,
      );
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, baru);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Ubah anggota', style: Theme.of(context).textTheme.titleLarge),
          Text('${widget.anggota.noHp} · perubahan tercatat di log', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          TextField(controller: _nama, decoration: const InputDecoration(labelText: 'Nama')),
          const SizedBox(height: 12),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (opsional)')),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'umum', label: Text('Umum')),
              ButtonSegment(value: 'pengusaha', label: Text('Pengusaha')),
            ],
            selected: {_peran},
            onSelectionChanged: (s) => setState(() => _peran = s.first),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Akun aktif'),
            subtitle: const Text('Bila dimatikan, anggota langsung keluar dan usahanya tidak tampil'),
            value: _aktif,
            onChanged: (v) => setState(() => _aktif = v),
          ),
          TextField(
            controller: _pass,
            decoration: const InputDecoration(labelText: 'Reset password (opsional)', helperText: 'Kosongkan bila tidak direset. Minimal 6 karakter.'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _proses ? null : _simpan,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _proses ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Simpan'),
          ),
        ]),
      ),
    );
  }
}

// ================================================================ log

class _TabLog extends StatefulWidget {
  const _TabLog();

  @override
  State<_TabLog> createState() => _TabLogState();
}

class _TabLogState extends State<_TabLog> {
  final List<LogAnggota> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;

  @override
  void initState() {
    super.initState();
    _muat();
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
      final (daftar, adaLagi) = await Api.i.logKelompok(hal: _hal);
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
    Widget isi;
    if (_memuat && _data.isEmpty) {
      isi = const Center(child: CircularProgressIndicator());
    } else if (_galat != null && _data.isEmpty) {
      isi = ListView(children: [
        PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    } else if (_data.isEmpty) {
      isi = ListView(children: const [
        PesanKosong(ikon: Icons.history, judul: 'Belum ada perubahan', keterangan: 'Setiap perubahan data anggota kelompok ini tercatat di sini.'),
      ]);
    } else {
      isi = ListView.builder(
        itemCount: _data.length + (_adaLagi ? 1 : 0),
        itemBuilder: (_, i) {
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
          return ListTile(
            leading: const Icon(Icons.history),
            title: Text(l.anggota),
            subtitle: Text('${l.perubahan}\noleh ${l.oleh} · ${tglJam(l.waktu)}'),
            isThreeLine: true,
          );
        },
      );
    }
    return RefreshIndicator(onRefresh: _muat, child: isi);
  }
}
