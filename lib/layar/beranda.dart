import 'package:flutter/material.dart';

import '../api.dart';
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

class _BerandaState extends State<Beranda> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pengusaha = Api.i.saya?.pengusaha ?? false;
    // Subadmin tetap anggota biasa (Cari, Usaha Saya, Akun) ditambah menu Verifikasi.
    final subadmin = Api.i.saya?.subadmin ?? false;
    final halaman = <Widget>[
      const LayarCari(),
      const LayarInfo(),
      LayarUsahaSaya(key: ValueKey(pengusaha), onJadiPengusaha: () => setState(() {})),
      if (subadmin) const LayarVerifikasi(),
      LayarAkun(onBerubah: () => setState(() {})),
    ];
    final tab = _tab.clamp(0, halaman.length - 1);
    return Scaffold(
      body: IndexedStack(index: tab, children: halaman),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.search), label: 'Cari'),
          const NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Info'),
          const NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'Usaha Saya'),
          if (subadmin)
            const NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check), label: 'Verifikasi'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}
