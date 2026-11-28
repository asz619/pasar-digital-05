import 'dart:io';

import 'package:flutter/material.dart';

import 'package:image_picker/image_picker.dart';

import '../api.dart';

import '../widget.dart';

/// Formulir tambah/ubah usaha. Mengembalikan `true` lewat Navigator bila tersimpan.
class FormUsaha extends StatefulWidget {
  final int? usahaId;
  const FormUsaha({super.key, this.usahaId});

  @override
  State<FormUsaha> createState() => _FormUsahaState();
}

class _FormUsahaState extends State<FormUsaha> {
  final _form = GlobalKey<FormState>();
  final _pemilih = ImagePicker();
  final _d = FormUsahaData();

  DataAwal? _awal;
  String? _logoLama;
  // Foto yang sudah tersimpan, dipisah: produk dan tempat usaha.
  List<FotoUsaha> _fotoLama = [];
  bool _memuat = true;
  bool _menyimpan = false;
  String? _galatMuat;

  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  final _usulan = TextEditingController();
  final _wa = TextEditingController();
  final _jam = TextEditingController();
  final _alamat = TextEditingController();
  final _kel = TextEditingController();
  final _kec = TextEditingController();
  // Provinsi & kabupaten/kota dipilih dari daftar (hanya Jawa Tengah dan DI Yogyakarta).
  String? _provinsi;
  String? _kota;
  final _izinLain = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    for (final c in [_nama, _deskripsi, _usulan, _wa, _jam, _alamat, _kel, _kec, _izinLain]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Izin baku dari server (NIB, PIRT, ...) tanpa "Lainnya"; izin lain diketik sendiri.
  List<String> get _jenisIzin =>
      (_awal?.jenisIzin ?? const ['NIB', 'PIRT', 'Sertifikat Halal', 'BPOM', 'SIUP', 'IUMK', 'NPWP Usaha']).where((j) => j != 'Lainnya').toList();

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galatMuat = null;
    });
    try {
      _awal = await Api.i.dataAwal();
      if (widget.usahaId != null) {
        final u = await Api.i.detail(widget.usahaId!);
        final baku = _jenisIzin.map((j) => j.toLowerCase()).toSet();
        _d
          ..id = u.id
          ..jenis = u.jenis
          ..kategoriId = u.kategoriId
          ..adaMaps = u.adaMaps
          ..izin = u.izin.map((i) => i.jenis).where((j) => baku.contains(j.toLowerCase())).toSet();
        // Izin di luar daftar baku ditampilkan di kolom "izin lain".
        _izinLain.text = u.izin.map((i) => i.jenis).where((j) => !baku.contains(j.toLowerCase())).join(', ');
        _nama.text = u.namaBrand;
        _deskripsi.text = u.deskripsi;
        _usulan.text = u.usulanKategori ?? '';
        _wa.text = u.noWa ?? '';
        _jam.text = u.jamBuka ?? '';
        _alamat.text = u.alamat;
        _kel.text = u.kelurahan ?? '';
        _kec.text = u.kecamatan ?? '';
        // Nilai lama yang tidak ada di daftar dikosongkan agar dipilih ulang.
        final wil = _awal?.wilayah ?? {};
        _provinsi = wil.containsKey(u.provinsi) ? u.provinsi : null;
        _kota = _provinsi != null && wil[_provinsi]!.contains(u.kota) ? u.kota : null;

        _logoLama = u.logo;
        _fotoLama = List.of(u.foto);
      } else {
        _wa.text = Api.i.saya?.noHp ?? '';
      }
    } catch (e) {
      _galatMuat = e.toString();
    }
    if (mounted) setState(() => _memuat = false);
  }

  int _jumlah(String jenis) =>
      _fotoLama.where((f) => f.jenis == jenis).length + (jenis == 'tempat' ? _d.fotoTempatBaru : _d.fotoBaru).length;

  int _maks(String jenis) => jenis == 'tempat' ? (_awal?.maksFotoTempat ?? 3) : (_awal?.maksFoto ?? 6);

  Future<ImageSource?> _tanyaSumber() => showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Ambil dari kamera'), onTap: () => Navigator.pop(c, ImageSource.camera)),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Pilih dari galeri'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ]),
        ),
      );

  Future<void> _pilihLogo() async {
    final sumber = await _tanyaSumber();
    if (sumber == null) return;
    try {
      final x = await _pemilih.pickImage(source: sumber, maxWidth: 800, maxHeight: 800, imageQuality: 85);
      if (x != null) setState(() => _d.logo = File(x.path));
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal membuka kamera/galeri.');
    }
  }

  Future<void> _tambahFoto(String jenis) async {
    final maks = _maks(jenis);
    final sisa = maks - _jumlah(jenis);
    final tujuan = jenis == 'tempat' ? _d.fotoTempatBaru : _d.fotoBaru;
    if (sisa <= 0) {
      tampilPesan(context, 'Maksimal $maks foto.');
      return;
    }
    final sumber = await _tanyaSumber();
    if (sumber == null) return;
    try {
      if (sumber == ImageSource.camera) {
        final x = await _pemilih.pickImage(source: sumber, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
        if (x != null) setState(() => tujuan.add(File(x.path)));
      } else {
        final xs = await _pemilih.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
        if (xs.length > sisa && mounted) tampilPesan(context, 'Hanya $sisa foto pertama yang dipakai (maks. $maks).');
        setState(() => tujuan.addAll(xs.take(sisa).map((x) => File(x.path))));
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal membuka kamera/galeri.');
    }
  }


  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) {
      tampilPesan(context, 'Masih ada isian yang belum benar. Periksa tanda merah.');
      return;
    }

    if (_jumlah('produk') + _jumlah('tempat') == 0) {
      final lanjut = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Tanpa foto?'),
          content: const Text('Usaha dengan foto lebih mudah disetujui dan lebih menarik bagi pencari. Tetap simpan tanpa foto?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tambah foto')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Tetap simpan')),
          ],
        ),
      );
      if (lanjut != true) return;
    }
    final izinLain = _izinLain.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);
    _d
      ..namaBrand = _nama.text.trim()
      ..deskripsi = _deskripsi.text.trim()
      ..usulanKategori = _pilihLainnya ? _usulan.text.trim() : ''
      ..noWa = _wa.text.trim()
      ..jamBuka = _jam.text.trim()
      ..alamat = _alamat.text.trim()
      ..kelurahan = _kel.text.trim()
      ..kecamatan = _kec.text.trim()
      ..kota = _kota ?? ''
      ..provinsi = _provinsi ?? ''

      ..izin = {..._d.izin, ...izinLain};
    setState(() => _menyimpan = true);
    try {
      final pesan = await Api.i.simpanUsaha(_d);
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, true);
    } catch (e) {
      // Kembalikan daftar izin agar "izin lain" tidak tercampur ke centang bila gagal.
      _d.izin = _d.izin.where((j) => _jenisIzin.contains(j)).toSet();
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.usahaId == null ? 'Tambah Usaha' : 'Ubah Usaha')),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _galatMuat != null
              ? PesanKosong(ikon: Icons.wifi_off, judul: _galatMuat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')))
              : Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      _judul('1. Brand usaha', Icons.storefront_outlined),
                      _bagianBrand(),
                      _judul('2. Perijinan usaha', Icons.verified_outlined),
                      _bagianIzin(),
                      _judul('3. Lokasi usaha', Icons.place_outlined),
                      _bagianLokasi(),
                      _judul('4. Logo & foto', Icons.photo_library_outlined),
                      _bagianFoto(),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                        onPressed: _menyimpan ? null : _simpan,
                        icon: _menyimpan
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send),
                        label: Text(_menyimpan ? 'Mengunggah…' : 'Simpan & ajukan review'),
                      ),
                      const SizedBox(height: 8),
                      const Text('Data akan diperiksa admin/subadmin sebelum tampil di pencarian.',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
                    ],
                  ),
                ),
    );
  }

  Widget _judul(String t, IconData ikon) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Row(children: [
          Icon(ikon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(t, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _subjudul(String t, [String? ket]) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          if (ket != null) Text(ket, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
      );

  String? _wajib(String? v, [int min = 2]) => (v ?? '').trim().length < min ? 'Wajib diisi' : null;

  /// Kategori utama terpilih adalah "Lainnya": pemilik diminta menulis usulan kategori.
  bool get _pilihLainnya {
    final awal = _awal;
    final k = awal?.cari(_d.kategoriId);
    final utama = k?.indukId != null ? awal?.cari(k!.indukId) : k;
    return utama != null && utama.nama.toLowerCase().contains('lainnya');
  }

  Widget _bagianBrand() {
    // Kategori utama (yang cocok dengan jenis usaha di atas); _d.kategoriId bisa kategori utama atau subkategorinya.
    final awal = _awal;
    final terpilih = awal?.cari(_d.kategoriId);
    final indukId = terpilih?.indukId ?? terpilih?.id;
    final kategori = awal?.utama(_d.jenis) ?? <Kategori>[];
    if (indukId != null && !kategori.any((k) => k.id == indukId)) {
      // Kategori lama yang kini tidak aktif.
      final lama = awal?.cari(indukId);
      if (lama != null) kategori.add(lama);
    }
    final sub = awal?.subDari(indukId) ?? <Kategori>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextFormField(
        controller: _nama,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Nama brand / usaha *'),
        validator: _wajib,
      ),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'produk', label: Text('Produk'), icon: Icon(Icons.inventory_2_outlined)),
          ButtonSegment(value: 'jasa', label: Text('Jasa'), icon: Icon(Icons.handyman_outlined)),
          ButtonSegment(value: 'produk_jasa', label: Text('Keduanya')),
        ],
        selected: {_d.jenis},
        onSelectionChanged: (s) => setState(() => _d.jenis = s.first),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        key: ValueKey('kat-${_d.jenis}-$indukId'),
        initialValue: kategori.any((k) => k.id == indukId) ? indukId : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Kategori *'),
        items: [for (final k in kategori) DropdownMenuItem(value: k.id, child: Text(k.nama))],
        onChanged: (v) => setState(() => _d.kategoriId = v),
        validator: (v) => v == null ? 'Pilih kategori' : null,
      ),
      if (_pilihLainnya) ...[
        const SizedBox(height: 12),
        TextFormField(
          key: const ValueKey('usulan-kategori'),
          controller: _usulan,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Usulan kategori *',
            hintText: 'mis. Jasa pijat refleksi, Rental alat pesta',
            helperText: 'Usaha Anda tidak ada di daftar? Tulis jenisnya; Admin akan membuatkan kategorinya.',
            helperMaxLines: 2,
          ),
          validator: (v) => (v ?? '').trim().length < 3 ? 'Tulis jenis usaha Anda (min. 3 huruf)' : null,
        ),
      ],
      if (sub.isNotEmpty) ...[
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          key: ValueKey('sub-$indukId'),
          initialValue: sub.any((k) => k.id == _d.kategoriId) ? _d.kategoriId : indukId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Subkategori'),
          items: [
            DropdownMenuItem(value: indukId, child: const Text('Lainnya / campuran')),
            for (final k in sub) DropdownMenuItem(value: k.id, child: Text(k.nama)),
          ],
          onChanged: (v) => setState(() => _d.kategoriId = v),
        ),
      ],
      const SizedBox(height: 12),
      TextFormField(
        controller: _deskripsi,
        minLines: 3,
        maxLines: 8,
        maxLength: 2000,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Deskripsi usaha',
          hintText: 'Produk/jasa yang ditawarkan, kisaran harga, keunggulan, area layanan…',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 4),
      TextFormField(
        controller: _wa,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Nomor WhatsApp usaha *', prefixIcon: Icon(Icons.chat_outlined)),
        validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10 ? 'Nomor WhatsApp tidak valid' : null,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _jam,
        decoration: const InputDecoration(labelText: 'Jam buka', hintText: 'mis. Senin–Sabtu 08.00–17.00', prefixIcon: Icon(Icons.schedule)),
      ),
    ]);
  }

  /// Perijinan cukup sudah / belum untuk setiap jenis izin.
  Widget _bagianIzin() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Tandai izin yang SUDAH dimiliki. Usaha yang belum punya izin tetap boleh didaftarkan.',
            style: TextStyle(fontSize: 13, color: Colors.black54)),
      ),
      Card(
        margin: EdgeInsets.zero,
        child: Column(children: [
          for (final j in _jenisIzin)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(children: [
                Expanded(child: Text(j, style: const TextStyle(fontSize: 15))),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: false, label: Text('Belum')),
                    ButtonSegment(value: true, label: Text('Sudah')),
                  ],
                  selected: {_d.izin.contains(j)},
                  onSelectionChanged: (s) => setState(() => s.first ? _d.izin.add(j) : _d.izin.remove(j)),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _izinLain,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Izin lain yang sudah dimiliki (opsional)',
          hintText: 'mis. SLHS, Izin Edar, pisahkan dengan koma',
        ),
      ),
    ]);
  }

  Widget _bagianLokasi() {
    final wilayah = _awal?.wilayah ?? const <String, List<String>>{};
    final daftarKota = _provinsi == null ? const <String>[] : (wilayah[_provinsi] ?? const <String>[]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<String>(
        key: const ValueKey('provinsi'),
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
        // Key ikut provinsi agar pilihan kabupaten/kota diulang saat provinsi berganti.
        key: ValueKey('kota-$_provinsi'),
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
      Row(children: [
        Expanded(
          child: TextFormField(controller: _kec, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Kecamatan')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(controller: _kel, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Kelurahan/Desa')),
        ),
      ]),
      const SizedBox(height: 12),
      TextFormField(
        controller: _alamat,
        textCapitalization: TextCapitalization.sentences,
        maxLines: 2,
        decoration: const InputDecoration(labelText: 'Alamat lengkap *', hintText: 'Jalan, nomor, RT/RW, patokan'),
        validator: (v) => _wajib(v, 5),
      ),

      _subjudul('Lokasi di Google Maps', 'Tautannya tidak ditampilkan. Pencari yang ingin datang akan memintanya lewat WhatsApp usaha Anda.'),
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(children: [
            const Expanded(child: Text('Usaha sudah ada di Google Maps?', style: TextStyle(fontSize: 15))),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: const [
                ButtonSegment(value: false, label: Text('Tidak')),
                ButtonSegment(value: true, label: Text('Ada')),
              ],
              selected: {_d.adaMaps},
              onSelectionChanged: (s) => setState(() => _d.adaMaps = s.first),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _kotakFoto({required Widget anak, required VoidCallback onHapus}) => Stack(children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 100, height: 100, child: anak)),
        Positioned(
          right: 2,
          top: 2,
          child: InkWell(
            onTap: onHapus,
            child: const CircleAvatar(radius: 13, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 16, color: Colors.white)),
          ),
        ),
      ]);

  Widget _tombolTambah(String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Theme.of(context).colorScheme.outline)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.add_photo_alternate_outlined),
            Text(label, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
          ]),
        ),
      );

  Widget _galeri(String jenis) {
    final lama = _fotoLama.where((f) => f.jenis == jenis).toList();
    final baru = jenis == 'tempat' ? _d.fotoTempatBaru : _d.fotoBaru;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final f in lama)
        _kotakFoto(
          anak: GambarJaringan(f.url),
          onHapus: () => setState(() {
            _fotoLama.remove(f);
            _d.hapusFoto.add(f.id);
          }),
        ),
      for (final f in baru) _kotakFoto(anak: Image.file(f, fit: BoxFit.cover), onHapus: () => setState(() => baru.remove(f))),
      if (_jumlah(jenis) < _maks(jenis)) _tombolTambah('Tambah', () => _tambahFoto(jenis)),
    ]);
  }

  Widget _bagianFoto() {
    final adaLogo = _d.logo != null || _logoLama != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _subjudul('Logo usaha', 'Gambar persegi, tampil di kartu pencarian dan halaman usaha.'),
      Row(children: [
        InkWell(
          onTap: _pilihLogo,
          borderRadius: BorderRadius.circular(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 100,
              height: 100,
              child: _d.logo != null
                  ? Image.file(_d.logo!, fit: BoxFit.cover)
                  : _logoLama != null
                      ? GambarJaringan(_logoLama)
                      : Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).colorScheme.outline),
                          ),
                          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.add_a_photo_outlined),
                            Text('Logo', style: TextStyle(fontSize: 12)),
                          ]),
                        ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: _pilihLogo,
          icon: const Icon(Icons.image_outlined),
          label: Text(adaLogo ? 'Ganti logo' : 'Pilih logo'),
        ),
      ]),
      _subjudul('Foto produk / jasa (${_jumlah('produk')}/${_maks('produk')})', 'Barang yang dijual atau hasil pekerjaan. Foto pertama menjadi sampul.'),
      _galeri('produk'),
      _subjudul('Foto tempat usaha (${_jumlah('tempat')}/${_maks('tempat')})', 'Tampak depan toko/kios, papan nama, atau ruang usaha.'),
      _galeri('tempat'),
    ]);
  }
}
