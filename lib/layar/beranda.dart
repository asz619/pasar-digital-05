import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../notif.dart';
import 'akun.dart';
import 'cari.dart';
import 'info.dart';
import 'usaha_saya.dart';
import 'verifikasi.dart';

class Beranda extends StatefulWidget {
  const Beranda({super.key});

  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> with WidgetsBindingObserver {
  int _tab = 0;
  Timer? _berkala;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Notif.i.segarkan();
    // Angka notifikasi diperbarui tiap 5 menit selama aplikasi terbuka, dan setiap aplikasi dibuka lagi.
    _berkala = Timer.periodic(const Duration(minutes: 5), (_) => Notif.i.segarkan());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) Notif.i.segarkan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _berkala?.cancel();
    Notif.i.kosongkan();
    super.dispose();
  }

  /// Ikon menu dengan lencana angka (tidak tampil bila 0).
  Widget _ikon(IconData ikon, int n) => Badge(isLabelVisible: n > 0, label: Text(teksLencana(n)), child: Icon(ikon));

  @override
  Widget build(BuildContext context) {
    final pengusaha = Api.i.saya?.pengusaha ?? false;
    // Subadmin tetap anggota biasa (Cari, Usaha Saya, Akun) ditambah menu Verifikasi.
    final subadmin = Api.i.saya?.subadmin ?? false;
    final halaman = <Widget>[
      const LayarCari(),
      LayarInfo(aktif: _tab == 1),
      LayarUsahaSaya(key: ValueKey(pengusaha), onJadiPengusaha: () => setState(() {})),
      if (subadmin) const LayarVerifikasi(),
      LayarAkun(onBerubah: () => setState(() {})),
    ];
    final tab = _tab.clamp(0, halaman.length - 1);
    return Scaffold(
      body: IndexedStack(index: tab, children: halaman),
      bottomNavigationBar: ListenableBuilder(
        listenable: Notif.i,
        builder: (context, _) => NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: _ikon(Icons.search, Notif.i.baru('produk')), label: 'Cari'),
          NavigationDestination(
              icon: _ikon(Icons.campaign_outlined, Notif.i.totalInfo),
              selectedIcon: _ikon(Icons.campaign, Notif.i.totalInfo),
              label: 'Info'),
          const NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'Usaha Saya'),
          if (subadmin)
            const NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check), label: 'Verifikasi'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
        ),
      ),
    );
  }
}
