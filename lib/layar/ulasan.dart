import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'info.dart' show tglInfo;

// Rating (1-5 bintang) & ulasan usaha dari anggota lain.

const Color warnaBintang = Color(0xFFF5A623);

/// Deret bintang untuk nilai 0-5 (boleh pecahan, dibulatkan ke setengah bintang).
class DeretBintang extends StatelessWidget {
  final double nilai;
  final double ukuran;
  const DeretBintang(this.nilai, {super.key, this.ukuran = 16});

  @override
  Widget build(BuildContext context) {
    final setengah = (nilai * 2).round() / 2;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          setengah >= i ? Icons.star : (setengah >= i - 0.5 ? Icons.star_half : Icons.star_border),
          size: ukuran,
          color: warnaBintang,
        ),
    ]);
  }
}

/// "★ 4,5 (12)" ringkas untuk kartu usaha.
class LabelRating extends StatelessWidget {
  final double? rating;
  final int jumlah;
  const LabelRating({super.key, required this.rating, required this.jumlah});

  @override
  Widget build(BuildContext context) {
    if (rating == null || jumlah == 0) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.star, size: 15, color: warnaBintang),
      const SizedBox(width: 2),
      Text(teksRating(rating!), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      Text(' ($jumlah)', style: const TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }
}

String teksRating(double r) => r.toStringAsFixed(1).replaceAll('.', ',');

const _artiBintang = {1: 'Sangat kurang', 2: 'Kurang', 3: 'Cukup', 4: 'Bagus', 5: 'Sangat bagus'};

/// Lembar beri/ubah penilaian. Mengembalikan ringkasan terbaru bila tersimpan atau dihapus.
Future<RingkasanUlasan?> bukaFormUlasan(BuildContext context, {required int usahaId, required String namaBrand, UlasanItem? lama}) {
  return showModalBottomSheet<RingkasanUlasan>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FormUlasan(usahaId: usahaId, namaBrand: namaBrand, lama: lama),
  );
}

class _FormUlasan extends StatefulWidget {
  final int usahaId;
  final String namaBrand;
  final UlasanItem? lama;
  const _FormUlasan({required this.usahaId, required this.namaBrand, this.lama});

  @override
  State<_FormUlasan> createState() => _FormUlasanState();
}

class _FormUlasanState extends State<_FormUlasan> {
  late int _bintang = widget.lama?.bintang ?? 0;
  late final _komentar = TextEditingController(text: widget.lama?.komentar ?? '');
  bool _proses = false;

  @override
  void dispose() {
    _komentar.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_bintang == 0) {
      tampilPesan(context, 'Pilih jumlah bintang dulu.');
      return;
    }
    setState(() => _proses = true);
    try {
      final (pesan, ringkasan) = await Api.i.simpanUlasan(widget.usahaId, _bintang, _komentar.text.trim());
      if (!mounted) return;
      tampilPesan(context, pesan);
      Navigator.pop(context, ringkasan);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  Future<void> _hapus() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus penilaian Anda?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _proses = true);
    try {
      final ringkasan = await Api.i.hapusUlasan(widget.usahaId);
      if (!mounted) return;
      tampilPesan(context, 'Penilaian dihapus.');
      Navigator.pop(context, ringkasan);
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.lama == null ? 'Nilai ${widget.namaBrand}' : 'Ubah penilaian', style: teks.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        const Text('Berdasarkan pengalaman Anda membeli produk atau memakai jasanya.', textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 5; i++)
            IconButton(
              iconSize: 40,
              onPressed: _proses ? null : () => setState(() => _bintang = i),
              icon: Icon(_bintang >= i ? Icons.star : Icons.star_border, color: warnaBintang),
            ),
        ]),
        Text(_artiBintang[_bintang] ?? 'Ketuk bintang', textAlign: TextAlign.center, style: teks.titleSmall),
        const SizedBox(height: 12),
        TextField(
          controller: _komentar,
          minLines: 2,
          maxLines: 5,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Ulasan (opsional)',
            hintText: 'Rasa, kualitas, pelayanan, ketepatan waktu…',
            alignLabelWithHint: true,
          ),
        ),
        if (widget.lama?.status == 'diturunkan')
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Ulasan ini sedang diturunkan Admin: ${widget.lama!.catatan ?? ''}',
                style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
          ),
        FilledButton(
          onPressed: _proses ? null : _simpan,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: _proses
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kirim penilaian'),
        ),
        if (widget.lama != null)
          TextButton.icon(
            onPressed: _proses ? null : _hapus,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Hapus penilaian saya'),
          ),
      ]),
    );
  }
}

