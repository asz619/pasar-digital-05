import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../lokasi.dart';
import '../notif.dart';
import '../widget.dart';
import 'info.dart' show tglInfo;
import 'verifikasi_tambahan.dart' show mintaAlasan;

// Jual barang bekas antar-anggota: siapa saja yang sudah disetujui boleh memasang.

class LencanaKeadaan extends StatelessWidget {
  final String keadaan;
  const LencanaKeadaan(this.keadaan, {super.key});

  @override
  Widget build(BuildContext context) {
    final (latar, warna) = switch (keadaan) {
      'dipesan' => (const Color(0xFFFFF3CD), const Color(0xFF7A5A00)),
      'terjual' => (const Color(0xFFE5E7EB), const Color(0xFF4B5563)),
      _ => (const Color(0xFFD4F4E2), const Color(0xFF0B6E4F)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(10)),
      child: Text(labelKeadaanBarang[keadaan] ?? keadaan, style: TextStyle(color: warna, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Kartu satu barang (dipakai di daftar, Barang Saya, dan Verifikasi).
class KartuBarang extends StatelessWidget {
  final BarangBekas b;
  final VoidCallback onTap;
  final Widget? ekor;
  final bool tampilPenjual;
  const KartuBarang({super.key, required this.b, required this.onTap, this.ekor, this.tampilPenjual = true});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GambarJaringan(b.gambar, lebar: 104, tinggi: 104, ikon: Icons.sell_outlined),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: teks.titleMedium),
                Text(b.teksHarga, style: teks.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('${labelKondisi[b.kondisi] ?? b.kondisi} · ${[if (b.kecamatan.isNotEmpty) b.kecamatan, b.kota].join(', ')}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
                if (tampilPenjual) Text('Penjual: ${b.penjual}', maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
                if (b.keadaan != 'tersedia') ...[const SizedBox(height: 4), LencanaKeadaan(b.keadaan)],
                if (b.status == 'diturunkan')
                  Text('Diturunkan: ${b.catatan ?? ''}', style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
              ]),
            ),
          ),
          if (ekor != null) ekor!,
        ]),
      ),
    );
  }
}

void _lihatFoto(BuildContext context, List<String> gambar, int awal) {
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

/// Lembar detail barang dengan tombol tanya/beli lewat WhatsApp.
Future<void> tampilBarang(BuildContext context, BarangBekas b, {bool tombol = true}) {
  final teks = Theme.of(context).textTheme;
  final gambar = b.foto.map((f) => f.url).toList();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, gulir) => ListView(
        controller: gulir,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (gambar.isNotEmpty)
            SizedBox(
              height: 240,
              child: PageView.builder(
                itemCount: gambar.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GestureDetector(
                    onTap: () => _lihatFoto(context, gambar, i),
                    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: GambarJaringan(gambar[i])),
                  ),
                ),
              ),
            ),
          if (gambar.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${gambar.length} foto · geser untuk melihat', textAlign: TextAlign.center, style: teks.bodySmall),
            ),
          const SizedBox(height: 12),
          Text(b.judul, style: teks.headlineSmall),
          Text(b.teksHarga, style: teks.titleLarge?.copyWith(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Chip(label: Text(labelKondisi[b.kondisi] ?? b.kondisi), visualDensity: VisualDensity.compact),
            Chip(label: Text(labelKategoriBarang[b.kategori] ?? b.kategori), visualDensity: VisualDensity.compact),
            if (b.keadaan != 'tersedia') LencanaKeadaan(b.keadaan),
          ]),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.place_outlined),
            title: Text([if (b.kecamatan.isNotEmpty) b.kecamatan, b.kota].join(', ')),
            subtitle: Text(b.provinsi),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_outline),
            title: Text('Penjual: ${b.penjual}'),
            subtitle: b.waktu.isEmpty ? null : Text('Dipasang ${tglInfo(b.waktu)}'),
          ),
          if (b.keterangan.isNotEmpty) ...[
            const Divider(),
            SelectableText(b.keterangan),
          ],
          if (tombol && !b.milikSendiri && b.wa.isNotEmpty) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: const Color(0xFF25D366)),
              onPressed: () {
                Api.i.catatKlikWa('barang', b.id);
                bukaWa(b.wa,
                    'Halo ${b.penjual}, saya lihat barang bekas "${b.judul}" (${b.teksHarga}) di aplikasi Pasar Digital 05. Apakah masih ada?');
              },
              icon: const Icon(Icons.chat),
              label: const Text('Tanya penjual lewat WhatsApp'),
            ),
          ],
          if (b.milikSendiri)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('Ini barang Anda. Ubah atau tandai terjual dari "Barang saya".', textAlign: TextAlign.center),
            ),
        ],
      ),
    ),
  );
}

