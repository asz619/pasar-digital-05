import 'package:flutter/material.dart';

import 'api.dart';

void tampilPesan(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

class GambarJaringan extends StatelessWidget {
  final String? url;
  final double? lebar;
  final double? tinggi;
  final IconData ikon;
  const GambarJaringan(this.url, {super.key, this.lebar, this.tinggi, this.ikon = Icons.storefront});

  @override
  Widget build(BuildContext context) {
    final kosong = Container(
      width: lebar,
      height: tinggi,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(ikon, color: Colors.black26, size: 36),
    );
    if (url == null) return kosong;
    return Image.network(
      url!,
      width: lebar,
      height: tinggi,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => kosong,
      loadingBuilder: (c, w, p) => p == null ? w : kosong,
    );
  }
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
