import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'barang.dart' show LayarBarangSaya;
import 'masuk.dart';

class LayarAkun extends StatefulWidget {
  final VoidCallback onBerubah;
  const LayarAkun({super.key, required this.onBerubah});

  @override
  State<LayarAkun> createState() => _LayarAkunState();
}

class _LayarAkunState extends State<LayarAkun> {
  Future<void> _ubahProfil() async {
    final s = Api.i.saya!;
    final nama = TextEditingController(text: s.nama);
    final email = TextEditingController(text: s.email ?? '');
    final username = TextEditingController(text: s.username ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ubah profil'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nama, decoration: const InputDecoration(labelText: 'Nama')),
          const SizedBox(height: 12),
          TextField(
            controller: username,
            keyboardType: TextInputType.visiblePassword,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Username (untuk masuk)', helperText: 'Huruf kecil, angka, titik, garis bawah'),
          ),
          const SizedBox(height: 12),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (opsional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final u = username.text.trim().toLowerCase();
      await Api.i.ubahProfil(nama: nama.text.trim(), email: email.text.trim(), username: u == (s.username ?? '') ? null : u);
      setState(() {});
      widget.onBerubah();
      if (mounted) tampilPesan(context, 'Profil disimpan.');
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _gantiPassword() async {
    final lama = TextEditingController();
    final baru = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ganti password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: lama, obscureText: true, decoration: const InputDecoration(labelText: 'Password lama')),
          const SizedBox(height: 12),
          TextField(controller: baru, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru (min. 6)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final s = Api.i.saya!;
      await Api.i.ubahProfil(nama: s.nama, email: s.email ?? '', passwordLama: lama.text, passwordBaru: baru.text);
      if (mounted) tampilPesan(context, 'Password diganti.');
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _jadiPengusaha() async {
    try {
      final s = Api.i.saya!;
      await Api.i.ubahProfil(nama: s.nama, email: s.email ?? '', peran: 'pengusaha');
      setState(() {});
      widget.onBerubah();
      if (mounted) tampilPesan(context, 'Akun Anda kini Pengusaha. Daftarkan usaha di tab Usaha Saya.');
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    }
  }

  Future<void> _keluar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await Api.i.keluar();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LayarMasuk()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = Api.i.saya;
    if (s == null) return const SizedBox.shrink();
    final w = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: ListView(children: [
        const SizedBox(height: 12),
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: w.primaryContainer,
            child: Text(s.nama.isNotEmpty ? s.nama[0].toUpperCase() : '?', style: TextStyle(fontSize: 28, color: w.onPrimaryContainer)),
          ),
        ),
        const SizedBox(height: 8),
        Center(child: Text(s.nama, style: Theme.of(context).textTheme.titleLarge)),
        Center(child: Text([if ((s.username ?? '').isNotEmpty) '@${s.username}', s.noHp].join(' · '))),
        const SizedBox(height: 6),
        Center(
          child: Wrap(spacing: 8, children: [
            Chip(
              avatar: Icon(s.pengusaha ? Icons.store : Icons.search, size: 18),
              label: Text(s.pengusaha ? 'Pengusaha' : 'Pencari produk & jasa'),
            ),
            Chip(avatar: const Icon(Icons.groups_outlined, size: 18), label: Text('Kelompok ${s.kelompok}')),
            if (s.subadmin) const Chip(avatar: Icon(Icons.fact_check_outlined, size: 18), label: Text('Subadmin')),
          ]),
        ),
        const Divider(height: 32),
        if (!s.pengusaha)
          ListTile(
            leading: const Icon(Icons.add_business_outlined),
            title: const Text('Saya juga punya usaha'),
            subtitle: const Text('Ubah akun menjadi Pengusaha'),
            onTap: _jadiPengusaha,
          ),
        ListTile(
          leading: const Icon(Icons.sell_outlined),
          title: const Text('Barang bekas saya'),
          subtitle: const Text('Jual barang layak pakai ke sesama anggota'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LayarBarangSaya())),
        ),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Ubah profil'),
          subtitle: Text((s.username ?? '').isEmpty ? 'Buat username agar bisa masuk tanpa nomor HP' : (s.email ?? 'Email belum diisi')),
          onTap: _ubahProfil,
        ),
        ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Ganti password'), onTap: _gantiPassword),
        ListTile(leading: const Icon(Icons.logout), title: const Text('Keluar'), onTap: _keluar),
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Pasar Digital 05 · aplikasi internal grup', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
        ),
      ]),
    );
  }
}
