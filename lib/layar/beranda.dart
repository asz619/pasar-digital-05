import 'package:flutter/material.dart';

import '../api.dart';
import 'akun.dart';
import 'cari.dart';
import 'usaha_saya.dart';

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
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          const LayarCari(),
          LayarUsahaSaya(key: ValueKey(pengusaha), onJadiPengusaha: () => setState(() {})),
          LayarAkun(onBerubah: () => setState(() {})),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Cari'),
          NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'Usaha Saya'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}