// ================================================================ tab Barang Bekas (Info)

class TabBarang extends StatefulWidget {
  const TabBarang({super.key});

  @override
  State<TabBarang> createState() => _TabBarangState();
}

class _TabBarangState extends State<TabBarang> with AutomaticKeepAliveClientMixin {
  final _q = TextEditingController();
  Timer? _tunda;
  String _kategori = '';
  Wilayah _wilayah = (provinsi: '', kota: '');
  DataAwal? _awal;
  final List<BarangBekas> _data = [];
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
    // Ada barang baru dan tab Barang Bekas dibuka: muat ulang supaya yang baru langsung tampil.
    _notif = Notif.i.muatUlang.listen((j) {
      if (j == 'barang') _muat();
    });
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
          await Api.i.barang(q: _q.text.trim(), kategori: _kategori, provinsi: _wilayah.provinsi, kota: _wilayah.kota, hal: _hal);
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

  Future<void> _pilihWilayah() async {
    final awal = _awal;
    if (awal == null) return;
    final hasil = await pilihWilayah(context, awal, _wilayah, tampilJumlah: false);
    if (hasil == null) return;
    setState(() => _wilayah = hasil);
    _muat();
  }

  Future<void> _pilihKategori() async {
    final hasil = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => ListView(shrinkWrap: true, children: [
        ListTile(title: const Text('Semua kategori'), trailing: _kategori.isEmpty ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(c, '')),
        for (final e in labelKategoriBarang.entries)
          ListTile(title: Text(e.value), trailing: _kategori == e.key ? const Icon(Icons.check) : null, onTap: () => Navigator.pop(c, e.key)),
      ]),
    );
    if (hasil == null) return;
    setState(() => _kategori = hasil);
    _muat();
  }

  Future<void> _barangSaya() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const LayarBarangSaya()));
    if (mounted) _muat();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.search,
              onChanged: (_) {
                _tunda?.cancel();
                _tunda = Timer(const Duration(milliseconds: 500), _muat);
              },
              onSubmitted: (_) => _muat(),
              decoration: const InputDecoration(hintText: 'Cari barang bekas…', prefixIcon: Icon(Icons.search)),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(onPressed: _barangSaya, icon: const Icon(Icons.sell_outlined), label: const Text('Jual')),
        ]),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            ActionChip(
              avatar: const Icon(Icons.category_outlined, size: 18),
              label: Text(_kategori.isEmpty ? 'Kategori' : (labelKategoriBarang[_kategori] ?? _kategori)),
              onPressed: _pilihKategori,
            ),
            const SizedBox(width: 6),
            ActionChip(
              avatar: const Icon(Icons.location_city, size: 18),
              label: Text(labelWilayah(_wilayah)),
              onPressed: _pilihWilayah,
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
      return ListView(children: [
        PesanKosong(
          ikon: Icons.sell_outlined,
          judul: 'Belum ada barang bekas',
          keterangan: 'Punya barang layak pakai yang tidak terpakai? Jual ke sesama anggota grup.',
          aksi: FilledButton.icon(onPressed: _barangSaya, icon: const Icon(Icons.add), label: const Text('Jual barang')),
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
        final b = _data[i];
        return KartuBarang(b: b, onTap: () => tampilBarang(context, b));
      },
    );
  }
}

// ================================================================ barang saya

class LayarBarangSaya extends StatefulWidget {
  const LayarBarangSaya({super.key});

  @override
  State<LayarBarangSaya> createState() => _LayarBarangSayaState();
}

