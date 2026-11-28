import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../lokasi.dart';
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
  List<FotoUsaha> _fotoLama = [];
  bool _memuat = true;
  bool _menyimpan = false;
  bool _cariGps = false;
  String? _galatMuat;

  final _nama = TextEditingController();
  final _deskripsi = TextEditingController();
  final _wa = TextEditingController();
  final _jam = TextEditingController();
  final _alamat = TextEditingController();
  final _kel = TextEditingController();
  final _kec = TextEditingController();
  final _kota = TextEditingController();
  final _prov = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    for (final c in [_nama, _deskripsi, _wa, _jam, _alamat, _kel, _kec, _kota, _prov]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galatMuat = null;
    });
    try {
      _awal = await Api.i.dataAwal();
      if (widget.usahaId != null) {
        final u = await Api.i.detail(widget.usahaId!);
        _d
          ..id = u.id
          ..jenis = u.jenis
          ..kategoriId = u.kategoriId
          ..lat = u.lat
          ..lng = u.lng
          ..izin = u.izin;
        _nama.text = u.namaBrand;
        _deskripsi.text = u.deskripsi;
        _wa.text = u.noWa ?? '';
        _jam.text = u.jamBuka ?? '';
        _alamat.text = u.alamat;
        _kel.text = u.kelurahan ?? '';
        _kec.text = u.kecamatan ?? '';
        _kota.text = u.kota;
        _prov.text = u.provinsi ?? '';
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

  int get _jumlahFoto => _fotoLama.length + _d.fotoBaru.length;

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

  Future<File?> _ambilGambar({double maks = 1600}) async {
    final sumber = await _tanyaSumber();
    if (sumber == null) return null;
    try {
      final x = await _pemilih.pickImage(source: sumber, maxWidth: maks, maxHeight: maks, imageQuality: 80);
      return x == null ? null : File(x.path);
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal membuka kamera/galeri.');
      return null;
    }
  }

  Future<void> _tambahFoto() async {
    final maks = _awal?.maksFoto ?? 6;
    final sisa = maks - _jumlahFoto;
    if (sisa <= 0) {
      tampilPesan(context, 'Foto maksimal $maks buah.');
      return;
    }
    final sumber = await _tanyaSumber();
    if (sumber == null) return;
    try {
      if (sumber == ImageSource.camera) {
        final x = await _pemilih.pickImage(source: sumber, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
        if (x != null) setState(() => _d.fotoBaru.add(File(x.path)));
      } else {
        final xs = await _pemilih.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
        if (xs.length > sisa && mounted) tampilPesan(context, 'Hanya $sisa foto pertama yang dipakai (maks. $maks).');
        setState(() => _d.fotoBaru.addAll(xs.take(sisa).map((x) => File(x.path))));
      }
    } catch (e) {
      if (mounted) tampilPesan(context, 'Gagal membuka kamera/galeri.');
    }
  }

  Future<void> _ambilGps() async {
    setState(() => _cariGps = true);
    try {
      final p = await ambilLokasi();
      setState(() {
        _d.lat = double.parse(p.latitude.toStringAsFixed(7));
        _d.lng = double.parse(p.longitude.toStringAsFixed(7));
      });
      if (mounted) tampilPesan(context, 'Titik lokasi tersimpan (akurasi ±${p.accuracy.round()} m).');
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _cariGps = false);
    }
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) {
      tampilPesan(context, 'Masih ada isian yang belum benar. Periksa tanda merah.');
      return;
    }
    if (_jumlahFoto == 0) {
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
    _d
      ..namaBrand = _nama.text.trim()
      ..deskripsi = _deskripsi.text.trim()
      ..noWa = _wa.text.trim()
      ..jamBuka = _jam.text.trim()
      ..alamat = _alamat.text.trim()
      ..kelurahan = _kel.text.trim()
      ..kecamatan = _kec.text.trim()
      ..kota = _kota.text.trim()
      ..provinsi = _prov.text.trim();
    setState(() => _menyimpan = true);
    try {
      final pesan = await Api.i.simpanUsaha(_d);
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, true);
    } catch (e) {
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
                      _judul('4. Foto produk / tempat usaha', Icons.photo_library_outlined),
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

  String? _wajib(String? v, [int min = 2]) => (v ?? '').trim().length < min ? 'Wajib diisi' : null;

  Widget _bagianBrand() {
    // Kategori utama sesuai jenis usaha; _d.kategoriId bisa kategori utama atau subkategorinya.
    final awal = _awal;
    final terpilih = awal?.cari(_d.kategoriId);
    final indukId = terpilih?.indukId ?? terpilih?.id;
    final kategori = awal?.utama(_d.jenis) ?? <Kategori>[];
    if (indukId != null && !kategori.any((k) => k.id == indukId)) {
      // Kategori lama tidak cocok dengan jenis yang dipilih.
      final lama = awal?.cari(indukId);
      if (lama != null) kategori.add(lama);
    }
    final sub = awal?.subDari(indukId) ?? <Kategori>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        InkWell(
          onTap: () async {
            final f = await _ambilGambar(maks: 800);
            if (f != null) setState(() => _d.logo = f);
          },
          borderRadius: BorderRadius.circular(12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 80,
              height: 80,
              child: _d.logo != null
                  ? Image.file(_d.logo!, fit: BoxFit.cover)
                  : _logoLama != null
                      ? GambarJaringan(_logoLama)
                      : Container(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.add_a_photo_outlined),
                            Text('Logo', style: TextStyle(fontSize: 12)),
                          ]),
                        ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama brand / usaha *'),
            validator: _wajib,
          ),
        ),
      ]),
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

  Widget _bagianIzin() {
    final jenisIzin = _awal?.jenisIzin ?? const ['NIB', 'PIRT', 'Sertifikat Halal', 'Lainnya'];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_d.izin.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('Cantumkan izin yang dimiliki (NIB, PIRT, Halal, BPOM, dll). Usaha tanpa izin tetap boleh didaftarkan.',
              style: TextStyle(fontSize: 13, color: Colors.black54)),
        ),
      for (final iz in _d.izin)
        Card(
          key: ObjectKey(iz),
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: jenisIzin.contains(iz.jenis) ? iz.jenis : 'Lainnya',
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jenis izin'),
                    items: [for (final j in jenisIzin) DropdownMenuItem(value: j, child: Text(j))],
                    onChanged: (v) => iz.jenis = v ?? iz.jenis,
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus izin',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _d.izin.remove(iz)),
                ),
              ]),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextFormField(
                  initialValue: iz.nomor,
                  decoration: const InputDecoration(labelText: 'Nomor izin *'),
                  onChanged: (v) => iz.nomor = v.trim(),
                  validator: (v) => _wajib(v, 3),
                ),
              ),
              const SizedBox(height: 4),
              Wrap(spacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TextButton.icon(
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text(iz.berlakuSampai == null ? 'Masa berlaku (opsional)' : 'Berlaku s/d ${iz.berlakuSampai}'),
                  onPressed: () async {
                    final skrg = DateTime.now();
                    final t = await showDatePicker(
                      context: context,
                      firstDate: DateTime(skrg.year - 5),
                      lastDate: DateTime(skrg.year + 30),
                      initialDate: iz.berlakuSampai != null ? DateTime.tryParse(iz.berlakuSampai!) ?? skrg : skrg,
                      helpText: 'Berlaku sampai',
                    );
                    if (t != null) {
                      setState(() => iz.berlakuSampai =
                          '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}');
                    }
                  },
                ),
                TextButton.icon(
                  icon: Icon(iz.dokumenBaru != null || iz.adaDokumen ? Icons.check_circle : Icons.upload_file, size: 18),
                  label: Text(iz.dokumenBaru != null
                      ? 'Foto dokumen dipilih'
                      : iz.adaDokumen
                          ? 'Dokumen terunggah · ganti'
                          : 'Foto dokumen izin'),
                  onPressed: () async {
                    final f = await _ambilGambar(maks: 2000);
                    if (f != null) setState(() => iz.dokumenBaru = f);
                  },
                ),
              ]),
            ]),
          ),
        ),
      OutlinedButton.icon(
        onPressed: () => setState(() => _d.izin.add(Izin(jenis: jenisIzin.first, nomor: ''))),
        icon: const Icon(Icons.add),
        label: const Text('Tambah perijinan'),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text('Foto dokumen izin hanya dilihat admin untuk verifikasi, tidak ditampilkan ke publik.',
            style: TextStyle(fontSize: 12, color: Colors.black54)),
      ),
    ]);
  }

  Widget _bagianLokasi() {
    final adaTitik = _d.lat != null && _d.lng != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextFormField(
        controller: _alamat,
        textCapitalization: TextCapitalization.sentences,
        maxLines: 2,
        decoration: const InputDecoration(labelText: 'Alamat lengkap *', hintText: 'Jalan, nomor, RT/RW, patokan'),
        validator: (v) => _wajib(v, 5),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: TextFormField(controller: _kel, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Kelurahan/Desa')),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(controller: _kec, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Kecamatan')),
        ),
      ]),
      const SizedBox(height: 12),
      Autocomplete<String>(
        initialValue: _kota.value,
        optionsBuilder: (v) {
          final q = v.text.toLowerCase();
          if (q.isEmpty) return const Iterable<String>.empty();
          return (_awal?.kota ?? []).where((k) => k.toLowerCase().contains(q));
        },
        onSelected: (v) => _kota.text = v,
        fieldViewBuilder: (c, ctrl, fokus, kirim) {
          return TextFormField(
            controller: ctrl,
            focusNode: fokus,
            onChanged: (v) => _kota.text = v,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Kota/Kabupaten *', hintText: 'mis. Kab. Sleman'),
            validator: (v) => _wajib(v, 3),
          );
        },
      ),
      const SizedBox(height: 12),
      TextFormField(controller: _prov, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Provinsi')),
      const SizedBox(height: 12),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(adaTitik ? Icons.location_on : Icons.location_off_outlined,
              color: adaTitik ? Theme.of(context).colorScheme.primary : null),
          title: Text(adaTitik ? 'Titik lokasi tersimpan' : 'Titik lokasi belum diambil'),
          subtitle: Text(adaTitik
              ? '${_d.lat!.toStringAsFixed(6)}, ${_d.lng!.toStringAsFixed(6)} · ketuk untuk cek di peta'
              : 'Ambil saat Anda berada di tempat usaha, agar pencari bisa melihat rute & jarak.'),
          onTap: adaTitik ? () => bukaPeta(lat: _d.lat, lng: _d.lng) : null,
        ),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: _cariGps ? null : _ambilGps,
            icon: _cariGps
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location),
            label: Text(adaTitik ? 'Ambil ulang dari GPS' : 'Ambil lokasi dari GPS'),
          ),
        ),
        if (adaTitik) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Hapus titik',
            onPressed: () => setState(() {
              _d.lat = null;
              _d.lng = null;
            }),
            icon: const Icon(Icons.close),
          ),
        ],
      ]),
    ]);
  }

  Widget _bagianFoto() {
    final maks = _awal?.maksFoto ?? 6;
    Widget kotak({required Widget anak, required VoidCallback onHapus}) => Stack(children: [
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
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$_jumlahFoto / $maks foto. Foto pertama menjadi sampul.', style: const TextStyle(fontSize: 13, color: Colors.black54)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in _fotoLama)
          kotak(
            anak: GambarJaringan(f.url),
            onHapus: () => setState(() {
              _fotoLama.remove(f);
              _d.hapusFoto.add(f.id);
            }),
          ),
        for (final f in _d.fotoBaru)
          kotak(anak: Image.file(f, fit: BoxFit.cover), onHapus: () => setState(() => _d.fotoBaru.remove(f))),
        if (_jumlahFoto < maks)
          InkWell(
            onTap: _tambahFoto,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Theme.of(context).colorScheme.outline),
              ),
              child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.add_photo_alternate_outlined),
                Text('Tambah', style: TextStyle(fontSize: 12)),
              ]),
            ),
          ),
      ]),
    ]);
  }
}
