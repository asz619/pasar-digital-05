import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../lokasi.dart';
import '../widget.dart';
import 'verifikasi_tambahan.dart' show mintaAlasan;

// Katalog produk/jasa per usaha: menu kuliner, barang, atau layanan jasa beserta harganya.

class LencanaStok extends StatelessWidget {
  final String stok;
  const LencanaStok(this.stok, {super.key});

  @override
  Widget build(BuildContext context) {
    final (latar, warna) = switch (stok) {
      'habis' => (const Color(0xFFFDECEA), const Color(0xFFB3261E)),
      'preorder' => (const Color(0xFFFFF3CD), const Color(0xFF8A5A00)),
      _ => (const Color(0xFFE6F4EA), const Color(0xFF0B6E4F)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(20)),
      child: Text(labelStok[stok] ?? stok, style: TextStyle(fontSize: 11, color: warna, fontWeight: FontWeight.w600)),
    );
  }
}

Widget _gambarItem(ItemKatalog k, double ukuran) => ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: k.foto.isNotEmpty
          ? GambarJaringan(k.foto.first.url, lebar: ukuran, tinggi: ukuran)
          : Container(
              width: ukuran,
              height: ukuran,
              color: const Color(0xFFEFF3F1),
              child: const Icon(Icons.inventory_2_outlined, color: Colors.black38),
            ),
    );

String _pesanWa(String namaBrand, ItemKatalog k) {
  final harga = k.teksHarga.isNotEmpty ? ' (${k.teksHarga})' : '';
  final mau = k.stok == 'preorder' ? 'mau pre-order' : 'mau pesan';
  return 'Halo $namaBrand, saya lihat katalog Anda di aplikasi Pasar Digital 05. Saya $mau "${k.nama}"$harga. Masih bisa?';
}

// ================================================================ di detail usaha

/// Daftar menu / harga di halaman detail usaha, dengan tombol pesan lewat WhatsApp.
class BagianKatalog extends StatelessWidget {
  final List<ItemKatalog> item;
  final String namaBrand;
  final String jenisUsaha;
  final String? noWa;
  const BagianKatalog({super.key, required this.item, required this.namaBrand, required this.jenisUsaha, this.noWa});

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final judul = switch (jenisUsaha) {
      'jasa' => 'Layanan & harga',
      'produk' => 'Produk & harga',
      _ => 'Produk, layanan & harga',
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$judul (${item.length})', style: teks.titleMedium),
      const SizedBox(height: 6),
      for (final k in item)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _lihat(context, k),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _gambarItem(k, 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(k.nama, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (k.teksHarga.isNotEmpty)
                      Text(k.teksHarga, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                    if (k.keterangan.isNotEmpty)
                      Text(k.keterangan, maxLines: 2, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
                    if (k.stok != 'tersedia') Padding(padding: const EdgeInsets.only(top: 4), child: LencanaStok(k.stok)),
                  ]),
                ),
                if ((noWa ?? '').isNotEmpty && k.stok != 'habis')
                  IconButton(
                    tooltip: 'Pesan lewat WhatsApp',
                    icon: const Icon(Icons.chat_outlined, color: Color(0xFF25D366)),
                    onPressed: () {
                      Api.i.catatKlikWa('katalog', k.id);
                      bukaWa(noWa!, _pesanWa(namaBrand, k));
                    },
                  ),
              ]),
            ),
          ),
        ),
    ]);
  }

  void _lihat(BuildContext context, ItemKatalog k) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (k.foto.isNotEmpty)
              SizedBox(
                height: 240,
                child: PageView(children: [
                  for (final f in k.foto)
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: GambarJaringan(f.url, tinggi: 240)),
                ]),
              ),
            if (k.foto.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Geser untuk foto lainnya (${k.foto.length})', textAlign: TextAlign.center, style: Theme.of(c).textTheme.bodySmall),
              ),
            const SizedBox(height: 12),
            Text(k.nama, style: Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            if (k.teksHarga.isNotEmpty)
              Text(k.teksHarga, style: TextStyle(fontSize: 16, color: Theme.of(c).colorScheme.primary, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(children: [LencanaStok(k.stok)]),
            if (k.keterangan.isNotEmpty) ...[const SizedBox(height: 10), Text(k.keterangan)],
            const SizedBox(height: 16),
            if ((noWa ?? '').isNotEmpty)
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: const Color(0xFF25D366)),
                onPressed: k.stok == 'habis'
                    ? null
                    : () {
                        Api.i.catatKlikWa('katalog', k.id);
                        bukaWa(noWa!, _pesanWa(namaBrand, k));
                      },
                icon: const Icon(Icons.chat),
                label: Text(k.stok == 'habis' ? 'Sedang habis' : (k.stok == 'preorder' ? 'Pre-order lewat WhatsApp' : 'Pesan lewat WhatsApp')),
              ),
          ]),
        ),
      ),
    );
  }
}

