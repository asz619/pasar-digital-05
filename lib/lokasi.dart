import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';

/// Ambil posisi GPS saat ini. Melempar [GalatApi] berisi pesan yang ramah bila gagal.
Future<Position> ambilLokasi() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw GalatApi('GPS mati. Nyalakan lokasi di HP lalu coba lagi.');
  }
  var izin = await Geolocator.checkPermission();
  if (izin == LocationPermission.denied) {
    izin = await Geolocator.requestPermission();
  }
  if (izin == LocationPermission.denied) {
    throw GalatApi('Izin lokasi ditolak.');
  }
  if (izin == LocationPermission.deniedForever) {
    throw GalatApi('Izin lokasi ditolak permanen. Aktifkan di Pengaturan > Aplikasi > Pasar Digital 05.');
  }
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
  );
}

Future<bool> bukaTautan(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);

Future<bool> bukaPeta({double? lat, double? lng, String alamat = ''}) {
  final q = lat != null && lng != null ? '$lat,$lng' : Uri.encodeComponent(alamat);
  return bukaTautan('https://www.google.com/maps/search/?api=1&query=$q');
}


Future<bool> bukaWa(String nomor, String pesan) =>
    bukaTautan('https://wa.me/$nomor?text=${Uri.encodeComponent(pesan)}');
