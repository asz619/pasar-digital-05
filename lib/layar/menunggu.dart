import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'beranda.dart';
import 'masuk.dart';

/// Layar untuk pendaftar yang belum disetujui subadmin kelompoknya (atau ditolak).
class LayarMenunggu extends StatefulWidget {
  const LayarMenunggu({super.key});

  @override
  State<LayarMenunggu> createState() => _LayarMenungguState();
}

class _LayarMenungguState extends State<LayarMenunggu> {
  bool _proses = false;

  Future<void> _cekLagi() async {
    setState(() => _proses = true);
    try {
      final s = await Api.i.segarkanSaya();
      if (!mounted) return;
      if (s.disetujui) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Beranda()));
        return;
      }
      tampilPesan(context, s.statusDaftar == 'ditolak' ? 'Pendaftaran Anda ditolak.' : 'Belum diverifikasi. Coba lagi nanti.');
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      if (!Api.i.sudahMasuk) {
        _keLogin();
        return;
      }
      tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  void _keLogin() {
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LayarMasuk()), (_) => false);
  }

  Future<void> _keluar() async {
    await Api.i.keluar();
    if (mounted) _keLogin();
  }

  @override
  Widget build(BuildContext context) {
    final s = Api.i.saya;
    if (s == null) return const SizedBox.shrink();
    final ditolak = s.statusDaftar == 'ditolak';
    final teks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pasar Digital 05')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Icon(ditolak ? Icons.block : Icons.hourglass_top, size: 72, color: ditolak ? Colors.red.shade300 : Colors.amber.shade700),
          const SizedBox(height: 16),
          Text(
            ditolak ? 'Pendaftaran ditolak' : 'Menunggu verifikasi',
            textAlign: TextAlign.center,
            style: teks.headlineSmall,
          ),
          const SizedBox(height: 12),
          Text(
            ditolak
                ? 'Subadmin Kelompok ${s.kelompok} menolak pendaftaran Anda.'
                : 'Halo ${s.nama}, pendaftaran Anda di Kelompok ${s.kelompok} sedang diperiksa subadmin kelompok. '
                    'Setelah disetujui, Anda bisa mencari dan memasang usaha.',
            textAlign: TextAlign.center,
          ),
          if (ditolak && (s.catatanDaftar ?? '').isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              color: const Color(0xFFFDE2E1),
              child: ListTile(leading: const Icon(Icons.feedback_outlined), title: Text(s.catatanDaftar!), subtitle: const Text('Alasan dari subadmin')),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            ditolak
                ? 'Bila salah pilih kelompok atau ada data yang keliru, hubungi subadmin kelompok Anda atau Admin grup.'
                : 'Beri tahu subadmin kelompok Anda bahwa Anda sudah mendaftar agar lebih cepat diproses.',
            textAlign: TextAlign.center,
            style: teks.bodySmall,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _proses ? null : _cekLagi,
            icon: const Icon(Icons.refresh),
            label: const Text('Cek status lagi'),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _keluar, child: const Text('Keluar')),
        ],
      ),
    );
  }
}