// ================================================================ kelola katalog (pengusaha)

class LayarKatalogSaya extends StatefulWidget {
  final Usaha usaha;
  const LayarKatalogSaya({super.key, required this.usaha});

  @override
  State<LayarKatalogSaya> createState() => _LayarKatalogSayaState();
}

class _LayarKatalogSayaState extends State<LayarKatalogSaya> {
  KatalogSaya? _data;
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
      final d = await Api.i.katalogSaya(widget.usaha.id);
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _galat = e.toString());
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  Future<void> _bukaForm([ItemKatalog? k]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormKatalog(usaha: widget.usaha, item: k, maksFoto: _data?.maksFoto ?? 3)),
    );
    if (ok == true) _muat();
  }

  Future<void> _keBeranda(ItemKatalog k) async {
    final d = _data!;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Tampilkan di beranda?'),
        content: Text('"${k.nama}" masuk antrian beranda. Saat gilirannya tiba, item ini tampil di beranda semua anggota '
            'selama ${d.lamaBerandaJam} jam, bergantian dengan usaha lain.\n\nSatu usaha hanya bisa mengantrekan 1 item. '
            'Setelah gilirannya selesai, Anda bisa mengantrekan lagi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Antrekan')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      final pesan = await Api.i.tampilkanDiBeranda(k.id);
      if (mounted) tampilPesan(context, pesan);
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _batalBeranda() async {
    final b = _data?.beranda;
    if (b == null) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(b.tampil ? 'Hentikan tampil di beranda?' : 'Keluar dari antrian?'),
        content: Text(b.tampil
            ? '"${b.nama}" berhenti tampil sekarang dan tempatnya diberikan ke antrian berikutnya.'
            : '"${b.nama}" dikeluarkan dari antrian. Kalau antre lagi, urutannya kembali di belakang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      final pesan = await Api.i.batalBeranda(widget.usaha.id);
      if (mounted) tampilPesan(context, pesan);
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _aksi(ItemKatalog k, String v) async {
    try {
      if (v == 'ubah') return _bukaForm(k);
      if (v == 'beranda') return _keBeranda(k);
      if (v == 'hapus') {
        final yakin = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Hapus item?'),
            content: Text('"${k.nama}" beserta fotonya akan dihapus dari katalog.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
            ],
          ),
        );
        if (yakin != true) return;
        await Api.i.hapusKatalog(k.id);
      } else {
        await Api.i.ubahStokKatalog(k.id, v);
      }
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _urutkan(int lama, int baru) async {
    final daftar = _data!.item;
    if (baru > lama) baru--;
    setState(() => daftar.insert(baru, daftar.removeAt(lama)));
    try {
      await Api.i.urutkanKatalog(widget.usaha.id, [for (final k in daftar) k.id]);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
      _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final penuh = d != null && d.item.length >= d.maksItem;
    return Scaffold(
      appBar: AppBar(title: Text('Katalog · ${widget.usaha.namaBrand}')),
      floatingActionButton: d == null
          ? null
          : FloatingActionButton.extended(
              onPressed: penuh ? () => tampilPesan(context, 'Katalog sudah penuh (maksimal ${d.maksItem} item).') : () => _bukaForm(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah item'),
            ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_memuat && _data == null) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data == null) {
      return PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')));
    }
    final d = _data!;
    final info = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (d.statusUsaha != 'disetujui')
          const Card(
            color: Color(0xFFFFF8E1),
            child: ListTile(
              dense: true,
              leading: Icon(Icons.hourglass_top),
              title: Text('Katalog tampil di halaman usaha setelah usaha ini disetujui.'),
            ),
          ),
        Text(
          '${d.item.length}/${d.maksItem} item. Item langsung tampil di halaman usaha dan ikut pencarian. '
          '${d.item.length > 1 ? 'Tekan lama lalu geser untuk mengurutkan.' : ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (d.statusUsaha == 'disetujui' && d.item.isNotEmpty) _kartuBeranda(d),
      ]),
    );
    if (d.item.isEmpty) {
      return ListView(children: [
        info,
        PesanKosong(
          ikon: Icons.restaurant_menu,
          judul: 'Katalog masih kosong',
          keterangan: 'Tambahkan menu, produk, atau layanan jasa beserta harga dan fotonya. Pembeli bisa langsung memesan lewat WhatsApp.',
          aksi: FilledButton(onPressed: () => _bukaForm(), child: const Text('Tambah item pertama')),
        ),
      ]);
    }
    return RefreshIndicator(
      onRefresh: _muat,
      child: ReorderableListView(
        header: info,
        padding: const EdgeInsets.only(bottom: 90),
        onReorder: _urutkan,
        children: [
          for (final k in d.item)
            ListTile(
              key: ValueKey(k.id),
              onTap: () => _bukaForm(k),
              leading: _gambarItem(k, 52),
              title: Text(k.nama),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (k.teksHarga.isNotEmpty) Text(k.teksHarga),
                const SizedBox(height: 2),
                Row(children: [LencanaStok(k.stok)]),
                if (k.status == 'diturunkan')
                  Text('Diturunkan: ${k.catatan ?? ''}', style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
                if (d.beranda?.katalogId == k.id)
                  Text(d.beranda!.tampil ? 'Sedang tampil di beranda' : 'Dalam antrian beranda',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) => _aksi(k, v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                  if (d.statusUsaha == 'disetujui' && d.beranda == null && k.status == 'tayang' && k.stok != 'habis')
                    const PopupMenuItem(value: 'beranda', child: Text('Tampilkan di beranda')),
                  for (final s in labelStok.entries)
                    if (s.key != k.stok) PopupMenuItem(value: s.key, child: Text('Tandai ${s.value.toLowerCase()}')),
                  const PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "pukul 14.00", "besok pukul 08.00", atau "3/12 pukul 10.00".
String _jamBeranda(String? s) {
  final t = s == null ? null : DateTime.tryParse(s.replaceFirst(' ', 'T'));
  if (t == null) return '';
  final jam = 'pukul ${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
  final kini = DateTime.now();
  final hari = DateTime(t.year, t.month, t.day).difference(DateTime(kini.year, kini.month, kini.day)).inDays;
  if (hari <= 0) return jam;
  if (hari == 1) return 'besok $jam';
  return '${t.day}/${t.month} $jam';
}

extension on _LayarKatalogSayaState {
  /// Kartu status antrian beranda di atas daftar item.
  Widget _kartuBeranda(KatalogSaya d) {
    final b = d.beranda;
    final w = Theme.of(context).colorScheme;
    if (b == null) {
      return Card(
        margin: const EdgeInsets.only(top: 8),
        color: w.surfaceContainerHighest,
        child: ListTile(
          dense: true,
          leading: const Icon(Icons.home_outlined),
          title: const Text('Ingin tampil di beranda?'),
          subtitle: Text('Ketuk ⋮ pada satu item lalu pilih "Tampilkan di beranda". Item tampil ${d.lamaBerandaJam} jam, '
              'bergiliran sesuai antrian.'),
        ),
      );
    }
    final teks = b.tampil
        ? 'Sedang tampil di beranda sampai ${_jamBeranda(b.selesai)}.'
        : 'Antrian ke-${b.urutan} di deret ${labelKelompokProduk[b.kelompok] ?? b.kelompok}. '
            'Perkiraan tampil ${_jamBeranda(b.perkiraanMulai)}.';
    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: w.primaryContainer,
      child: ListTile(
        dense: true,
        leading: Icon(b.tampil ? Icons.home : Icons.schedule, color: w.onPrimaryContainer),
        title: Text(b.nama, style: TextStyle(color: w.onPrimaryContainer, fontWeight: FontWeight.w600)),
        subtitle: Text(teks, style: TextStyle(color: w.onPrimaryContainer)),
        trailing: TextButton(onPressed: _batalBeranda, child: Text(b.tampil ? 'Hentikan' : 'Batal')),
      ),
    );
  }
}

// ================================================================ formulir item

class FormKatalog extends StatefulWidget {
  final Usaha usaha;
  final ItemKatalog? item;
  final int maksFoto;
  const FormKatalog({super.key, required this.usaha, this.item, this.maksFoto = 3});

  @override
  State<FormKatalog> createState() => _FormKatalogState();
}

class _FormKatalogState extends State<FormKatalog> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _harga = TextEditingController();
  final _satuan = TextEditingController();
  final _ket = TextEditingController();
  String _jenisHarga = 'tetap';
  String _stok = 'tersedia';
  final List<FotoKatalog> _fotoLama = [];
  final List<String> _hapusFoto = [];
  final List<File> _fotoBaru = [];
  bool _proses = false;

  static const _saranSatuan = ['porsi', 'pcs', 'bungkus', 'kg', 'paket', 'per jam', 'per kunjungan', 'per orang'];

  @override
  void initState() {
    super.initState();
    final k = widget.item;
    if (k != null) {
      _nama.text = k.nama;
      _harga.text = k.harga?.toString() ?? '';
      _satuan.text = k.satuan;
      _ket.text = k.keterangan;
      _jenisHarga = k.jenisHarga;
      _stok = k.stok;
      _fotoLama.addAll(k.foto);
    }
  }

  @override
  void dispose() {
    for (final c in [_nama, _harga, _satuan, _ket]) {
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
    setState(() => _proses = true);
    try {
      final d = FormKatalogData()
        ..id = widget.item?.id
        ..usahaId = widget.usaha.id
        ..nama = _nama.text.trim()
        ..jenisHarga = _jenisHarga
        ..harga = _harga.text.trim()
        ..satuan = _jenisHarga == 'nego' ? '' : _satuan.text.trim()
        ..keterangan = _ket.text.trim()
        ..stok = _stok
        ..fotoBaru = _fotoBaru
        ..hapusFoto = _hapusFoto;
      final pesan = await Api.i.simpanKatalog(d);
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
    final nego = _jenisHarga == 'nego';
    return Scaffold(
      appBar: AppBar(title: Text(widget.item == null ? 'Tambah item katalog' : 'Ubah item katalog')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _nama,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Nama item *',
              hintText: 'mis. Nasi Goreng Spesial, Servis AC 1 PK',
            ),
            validator: (v) => (v ?? '').trim().length < 2 ? 'Tulis nama item' : null,
          ),
          const SizedBox(height: 8),
          Text('Harga', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: [for (final e in labelJenisHarga.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {_jenisHarga},
            onSelectionChanged: (s) => setState(() => _jenisHarga = s.first),
          ),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextFormField(
                controller: _harga,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
                decoration: InputDecoration(
                  labelText: nego ? 'Kisaran harga (opsional)' : (_jenisHarga == 'mulai' ? 'Harga mulai dari *' : 'Harga *'),
                  prefixText: 'Rp ',
                ),
                validator: (v) => !nego && (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Isi harga' : null,
              ),
            ),
            if (!nego) ...[
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _satuan,
                  maxLength: 30,
                  decoration: const InputDecoration(labelText: 'Satuan', hintText: 'porsi / pcs / per jam', counterText: ''),
                ),
              ),
            ],
          ]),
          if (!nego) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 0, children: [
              for (final s in _saranSatuan)
                ActionChip(
                  label: Text(s),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _satuan.text = s),
                ),
            ]),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _ket,
            minLines: 2,
            maxLines: 5,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Keterangan (opsional)',
              hintText: 'Isi paket, varian rasa, ukuran, lama pengerjaan, area layanan…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Text('Ketersediaan', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: [for (final e in labelStok.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {_stok},
            onSelectionChanged: (s) => setState(() => _stok = s.first),
          ),
          const SizedBox(height: 16),
          Text('Foto ($_jumlahFoto/${widget.maksFoto})', style: Theme.of(context).textTheme.titleSmall),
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
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _proses ? null : _simpan,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: _proses
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Simpan'),
          ),
        ]),
      ),
    );
  }
}

