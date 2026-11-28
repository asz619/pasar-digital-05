import 'package:flutter/material.dart';

import '../api.dart';
import '../widget.dart';
import 'beranda.dart';
import 'menunggu.dart';

class LayarMasuk extends StatefulWidget {
  const LayarMasuk({super.key});

  @override
  State<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends State<LayarMasuk> {
  bool _daftar = false;
  bool _proses = false;
  bool _lihatPass = false;
  String _peran = 'umum';
  int? _kelompok;
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _login = TextEditingController(); // masuk: username atau nomor HP
  final _username = TextEditingController();
  final _hp = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  // Alasan keluar otomatis (mis. 2 menit tidak aktif), ditampilkan sekali.
  final String? _pesanKeluar = Api.i.pesanKeluar;

  // Ingat password: hanya berlaku Api.batasIngat kali masuk, lalu wajib mengetik ulang.
  bool _ingat = false;
  String? _loginTersimpan;
  String? _passTersimpan;
  int _sisa = 0;

  /// Masuk memakai password yang diingat (belum diubah pengguna).
  bool get _pakaiTersimpan =>
      _passTersimpan != null && _pass.text == _passTersimpan && _login.text.trim() == _loginTersimpan;

  @override
  void initState() {
    super.initState();
    Api.i.pesanKeluar = null;
    _muatTersimpan();
  }

  Future<void> _muatTersimpan() async {
    final a = await Api.i.akunTersimpan();
    if (!mounted || a == null) return;
    setState(() {
      _ingat = true;
      _loginTersimpan = a.login;
      _passTersimpan = a.password;
      _sisa = a.sisa;
      _login.text = a.login;
      _pass.text = a.password;
      _lihatPass = false;
    });
  }

  void _hapusTersimpan() {
    Api.i.lupakanAkun();
    setState(() {
      _loginTersimpan = null;
      _passTersimpan = null;
      _sisa = 0;
      _pass.clear();
    });
  }

  @override
  void dispose() {
    for (final c in [_nama, _login, _username, _hp, _email, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _proses = true);
    try {
      if (_daftar) {
        await Api.i.daftar(
          nama: _nama.text.trim(),
          username: _username.text.trim().toLowerCase(),
          noHp: _hp.text.trim(),
          email: _email.text.trim(),
          password: _pass.text,
          peran: _peran,
          kelompok: _kelompok!,
        );
      } else {
        final login = _login.text.trim();
        final pakai = _pakaiTersimpan;
        try {
          await Api.i.masuk(login, _pass.text);
        } on GalatApi catch (e) {
          // Password yang diingat ditolak (mis. sudah direset admin): lupakan agar tidak dicoba terus.
          if (pakai && e.kode == 401 && mounted) _hapusTersimpan();
          rethrow;
        }
        if (!_ingat) {
          await Api.i.lupakanAkun();
        } else if (pakai) {
          final sisa = await Api.i.pakaiAkunTersimpan();
          if (sisa == 0 && mounted) {
            tampilPesan(context, 'Password tersimpan sudah dipakai ${Api.batasIngat} kali. Lain kali ketik password lagi.');
          }
        } else {
          await Api.i.ingatAkun(login, _pass.text);
        }
      }
      if (!mounted) return;
      // Pendaftar baru menunggu verifikasi subadmin kelompoknya dulu.
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => (Api.i.saya?.disetujui ?? false) ? const Beranda() : const LayarMenunggu()));
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_pesanKeluar != null) ...[
                    Card(
                      color: const Color(0xFFFFF3CD),
                      child: ListTile(leading: const Icon(Icons.lock_clock_outlined), title: Text(_pesanKeluar)),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset('grafis/ikon-512.png', width: 88, height: 88, semanticLabel: 'Logo Pasar Digital 05'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Pasar Digital 05',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Direktori usaha produk & jasa anggota',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Masuk')),
                      ButtonSegment(value: true, label: Text('Daftar')),
                    ],
                    selected: {_daftar},
                    onSelectionChanged: (s) {
                      // Tutup papan ketik dulu agar kolom berikutnya membuka papan ketik yang sesuai.
                      FocusScope.of(context).unfocus();
                      setState(() => _daftar = s.first);
                    },
                  ),
                  const SizedBox(height: 20),
                  if (_daftar) ...[
                    // Setiap kolom diberi key: tanpa ini, kolom Nama yang muncul saat beralih ke Daftar
                    // memakai ulang kolom Nomor HP beserta papan ketik angkanya.
                    TextFormField(
                      key: const ValueKey('nama'),
                      controller: _nama,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nama lengkap', prefixIcon: Icon(Icons.person_outline)),
                      validator: (v) => (v ?? '').trim().length < 3 ? 'Nama minimal 3 huruf' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('username'),
                      controller: _username,
                      keyboardType: TextInputType.visiblePassword, // papan ketik huruf tanpa koreksi otomatis
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Username (untuk masuk)',
                        prefixIcon: Icon(Icons.alternate_email),
                        helperText: 'Huruf kecil, angka, titik, atau garis bawah. Contoh: budi.santoso',
                      ),
                      validator: (v) {
                        final u = (v ?? '').trim().toLowerCase();
                        if (!RegExp(r'^[a-z0-9._]{3,30}$').hasMatch(u)) return '3–30 karakter: huruf kecil, angka, titik, garis bawah';
                        if (!RegExp(r'[a-z]').hasMatch(u)) return 'Harus ada hurufnya';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('hp'),
                      controller: _hp,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Nomor HP / WhatsApp', prefixIcon: Icon(Icons.phone_outlined)),
                      validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10 ? 'Nomor HP tidak valid' : null,
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    TextFormField(
                      key: const ValueKey('login'),
                      controller: _login,
                      keyboardType: TextInputType.visiblePassword,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Username atau nomor HP', prefixIcon: Icon(Icons.person_outline)),
                      validator: (v) => (v ?? '').trim().length < 3 ? 'Isi username atau nomor HP' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_daftar) ...[
                    TextFormField(
                      key: const ValueKey('email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Email (opsional)', prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: const ValueKey('kelompok'),
                      value: _kelompok,
                      decoration: const InputDecoration(
                        labelText: 'Kelompok',
                        prefixIcon: Icon(Icons.groups_outlined),
                        helperText: 'Tanyakan nomor kelompok ke subadmin Anda. Hanya admin yang bisa mengubahnya nanti.',
                        helperMaxLines: 2,
                      ),
                      items: [
                        for (var k = 0; k <= kelompokMaks; k++) DropdownMenuItem(value: k, child: Text('Kelompok $k')),
                      ],
                      onChanged: (v) => setState(() => _kelompok = v),
                      validator: (v) => v == null ? 'Pilih kelompok' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    key: const ValueKey('password'),
                    controller: _pass,
                    obscureText: !_lihatPass,
                    keyboardType: TextInputType.visiblePassword,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      // Password yang diingat tidak bisa diintip; hanya bisa dihapus.
                      suffixIcon: !_daftar && _pakaiTersimpan
                          ? IconButton(
                              tooltip: 'Hapus password tersimpan',
                              icon: const Icon(Icons.close),
                              onPressed: _hapusTersimpan,
                            )
                          : IconButton(
                              icon: Icon(_lihatPass ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _lihatPass = !_lihatPass),
                            ),
                    ),
                    validator: (v) => (v ?? '').length < 6 ? 'Password minimal 6 karakter' : null,
                  ),
                  if (!_daftar)
                    CheckboxListTile(
                      value: _ingat,
                      onChanged: (v) => setState(() => _ingat = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                      title: const Text('Ingat password di HP ini'),
                      subtitle: Text(_pakaiTersimpan
                          ? 'Tersimpan · bisa dipakai $_sisa kali lagi, lalu wajib diketik ulang'
                          : 'Berlaku untuk ${Api.batasIngat} kali masuk, lalu wajib diketik ulang'),
                    ),
                  if (_daftar) ...[
                    const SizedBox(height: 20),
                    Text('Saya mendaftar sebagai', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    _PilihPeran(
                      judul: 'Pencari produk / jasa',
                      keterangan: 'Mencari usaha anggota lain',
                      ikon: Icons.search,
                      dipilih: _peran == 'umum',
                      onTap: () => setState(() => _peran = 'umum'),
                    ),
                    const SizedBox(height: 8),
                    _PilihPeran(
                      judul: 'Pengusaha',
                      keterangan: 'Mendaftarkan 1 usaha atau lebih (tetap bisa mencari juga)',
                      ikon: Icons.store_mall_directory_outlined,
                      dipilih: _peran == 'pengusaha',
                      onTap: () => setState(() => _peran = 'pengusaha'),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _proses ? null : _kirim,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    child: _proses
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_daftar ? 'Daftar' : 'Masuk'),
                  ),
                  if (!_daftar) ...[
                    const SizedBox(height: 12),
                    Text('Lupa password? Hubungi admin grup untuk direset.',
                        textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PilihPeran extends StatelessWidget {
  final String judul;
  final String keterangan;
  final IconData ikon;
  final bool dipilih;
  final VoidCallback onTap;
  const _PilihPeran({required this.judul, required this.keterangan, required this.ikon, required this.dipilih, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final w = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: dipilih ? w.primary : w.outlineVariant, width: dipilih ? 2 : 1),
          color: dipilih ? w.primaryContainer.withValues(alpha: .35) : null,
        ),
        child: Row(children: [
          Icon(ikon, color: dipilih ? w.primary : null),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(judul, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(keterangan, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          Icon(dipilih ? Icons.radio_button_checked : Icons.radio_button_off, color: dipilih ? w.primary : null),
        ]),
      ),
    );
  }
}