class _LayarBarangSayaState extends State<LayarBarangSaya> {
  BarangSaya? _data;
  String? _galat;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final d = await Api.i.barangSaya();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _galat = e.toString());
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  int get _aktif => (_data?.barang ?? const []).where((b) => b.keadaan != 'terjual').length;

  Future<void> _form([BarangBekas? b]) async {
    final d = _data;
    if (b == null && d != null && _aktif >= d.maksAktif) {
      tampilPesan(context, 'Paling banyak ${d.maksAktif} barang yang belum terjual. Tandai yang sudah laku sebagai "Terjual" atau hapus.');
      return;
    }
    // Barang baru memakai wilayah barang terakhir sebagai isian awal.
    final contoh = (d?.barang.isNotEmpty ?? false) ? d!.barang.first : null;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormBarang(barang: b, contohWilayah: contoh, maksFoto: d?.maksFoto ?? 4)),
    );
    if (ok == true) _muat();
  }

  Future<void> _aksi(BarangBekas b, String aksi) async {
    try {
      if (aksi == 'ubah') return _form(b);
      if (aksi == 'hapus') {
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text('Hapus "${b.judul}"?'),
            content: const Text('Barang dan fotonya dihapus permanen.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
            ],
          ),
        );
        if (ok != true) return;
        await Api.i.hapusBarang(b.id);
        if (mounted) tampilPesan(context, 'Barang dihapus.');
      } else {
        final pesan = await Api.i.ubahKeadaanBarang(b.id, aksi);
        if (mounted) tampilPesan(context, pesan);
      }
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    Widget isi;
    if (_memuat && d == null) {
      isi = const Center(child: CircularProgressIndicator());
    } else if (_galat != null && d == null) {
      isi = ListView(children: [
        PesanKosong(ikon: Icons.wifi_off, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    } else if (d == null || d.barang.isEmpty) {
      isi = ListView(children: const [
        PesanKosong(
          ikon: Icons.sell_outlined,
          judul: 'Anda belum menjual barang',
          keterangan: 'Ketuk "Jual barang", isi nama, harga, kondisi, dan minimal 1 foto. Barang langsung tampil untuk semua anggota.',
        ),
      ]);
    } else {
      isi = ListView(padding: const EdgeInsets.only(top: 6, bottom: 88), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text('$_aktif dari ${d.maksAktif} barang belum terjual', style: Theme.of(context).textTheme.bodySmall),
        ),
        for (final b in d.barang)
          KartuBarang(
            b: b,
            tampilPenjual: false,
            onTap: () => tampilBarang(context, b, tombol: false),
            ekor: PopupMenuButton<String>(
              onSelected: (v) => _aksi(b, v),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                for (final e in labelKeadaanBarang.entries)
                  if (e.key != b.keadaan) PopupMenuItem(value: e.key, child: Text('Tandai: ${e.value}')),
                const PopupMenuItem(value: 'hapus', child: Text('Hapus')),
              ],
            ),
          ),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Barang bekas saya')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _form(), icon: const Icon(Icons.add), label: const Text('Jual barang')),
      body: RefreshIndicator(onRefresh: _muat, child: isi),
    );
  }
}

// ================================================================ formulir

class FormBarang extends StatefulWidget {
  final BarangBekas? barang;
  final BarangBekas? contohWilayah;
  final int maksFoto;
  const FormBarang({super.key, this.barang, this.contohWilayah, this.maksFoto = 4});

  @override
  State<FormBarang> createState() => _FormBarangState();
}

class _FormBarangState extends State<FormBarang> {
  final _form = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _harga = TextEditingController();
  final _ket = TextEditingController();
  final _kec = TextEditingController();
  final _wa = TextEditingController();
  String _kategori = 'lainnya';
  String _kondisi = 'baik';
  bool _nego = false;
  String? _provinsi;
  String? _kota;
  DataAwal? _awal;
  final List<FotoKatalog> _fotoLama = [];
  final List<String> _hapusFoto = [];
  final List<File> _fotoBaru = [];
  bool _proses = false;