// ================================================================ verifikasi (subadmin)

/// Item katalog usaha di kelompok subadmin: turunkan bila tidak pantas, atau tayangkan lagi.
class TabKatalogKelompok extends StatefulWidget {
  const TabKatalogKelompok({super.key});

  @override
  State<TabKatalogKelompok> createState() => _TabKatalogKelompokState();
}

class _TabKatalogKelompokState extends State<TabKatalogKelompok> with AutomaticKeepAliveClientMixin {
  final List<ItemKatalog> _data = [];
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
      final (daftar, adaLagi) = await Api.i.katalogKelompok(hal: _hal);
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

  Future<void> _atur(ItemKatalog k, String aksi) async {
    String catatan = '';
    if (aksi == 'turunkan') {
      final c = await mintaAlasan(context, 'Turunkan "${k.nama}"?', 'Turunkan');
      if (c == null) return;
      catatan = c;
    }
    try {
      final pesan = await Api.i.aturKatalog(k.id, aksi, catatan);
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
      return ListView(children: const [
        PesanKosong(ikon: Icons.restaurant_menu, judul: 'Belum ada item katalog di kelompok Anda'),
      ]);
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
        final k = _data[i];
        return ListTile(
          leading: _gambarItem(k, 52),
          title: Text(k.nama),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text([k.teksHarga, k.namaBrand].where((s) => s.isNotEmpty).join(' · ')),
            if (k.keterangan.isNotEmpty) Text(k.keterangan, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (k.status == 'diturunkan')
              Text('Diturunkan: ${k.catatan ?? ''}', style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
          ]),
          isThreeLine: true,
          onTap: k.foto.isEmpty
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        backgroundColor: Colors.black,
                        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(k.nama)),
                        body: PageView(children: [
                          for (final f in k.foto) InteractiveViewer(child: Center(child: GambarPenuh(f.url))),
                        ]),
                      ),
                    ),
                  ),
          trailing: k.milikSendiri
              ? const Tooltip(message: 'Item usaha Anda sendiri', child: Icon(Icons.person, size: 18))
              : PopupMenuButton<String>(
                  onSelected: (v) => _atur(k, v),
                  itemBuilder: (_) => [
                    if (k.status == 'diturunkan')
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
