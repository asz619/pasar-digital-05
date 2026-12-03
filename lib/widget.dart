import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'layar/ulasan.dart' show LabelRating;

/// Wilayah terpilih di pencarian: provinsi saja (kota kosong), kabupaten/kota, atau semua (keduanya kosong).
typedef Wilayah = ({String provinsi, String kota});

String labelWilayah(Wilayah w) => w.kota.isNotEmpty ? w.kota : (w.provinsi.isNotEmpty ? w.provinsi : 'Wilayah');

/// Lembar pilihan wilayah: semua, satu provinsi, atau satu kabupaten/kota (dengan jumlah usaha bila diketahui).
/// Mengembalikan null bila ditutup tanpa memilih.
Future<Wilayah?> pilihWilayah(BuildContext context, DataAwal awal, Wilayah sekarang, {bool tampilJumlah = true}) {
  final w = Theme.of(context).colorScheme;
  int jumlahProv(String p) => (awal.wilayah[p] ?? const []).fold(0, (n, k) => n + (awal.jumlahKota[k] ?? 0));
  Widget? centang(bool ya) => ya ? Icon(Icons.check, color: w.primary) : null;
  return showModalBottomSheet<Wilayah>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (_, gulir) => ListView(controller: gulir, children: [
        ListTile(
          leading: const Icon(Icons.public),
          title: const Text('Semua wilayah'),
          trailing: centang(sekarang.provinsi.isEmpty && sekarang.kota.isEmpty),
          onTap: () => Navigator.pop(c, (provinsi: '', kota: '')),
        ),
        for (final p in awal.wilayah.keys) ...[
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: Text(p, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(tampilJumlah ? 'Seluruh provinsi · ${jumlahProv(p)} usaha' : 'Seluruh provinsi'),
            trailing: centang(sekarang.provinsi == p && sekarang.kota.isEmpty),
            onTap: () => Navigator.pop(c, (provinsi: p, kota: '')),
          ),
          for (final k in awal.wilayah[p]!)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(left: 56, right: 16),
              title: Text(k, style: TextStyle(color: !tampilJumlah || (awal.jumlahKota[k] ?? 0) > 0 ? null : Colors.black38)),
              subtitle: tampilJumlah ? Text('${awal.jumlahKota[k] ?? 0} usaha') : null,
              trailing: centang(sekarang.kota == k),
              onTap: () => Navigator.pop(c, (provinsi: p, kota: k)),
            ),
        ],
      ]),
    ),
  );
}

/// Quotes dari Admin di atas beranda (maks. 2).
class PitaKutipan extends StatelessWidget {
  final List<Kutipan> kutipan;
  const PitaKutipan({super.key, required this.kutipan});