/// Satu ulasan dalam daftar.
class BarisUlasan extends StatelessWidget {
  final UlasanItem r;
  final bool milikSaya;
  const BarisUlasan(this.r, {super.key, this.milikSaya = false});

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: w.secondaryContainer,
          child: Text(r.nama.isNotEmpty ? r.nama[0].toUpperCase() : '?', style: TextStyle(color: w.onSecondaryContainer)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(milikSaya ? '${r.nama} (Anda)' : r.nama,
                    style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Text(tglInfo(r.waktu), style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
            DeretBintang(r.bintang.toDouble(), ukuran: 14),
            if (r.komentar.isNotEmpty) ...[const SizedBox(height: 2), Text(r.komentar)],
          ]),
        ),
      ]),
    );
  }
}

/// Bagian "Rating & ulasan" di detail usaha.
class BagianUlasan extends StatefulWidget {
  final int usahaId;
  final String namaBrand;
  final RingkasanUlasan ringkasan;
  final bool bolehMenilai;
  const BagianUlasan({super.key, required this.usahaId, required this.namaBrand, required this.ringkasan, required this.bolehMenilai});

  @override
  State<BagianUlasan> createState() => _BagianUlasanState();
}

class _BagianUlasanState extends State<BagianUlasan> {
  late RingkasanUlasan _r = widget.ringkasan;

  Future<void> _nilai() async {
    final hasil = await bukaFormUlasan(context, usahaId: widget.usahaId, namaBrand: widget.namaBrand, lama: _r.saya);
    if (hasil != null && mounted) setState(() => _r = hasil);
  }

  @override
  Widget build(BuildContext context) {
    final teks = Theme.of(context).textTheme;
    final saya = _r.saya;
    // Ulasan saya ditampilkan terpisah di atas; jangan diulang di daftar terbaru.
    final terbaru = _r.terbaru.where((u) => u.id != saya?.id).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Rating & ulasan anggota', style: teks.titleMedium),
      const SizedBox(height: 8),
      if (_r.jumlah == 0)
        const Text('Belum ada penilaian.', style: TextStyle(color: Colors.black54))
      else
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Column(children: [
            Text(teksRating(_r.rata ?? 0), style: teks.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
            DeretBintang(_r.rata ?? 0),
            const SizedBox(height: 2),
            Text('${_r.jumlah} ulasan', style: teks.bodySmall),
          ]),
          const SizedBox(width: 20),
          Expanded(
            child: Column(children: [
              for (var b = 5; b >= 1; b--)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1.5),
                  child: Row(children: [
                    SizedBox(width: 12, child: Text('$b', style: teks.bodySmall)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _r.jumlah == 0 ? 0 : (_r.sebaran[b] ?? 0) / _r.jumlah,
                          minHeight: 8,
                          color: warnaBintang,
                          backgroundColor: Colors.black12,
                        ),
                      ),
                    ),
                    SizedBox(width: 28, child: Text('${_r.sebaran[b] ?? 0}', textAlign: TextAlign.right, style: teks.bodySmall)),
                  ]),
                ),
            ]),
          ),
        ]),
      const SizedBox(height: 8),
      if (saya != null) ...[
        BarisUlasan(saya, milikSaya: true),
        if (saya.status == 'diturunkan')
          Text('Ulasan Anda diturunkan Admin: ${saya.catatan ?? ''}', style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12)),
      ],
      if (widget.bolehMenilai)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _nilai,
            icon: Icon(saya == null ? Icons.star_outline : Icons.edit_outlined),
            label: Text(saya == null ? 'Beri penilaian' : 'Ubah penilaian saya'),
          ),
        ),
      for (final u in terbaru) BarisUlasan(u),
      if (_r.jumlah > terbaru.length + (saya != null && saya.status == 'tayang' ? 1 : 0))
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => LayarSemuaUlasan(usahaId: widget.usahaId, namaBrand: widget.namaBrand, idSaya: saya?.id)),
          ),
          child: Text('Lihat semua ${_r.jumlah} ulasan'),
        ),
    ]);
  }
}

class LayarSemuaUlasan extends StatefulWidget {
  final int usahaId;
  final String namaBrand;
  final int? idSaya;
  const LayarSemuaUlasan({super.key, required this.usahaId, required this.namaBrand, this.idSaya});

  @override
  State<LayarSemuaUlasan> createState() => _LayarSemuaUlasanState();
}

class _LayarSemuaUlasanState extends State<LayarSemuaUlasan> {
  final List<UlasanItem> _data = [];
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
      final (daftar, adaLagi, _) = await Api.i.daftarUlasan(widget.usahaId, hal: _hal);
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
      isi = PesanKosong(ikon: Icons.wifi_off, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')));
    } else if (_data.isEmpty) {
      isi = const PesanKosong(ikon: Icons.star_border, judul: 'Belum ada ulasan');
    } else {
      isi = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: _data.length + (_adaLagi ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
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
          return BarisUlasan(_data[i], milikSaya: _data[i].id == widget.idSaya);
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Ulasan ${widget.namaBrand}')),
      body: RefreshIndicator(onRefresh: _muat, child: isi),
    );
  }
}
