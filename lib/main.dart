import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'layar/beranda.dart';
import 'layar/masuk.dart';
import 'layar/menunggu.dart';

const Color warnaUtama = Color(0xFF0B6E4F);

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.i.muat();
  runApp(const AplikasiPasar());
}

class AplikasiPasar extends StatefulWidget {
  const AplikasiPasar({super.key});

  @override
  State<AplikasiPasar> createState() => _AplikasiPasarState();
}

/// Mengawasi aktivitas: setiap sentuhan dicatat, dan bila 2 menit tanpa sentuhan
/// (termasuk saat aplikasi ditinggal di latar belakang) anggota otomatis keluar.
class _AplikasiPasarState extends State<AplikasiPasar> with WidgetsBindingObserver {
  Timer? _jam;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Api.i.onSesiHabis = _keLayarMasuk;
    _jam = Timer.periodic(const Duration(seconds: 5), (_) => _cekDiam());
  }

  @override
  void dispose() {
    _jam?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  AppLifecycleState _keadaan = AppLifecycleState.resumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _keadaan = state;
    // Kembali dari latar belakang: langsung periksa lamanya diam.
    if (state == AppLifecycleState.resumed) _cekDiam();
  }

  /// Sedang mengetik di kolom isian? Ketukan papan ketik tidak terdeteksi sebagai sentuhan,
  /// jadi selama aplikasi tampil di layar dan kursor ada di kolom isian, dianggap aktif.
  bool get _sedangMengetik {
    final f = FocusManager.instance.primaryFocus?.context;
    return _keadaan == AppLifecycleState.resumed && f != null && f.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  void _cekDiam() {
    if (!Api.i.sudahMasuk) return;
    if (_sedangMengetik) {
      Api.i.catatAktivitas();
    } else if (Api.i.sudahDiamTerlaluLama) {
      Api.i.keluarKarenaDiam();
    }
  }

  void _keLayarMasuk() {
    navigatorKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LayarMasuk()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pasar Digital 05',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
      ),
      // Sentuhan di mana pun (termasuk lembar & dialog) dihitung sebagai aktivitas.
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => Api.i.catatAktivitas(),
        onPointerMove: (_) => Api.i.catatAktivitas(),
        child: child,
      ),
      home: !Api.i.sudahMasuk
          ? const LayarMasuk()
          : Api.i.saya!.disetujui
              ? const Beranda()
              : const LayarMenunggu(),
    );
  }
}