  @override
  Widget build(BuildContext context) {
    if (kutipan.isEmpty) return const SizedBox.shrink();
    final w = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Column(children: [
        for (final k in kutipan)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
            decoration: BoxDecoration(
              color: w.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border(left: BorderSide(color: w.primary, width: 4)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.format_quote, color: w.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(k.teks, style: teks.bodyMedium?.copyWith(fontStyle: FontStyle.italic, height: 1.35)),
                  if (k.oleh.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('— ${k.oleh}', style: teks.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}

void tampilPesan(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

/// URL thumbnail foto unggahan: .../uploads/{folder}/thumb/{file} (dibuat server, sisi terpanjang 480 px).
/// URL lain dikembalikan apa adanya.
String urlThumb(String url) {
  final i = url.lastIndexOf('/');
  if (i < 0 || !url.contains('/uploads/') || url.contains('/thumb/')) return url;
  return '${url.substring(0, i)}/thumb${url.substring(i)}';
}

/// Foto dari server, tersimpan di HP (cache) supaya tidak diunduh ulang setiap aplikasi dibuka.
/// Kotak kecil (sisi terpanjang <= 200) memakai thumbnail; bila thumbnail belum ada, jatuh ke foto asli.
class GambarJaringan extends StatelessWidget {
  final String? url;
  final double? lebar;
  final double? tinggi;
  final IconData ikon;

  /// Paksa pakai / tidak pakai thumbnail. Bawaan: thumbnail bila lebar & tinggi <= 200.
  final bool? kecil;
  const GambarJaringan(this.url, {super.key, this.lebar, this.tinggi, this.ikon = Icons.storefront, this.kecil});

  @override
  Widget build(BuildContext context) {
    final kosong = Container(
      width: lebar,
      height: tinggi,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(ikon, color: Colors.black26, size: 36),
    );
    if (url == null) return kosong;
    Widget gambar(String u, Widget Function() gagal) => CachedNetworkImage(
          imageUrl: u,
          width: lebar,
          height: tinggi,
          fit: BoxFit.cover,
          fadeInDuration: const Duration(milliseconds: 150),
          placeholder: (_, __) => kosong,
          errorWidget: (_, __, ___) => gagal(),
        );
    final pakaiThumb = kecil ?? (lebar != null && tinggi != null && lebar! <= 200 && tinggi! <= 200);
    final thumb = pakaiThumb ? urlThumb(url!) : url!;
    if (thumb == url) return gambar(url!, () => kosong);
    return gambar(thumb, () => gambar(url!, () => kosong));
  }
}

/// Foto ukuran asli untuk penampil layar penuh (bisa diperbesar), ikut tersimpan di cache HP.
/// Buka satu gambar layar penuh (latar hitam, bisa dicubit untuk memperbesar & digeser).
void bukaGambarPenuh(BuildContext context, String url) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: InteractiveViewer(maxScale: 5, child: Center(child: GambarPenuh(url))),
        ),
      ),
    );

class GambarPenuh extends StatelessWidget {
  final String url;
  const GambarPenuh(this.url, {super.key});

  @override
  Widget build(BuildContext context) => CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
        errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
      );
}

class LencanaStatus extends StatelessWidget {
  final String status;
  const LencanaStatus(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final warna = switch (status) {
      'disetujui' => (const Color(0xFFD4F4E2), const Color(0xFF0B6E4F)),
      'menunggu' => (const Color(0xFFFFF3CD), const Color(0xFF7A5A00)),
      'revisi' => (const Color(0xFFE0ECFF), const Color(0xFF1D4ED8)),
      'ditolak' => (const Color(0xFFFDE2E1), const Color(0xFFB42318)),
      _ => (const Color(0xFFE5E7EB), const Color(0xFF4B5563)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: warna.$1, borderRadius: BorderRadius.circular(10)),
      child: Text(labelStatus[status] ?? status,
          style: TextStyle(color: warna.$2, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class KartuUsaha extends StatelessWidget {
  final Usaha usaha;
  final VoidCallback onTap;
  final Widget? ekor;
  final bool tampilStatus;
  const KartuUsaha({super.key, required this.usaha, required this.onTap, this.ekor, this.tampilStatus = false});

  @override
  Widget build(BuildContext context) {
    final u = usaha;
    final teks = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GambarJaringan(u.gambar, lebar: 96, tinggi: 96),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.namaBrand, maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.titleMedium),
                    const SizedBox(height: 2),
                    Text('${labelJenis[u.jenis] ?? u.jenis}${u.kategori != null ? ' · ${u.kategori}' : ''}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: teks.bodySmall),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.place_outlined, size: 14, color: Colors.black54),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          [if (u.kecamatan != null && u.kecamatan!.isNotEmpty) u.kecamatan!, u.kota].join(', ') +
                              (u.jarakKm != null ? ' · ${u.jarakKm!.toStringAsFixed(1)} km' : ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: teks.bodySmall,
                        ),
                      ),
                    ]),
                    if (u.jmlUlasan > 0) ...[
                      const SizedBox(height: 4),
                      LabelRating(rating: u.rating, jumlah: u.jmlUlasan),
                    ],
                    if (tampilStatus) ...[
                      const SizedBox(height: 6),
                      LencanaStatus(u.status),
                    ],
                  ],
                ),
              ),
            ),
            if (ekor != null) ekor!,
          ],
        ),
      ),
    );
  }
}

class PesanKosong extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String? keterangan;
  final Widget? aksi;
  const PesanKosong({super.key, required this.ikon, required this.judul, this.keterangan, this.aksi});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(ikon, size: 56, color: Colors.black26),
          const SizedBox(height: 12),
          Text(judul, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          if (keterangan != null) ...[
            const SizedBox(height: 6),
            Text(keterangan!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (aksi != null) ...[const SizedBox(height: 16), aksi!],
        ]),
      ),
    );
  }
}