  @override
  void initState() {
    super.initState();
    final b = widget.barang;
    final w = b ?? widget.contohWilayah;
    if (b != null) {
      _judul.text = b.judul;
      _harga.text = b.harga?.toString() ?? '';
      _ket.text = b.keterangan;
      _wa.text = b.noWa;
      _kategori = labelKategoriBarang.containsKey(b.kategori) ? b.kategori : 'lainnya';
      _kondisi = labelKondisi.containsKey(b.kondisi) ? b.kondisi : 'baik';
      _nego = b.nego;
      _fotoLama.addAll(b.foto);
    }
    if (w != null) {
      _provinsi = w.provinsi.isNotEmpty ? w.provinsi : null;
      _kota = w.kota.isNotEmpty ? w.kota : null;
      _kec.text = w.kecamatan;
    }
    Api.i.dataAwal().then((d) {
      if (!mounted) return;
      setState(() {
        _awal = d;
        if (_provinsi != null && !d.wilayah.containsKey(_provinsi)) _provinsi = null;
        if (_provinsi == null || !(d.wilayah[_provinsi] ?? const []).contains(_kota)) _kota = null;
      });
    }).catchError((Object _) {});
  }

  @override
  void dispose() {
    for (final c in [_judul, _harga, _ket, _kec, _wa]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _jumlahFoto => _fotoLama.length + _fotoBaru.length;

  Future<void> _ambilFoto() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Kamera'), onTap: () => Navigator.pop(c, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeri'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
        ]),
      ),
    );
    if (sumber == null) return;
    try {
      final x = await ImagePicker().pickImage(source: sumber, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (x != null && mounted) setState(() => _fotoBaru.add(File(x.path)));
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal mengambil foto: $e');
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    if (_jumlahFoto == 0) {
      tampilPesan(context, 'Tambahkan minimal 1 foto barang.');
      return;
    }
    setState(() => _proses = true);
    try {
      final d = FormBarangData()
        ..id = widget.barang?.id
        ..judul = _judul.text.trim()
        ..kategori = _kategori
        ..kondisi = _kondisi
        ..harga = _harga.text.trim()
        ..nego = _nego
        ..keterangan = _ket.text.trim()
        ..provinsi = _provinsi ?? ''
        ..kota = _kota ?? ''
        ..kecamatan = _kec.text.trim()
        ..noWa = _wa.text.trim()
        ..fotoBaru = _fotoBaru
        ..hapusFoto = _hapusFoto;
      final pesan = await Api.i.simpanBarang(d);
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  Widget _kotakFoto({required Widget gambar, required VoidCallback onHapus}) => Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 90, height: 90, child: gambar)),
        Positioned(
          right: 2,
          top: 2,
          child: InkWell(
            onTap: onHapus,
            child: const CircleAvatar(radius: 12, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 16, color: Colors.white)),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final judulKecil = Theme.of(context).textTheme.titleSmall;
    final wilayah = _awal?.wilayah ?? const <String, List<String>>{};
    final daftarKota = _provinsi == null ? const <String>[] : (wilayah[_provinsi] ?? const <String>[]);
    return Scaffold(
      appBar: AppBar(title: Text(widget.barang == null ? 'Jual barang bekas' : 'Ubah barang')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Foto ($_jumlahFoto/${widget.maksFoto}) *', style: judulKecil),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in _fotoLama)
              _kotakFoto(
                gambar: GambarJaringan(f.url, lebar: 90, tinggi: 90),
                onHapus: () => setState(() {
                  _fotoLama.remove(f);
                  _hapusFoto.add(f.file);
                }),
              ),
            for (final f in _fotoBaru)
              _kotakFoto(gambar: Image.file(f, fit: BoxFit.cover), onHapus: () => setState(() => _fotoBaru.remove(f))),
            if (_jumlahFoto < widget.maksFoto)
              InkWell(
                onTap: _ambilFoto,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(border: Border.all(color: Colors.black26), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.add_a_photo_outlined),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          TextFormField(
            controller: _judul,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Nama barang *', hintText: 'mis. Kulkas 2 pintu Sharp, Stroller bayi'),
            validator: (v) => (v ?? '').trim().length < 3 ? 'Tulis nama barang (min. 3 huruf)' : null,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _kategori,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kategori', prefixIcon: Icon(Icons.category_outlined)),
            items: [for (final e in labelKategoriBarang.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => setState(() => _kategori = v ?? 'lainnya'),
          ),
          const SizedBox(height: 16),
          Text('Kondisi *', style: judulKecil),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in labelKondisi.entries)
              ChoiceChip(label: Text(e.value), selected: _kondisi == e.key, onSelected: (_) => setState(() => _kondisi = e.key)),
          ]),
          const SizedBox(height: 16),
          TextFormField(
            controller: _harga,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
            decoration: InputDecoration(labelText: _nego ? 'Harga (boleh kosong bila nego)' : 'Harga *', prefixText: 'Rp '),
            validator: (v) => !_nego && (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Isi harga, atau centang "Bisa nego"' : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _nego,
            onChanged: (v) => setState(() => _nego = v ?? false),
            title: const Text('Bisa nego'),
          ),
          TextFormField(
            controller: _ket,
            minLines: 3,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Keterangan',
              hintText: 'Merek, ukuran, umur pemakaian, kekurangan/cacat, kelengkapan, cara ambil/kirim…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Text('Lokasi barang', style: judulKecil),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey('provinsi-${_awal != null}'),
            initialValue: _provinsi,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Provinsi *', prefixIcon: Icon(Icons.map_outlined)),
            items: [for (final p in wilayah.keys) DropdownMenuItem(value: p, child: Text(p))],
            onChanged: (v) => setState(() {
              if (v != _provinsi) _kota = null;
              _provinsi = v;
            }),
            validator: (v) => v == null ? 'Pilih provinsi' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('kota-$_provinsi-${_awal != null}'),
            initialValue: daftarKota.contains(_kota) ? _kota : null,
            isExpanded: true,
            menuMaxHeight: 420,
            decoration: InputDecoration(
              labelText: 'Kabupaten/Kota *',
              prefixIcon: const Icon(Icons.location_city),
              helperText: _provinsi == null ? 'Pilih provinsi dulu' : null,
            ),
            items: [for (final k in daftarKota) DropdownMenuItem(value: k, child: Text(k))],
            onChanged: _provinsi == null ? null : (v) => setState(() => _kota = v),
            validator: (v) => v == null ? 'Pilih kabupaten/kota' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _kec,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Kecamatan', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _wa,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Nomor WhatsApp (opsional)',
              prefixIcon: const Icon(Icons.chat_outlined),
              helperText: 'Kosongkan untuk memakai nomor HP akun (${Api.i.saya?.noHp ?? ''})',
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _proses ? null : _simpan,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _proses
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(widget.barang == null ? 'Pasang barang' : 'Simpan'),
          ),
        ]),
      ),
    );
  }
}

