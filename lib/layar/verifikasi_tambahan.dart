import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../widget.dart';
import 'info.dart';
import 'promo.dart';

/// Minta alasan (wajib) lewat dialog. Mengembalikan null bila dibatalkan.
Future<String?> mintaAlasan(BuildContext context, String judul, String tombol) async {
  final c = TextEditingController();
  final hasil = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(judul),
      content: TextField(
        controller: c,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        maxLength: 200,
        decoration: const InputDecoration(labelText: 'Alasan *'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (c.text.trim().isNotEmpty) Navigator.pop(d, c.text.trim());
          },
          child: Text(tombol),
        ),
      ],
    ),
  );
  c.dispose();
  return hasil;
}

// ================================================================ pendaftar baru

/// Pendaftar baru di kelompok subadmin: setujui atau tolak (tercatat di log).
class TabPendaftar extends StatefulWidget {
  const TabPendaftar({super.key});

  @override
  State<TabPendaftar> createState() => _TabPendaftarState();
}

class _TabPendaftarState extends State<TabPendaftar> with AutomaticKeepAliveClientMixin {
  String _status = 'menunggu';
  final List<Anggota> _data = [];
  bool _adaLagi = false;
  bool _memuat = true;
  String? _galat;
  int _hal = 1;
  final Set<int> _diproses = {};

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
      final (daftar, adaLagi) = await Api.i.pendaftarKelompok(status: _status, hal: _hal);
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

  Future<void> _putuskan(Anggota a, bool setuju) async {
    String catatan = '';
    if (!setuju) {
      final c = await mintaAlasan(context, 'Tolak ${a.nama}?', 'Tolak');
      if (c == null) return;
      catatan = c;
    }
    setState(() => _diproses.add(a.id));
    try {
      final pesan = await Api.i.putuskanPendaftar(a.id, setuju ? 'setujui' : 'tolak', catatan);
      if (!mounted) return;
      tampilPesan(context, pesan);
      setState(() => _data.removeWhere((x) => x.id == a.id));
    } catch (e) {
      if (mounted) tampilPesan(context, e.toString());
    } finally {
      if (mounted) setState(() => _diproses.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Row(children: [
          for (final s in const [('menunggu', 'Menunggu'), ('ditolak', 'Ditolak')])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(s.$2),
                selected: _status == s.$1,
                onSelected: (_) {
                  _status = s.$1;
                  _muat();
                },
              ),
            ),
        ]),
      ),
      Expanded(child: RefreshIndicator(onRefresh: _muat, child: _isi())),
    ]);
  }

  Widget _isi() {
    if (_memuat && _data.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_galat != null && _data.isEmpty) {
      return ListView(children: [
        PesanKosong(ikon: Icons.error_outline, judul: _galat!, aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi'))),
      ]);
    }
    if (_data.isEmpty) {
      return ListView(children: [
        PesanKosong(
          ikon: Icons.how_to_reg_outlined,
          judul: _status == 'menunggu' ? 'Tidak ada pendaftar baru' : 'Tidak ada pendaftar yang ditolak',
          keterangan: 'Anggota yang mendaftar dan memilih kelompok Anda muncul di sini.',
        ),
      ]);
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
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
        final a = _data[i];
        final sibuk = _diproses.contains(a.id);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(a.nama.isNotEmpty ? a.nama[0].toUpperCase() : '?')),
                title: Text(a.nama),
                subtitle: Text([
                  a.noHp,
                  a.pengusaha ? 'Pengusaha' : 'Umum',
                  if ((a.email ?? '').isNotEmpty) a.email!,
                ].join(' · ')),
                trailing: IconButton(
                  tooltip: 'Chat WhatsApp',
                  icon: const Icon(Icons.chat_outlined),
                  onPressed: () => launchUrl(Uri.parse('https://wa.me/${a.noHp}'), mode: LaunchMode.externalApplication),
                ),
              ),
              if (_status == 'ditolak' && (a.catatanDaftar ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('Alasan: ${a.catatanDaftar}', style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
                ),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (_status == 'menunggu')
                  TextButton(onPressed: sibuk ? null : () => _putuskan(a, false), child: const Text('Tolak')),
                const SizedBox(width: 8),
                FilledButton(onPressed: sibuk ? null : () => _putuskan(a, true), child: const Text('Setujui')),
              ]),
            ]),
          ),
        );
      },
    );
  }
}

