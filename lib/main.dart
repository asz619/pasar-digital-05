import 'package:flutter/material.dart';

import 'api.dart';
import 'layar/beranda.dart';
import 'layar/masuk.dart';
import 'layar/menunggu.dart';

const Color warnaUtama = Color(0xFF0B6E4F);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.i.muat();
  runApp(const AplikasiPasar());
}

class AplikasiPasar extends StatelessWidget {
  const AplikasiPasar({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pasar Digital 05',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: warnaUtama),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(), isDense: true),
      ),
      home: !Api.i.sudahMasuk
          ? const LayarMasuk()
          : Api.i.saya!.disetujui
              ? const Beranda()
              : const LayarMenunggu(),
    );
  }
}