// ================================================================ verifikasi (subadmin)

/// Barang bekas anggota di kelompok subadmin: turunkan bila tidak pantas, atau tayangkan lagi.
class TabBarangKelompok extends StatefulWidget {
  const TabBarangKelompok({super.key});

  @override
  State<TabBarangKelompok> createState() => _TabBarangKelompokState();
}

class _TabBarangKelompokState extends State<TabBarangKelompok> with AutomaticKeepAliveClientMixin {
  final List<BarangBekas> _data = [];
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
      final (daftar, adaLagi) = await Api.i.barangKelompok(hal: _hal);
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

  Future<void> _atur(BarangBekas b, String aksi) async {
    String catatan = '';
    if (aksi == 'turunkan') {
      final c = await mintaAlasan(context, 'Turunkan "${b.judul}"?', 'Turunkan');
      if (c == null) return;
      catatan = c;
    }
    try {
      final pesan = await Api.i.aturBarang(b.id, aksi, catatan);
      if (!mounted) return;
      tampilPesan(context, pesan);
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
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
        PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      return ListView(children: const [PesanKosong(ikon: Icons.sell_outlined, judul: 'Belum ada barang bekas di kelompok Anda')]);
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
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
        final b = _data[i];
        return KartuBarang(
          b: b,
          onTap: () => tampilBarang(context, b, tombol: false),
          ekor: b.milikSendiri
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: Tooltip(message: 'Barang Anda sendiri', child: Icon(Icons.person, size: 18)),
                )
              : PopupMenuButton<String>(
                  onSelected: (v) => _atur(b, v),
                  itemBuilder: (_) => [
                    if (b.status == 'diturunkan')
                      const PopupMenuItem(value: 'tayangkan', child: Text('Tayangkan lagi'))
                    else
                      const PopupMenuItem(value: 'turunkan', child: Text('Turunkan')),
                  ],
                ),
        );
      },
    );
  }
}