// ================================================================ promo kelompok

/// Promo usaha di kelompok subadmin: turunkan bila tidak pantas, atau tayangkan lagi.
class TabPromoKelompok extends StatefulWidget {
  const TabPromoKelompok({super.key});

  @override
  State<TabPromoKelompok> createState() => _TabPromoKelompokState();
}

class _TabPromoKelompokState extends State<TabPromoKelompok> with AutomaticKeepAliveClientMixin {
  final List<Promo> _data = [];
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
      final (daftar, adaLagi) = await Api.i.promoKelompok(hal: _hal);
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

  Future<void> _atur(Promo p, String aksi) async {
    String catatan = '';
    if (aksi == 'turunkan') {
      final c = await mintaAlasan(context, 'Turunkan promo "${p.judul}"?', 'Turunkan');
      if (c == null) return;
      catatan = c;
    }
    try {
      final pesan = await Api.i.aturPromo(p.id, aksi, catatan);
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
        PesanKosong(ikon: Icons.local_offer_outlined, judul: 'Belum ada promo di kelompok Anda'),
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
        final p = _data[i];
        final bisa = !p.milikSendiri && p.keadaan != 'selesai';
        return BarisPromo(
          p: p,
          onTap: () => tampilPromo(context, p),
          ekor: !bisa
              ? (p.milikSendiri
                  ? const Padding(
                      padding: EdgeInsets.fromLTRB(0, 10, 10, 0),
                      child: Tooltip(message: 'Promo Anda sendiri', child: Icon(Icons.person, size: 18)),
                    )
                  : null)
              : PopupMenuButton<String>(
                  onSelected: (v) => _atur(p, v),
                  itemBuilder: (_) => [
                    if (p.status == 'diturunkan')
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

// ================================================================ lowongan kelompok

/// Lowongan usaha di kelompok subadmin: turunkan bila tidak pantas, atau tayangkan lagi.
class TabLowonganKelompok extends StatefulWidget {
  const TabLowonganKelompok({super.key});

  @override
  State<TabLowonganKelompok> createState() => _TabLowonganKelompokState();
}

class _TabLowonganKelompokState extends State<TabLowonganKelompok> with AutomaticKeepAliveClientMixin {
  final List<Lowongan> _data = [];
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
      final (daftar, adaLagi) = await Api.i.lowonganKelompok(hal: _hal);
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

  Future<void> _atur(Lowongan p, String aksi) async {
    String catatan = '';
    if (aksi == 'turunkan') {
      final c = await mintaAlasan(context, 'Turunkan lowongan "${p.posisi}"?', 'Turunkan');
      if (c == null) return;
      catatan = c;
    }
    try {
      final pesan = await Api.i.aturLowongan(p.id, aksi, catatan);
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
        PesanKosong(ikon: Icons.work_outline, judul: 'Belum ada lowongan di kelompok Anda'),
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
        final p = _data[i];
        final bisa = !p.milikSendiri && p.keadaan != 'selesai';
        return KartuLowongan(
          l: p,
          tampilKeadaan: true,
          onTap: () => tampilLowongan(context, p, tombol: false),
          ekor: !bisa
              ? (p.milikSendiri
                  ? const Padding(
                      padding: EdgeInsets.fromLTRB(0, 10, 10, 0),
                      child: Tooltip(message: 'Lowongan Anda sendiri', child: Icon(Icons.person, size: 18)),
                    )
                  : null)
              : PopupMenuButton<String>(
                  onSelected: (v) => _atur(p, v),
                  itemBuilder: (_) => [
                    if (p.status == 'diturunkan')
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
