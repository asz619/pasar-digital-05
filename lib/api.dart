import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat API di hosting. Untuk uji lokal di emulator: http://10.0.2.2/pasardigital05/api
const String alamatApi = 'https://gembalausaha.online/pasardigital05/api';

class GalatApi implements Exception {
  final String pesan;
  final int kode;
  GalatApi(this.pesan, [this.kode = 0]);
  @override
  String toString() => pesan;
}

// ---------------------------------------------------------------- model

class Anggota {
  final int id;
  final String nama;
  final String noHp;
  final String? email;
  final String peran; // umum | pengusaha

  Anggota({required this.id, required this.nama, required this.noHp, this.email, required this.peran});

  bool get pengusaha => peran == 'pengusaha';

  factory Anggota.dariJson(Map<String, dynamic> j) => Anggota(
        id: j['id'] as int,
        nama: j['nama'] as String,
        noHp: j['no_hp'] as String,
        email: j['email'] as String?,
        peran: j['peran'] as String,
      );
}

class Kategori {
  final int id;
  final String nama;
  final String jenis; // produk | jasa | keduanya
  Kategori(this.id, this.nama, this.jenis);
}

class Izin {
  int? id;
  String jenis;
  String nomor;
  String? berlakuSampai; // yyyy-mm-dd
  bool adaDokumen;
  File? dokumenBaru; // diisi saat memilih file di formulir

  Izin({this.id, required this.jenis, required this.nomor, this.berlakuSampai, this.adaDokumen = false, this.dokumenBaru});

  factory Izin.dariJson(Map<String, dynamic> j) => Izin(
        id: j['id'] as int?,
        jenis: j['jenis'] as String,
        nomor: j['nomor'] as String,
        berlakuSampai: j['berlaku_sampai'] as String?,
        adaDokumen: j['ada_dokumen'] == true,
      );
}

class FotoUsaha {
  final int id;
  final String url;
  FotoUsaha(this.id, this.url);
}

class Usaha {
  final int id;
  final String namaBrand;
  final String jenis; // produk | jasa | produk_jasa
  final int? kategoriId;
  final String? kategori;
  final String? logo;
  final String kota;
  final String? kecamatan;
  final double? lat;
  final double? lng;
  final String status;
  final double? jarakKm;
  final String? fotoUtama;
  final String? catatanReview;
  // Detail
  final String deskripsi;
  final String? noWa;
  final String? jamBuka;
  final String alamat;
  final String? kelurahan;
  final String? provinsi;
  final String? pemilik;
  final List<FotoUsaha> foto;
  final List<Izin> izin;

  Usaha({
    required this.id,
    required this.namaBrand,
    required this.jenis,
    this.kategoriId,
    this.kategori,
    this.logo,
    required this.kota,
    this.kecamatan,
    this.lat,
    this.lng,
    required this.status,
    this.jarakKm,
    this.fotoUtama,
    this.catatanReview,
    this.deskripsi = '',
    this.noWa,
    this.jamBuka,
    this.alamat = '',
    this.kelurahan,
    this.provinsi,
    this.pemilik,
    this.foto = const [],
    this.izin = const [],
  });

  String? get gambar => fotoUtama ?? logo;

  factory Usaha.dariJson(Map<String, dynamic> j) => Usaha(
        id: j['id'] as int,
        namaBrand: j['nama_brand'] as String,
        jenis: j['jenis'] as String,
        kategoriId: j['kategori_id'] as int?,
        kategori: j['kategori'] as String?,
        logo: j['logo'] as String?,
        kota: j['kota'] as String,
        kecamatan: j['kecamatan'] as String?,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        status: j['status'] as String,
        jarakKm: (j['jarak_km'] as num?)?.toDouble(),
        fotoUtama: j['foto_utama'] as String?,
        catatanReview: j['catatan_review'] as String?,
        deskripsi: (j['deskripsi'] as String?) ?? '',
        noWa: j['no_wa'] as String?,
        jamBuka: j['jam_buka'] as String?,
        alamat: (j['alamat'] as String?) ?? '',
        kelurahan: j['kelurahan'] as String?,
        provinsi: j['provinsi'] as String?,
        pemilik: j['pemilik'] as String?,
        foto: ((j['foto'] as List?) ?? [])
            .map((f) => FotoUsaha((f as Map)['id'] as int, f['url'] as String))
            .toList(),
        izin: ((j['izin'] as List?) ?? []).map((i) => Izin.dariJson(Map<String, dynamic>.from(i as Map))).toList(),
      );
}

const Map<String, String> labelJenis = {
  'produk': 'Produk',
  'jasa': 'Jasa',
  'produk_jasa': 'Produk & Jasa',
};

const Map<String, String> labelStatus = {
  'menunggu': 'Menunggu review',
  'disetujui': 'Tayang',
  'revisi': 'Perlu revisi',
  'ditolak': 'Ditolak',
  'nonaktif': 'Dinonaktifkan',
};

class DataAwal {
  final List<Kategori> kategori;
  final List<String> kota;
  final List<String> jenisIzin;
  final int maksFoto;
  DataAwal(this.kategori, this.kota, this.jenisIzin, this.maksFoto);
}

class HasilCari {
  final List<Usaha> usaha;
  final bool adaLagi;
  HasilCari(this.usaha, this.adaLagi);
}

/// Data usaha yang dikirim dari formulir.
class FormUsahaData {
  int? id;
  String namaBrand = '';
  String jenis = 'produk';
  int? kategoriId;
  String deskripsi = '';
  String noWa = '';
  String jamBuka = '';
  String alamat = '';
  String kelurahan = '';
  String kecamatan = '';
  String kota = '';
  String provinsi = '';
  double? lat;
  double? lng;
  File? logo;
  List<File> fotoBaru = [];
  List<int> hapusFoto = [];
  List<Izin> izin = [];
}

// ---------------------------------------------------------------- layanan

class Api {
  Api._();
  static final Api i = Api._();

  String? _token;
  Anggota? saya;
  DataAwal? _dataAwal;

  bool get sudahMasuk => _token != null && saya != null;

  Future<void> muat() async {
    final p = await SharedPreferences.getInstance();
    _token = p.getString('token');
    final s = p.getString('anggota');
    if (_token != null && s != null) {
      saya = Anggota.dariJson(jsonDecode(s) as Map<String, dynamic>);
      // Perbarui profil di belakang; bila token sudah dicabut, keluar.
      _get('auth.php?aksi=saya').then((j) => _simpanSaya(j['anggota'])).catchError((Object e) {
        if (e is GalatApi && e.kode == 401) keluarLokal();
      });
    }
  }

  Map<String, String> get _header => {
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
        if (_token != null) 'X-Token': _token!,
      };

  Future<Map<String, dynamic>> _olah(http.Response r) async {
    Map<String, dynamic> j;
    try {
      j = jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {
      throw GalatApi('Server tidak merespons dengan benar (kode ${r.statusCode}).', r.statusCode);
    }
    if (r.statusCode >= 400 || j['error'] != null) {
      if (r.statusCode == 401 && _token != null) await keluarLokal();
      throw GalatApi((j['error'] ?? 'Terjadi kesalahan.').toString(), r.statusCode);
    }
    return j;
  }

  Future<Map<String, dynamic>> _get(String jalur) async {
    try {
      final r = await http.get(Uri.parse('$alamatApi/$jalur'), headers: _header).timeout(const Duration(seconds: 25));
      return _olah(r);
    } on SocketException {
      throw GalatApi('Tidak ada koneksi internet.');
    } on GalatApi {
      rethrow;
    } catch (e) {
      throw GalatApi('Gagal terhubung ke server.');
    }
  }

  Future<Map<String, dynamic>> _post(String jalur, Map<String, dynamic> data) async {
    try {
      final r = await http
          .post(Uri.parse('$alamatApi/$jalur'),
              headers: {..._header, 'Content-Type': 'application/json'}, body: jsonEncode(data))
          .timeout(const Duration(seconds: 25));
      return _olah(r);
    } on SocketException {
      throw GalatApi('Tidak ada koneksi internet.');
    } on GalatApi {
      rethrow;
    } catch (e) {
      throw GalatApi('Gagal terhubung ke server.');
    }
  }

  Future<void> _simpanSaya(dynamic j) async {
    saya = Anggota.dariJson(Map<String, dynamic>.from(j as Map));
    final p = await SharedPreferences.getInstance();
    await p.setString('anggota', jsonEncode(j));
  }

  Future<void> _simpanLogin(Map<String, dynamic> j) async {
    _token = j['token'] as String;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', _token!);
    await _simpanSaya(j['anggota']);
  }

  Future<void> keluarLokal() async {
    _token = null;
    saya = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('anggota');
  }

  // ---- akun

  Future<void> daftar({required String nama, required String noHp, String email = '', required String password, required String peran}) async {
    final j = await _post('auth.php?aksi=daftar', {'nama': nama, 'no_hp': noHp, 'email': email, 'password': password, 'peran': peran});
    await _simpanLogin(j);
  }

  Future<void> masuk(String noHp, String password) async {
    final j = await _post('auth.php?aksi=masuk', {'no_hp': noHp, 'password': password});
    await _simpanLogin(j);
  }

  Future<void> keluar() async {
    try {
      await _post('auth.php?aksi=keluar', {});
    } catch (_) {}
    await keluarLokal();
  }

  Future<void> ubahProfil({required String nama, String email = '', String? peran, String passwordLama = '', String passwordBaru = ''}) async {
    final j = await _post('auth.php?aksi=profil', {
      'nama': nama,
      'email': email,
      if (peran != null) 'peran': peran,
      'password_lama': passwordLama,
      'password_baru': passwordBaru,
    });
    await _simpanSaya(j['anggota']);
  }

  // ---- data

  Future<DataAwal> dataAwal({bool segarkan = false}) async {
    if (_dataAwal != null && !segarkan) return _dataAwal!;
    final j = await _get('kategori.php');
    return _dataAwal = DataAwal(
      (j['kategori'] as List).map((k) => Kategori(k['id'] as int, k['nama'] as String, k['jenis'] as String)).toList(),
      (j['kota'] as List).map((k) => k.toString()).toList(),
      (j['jenis_izin'] as List).map((k) => k.toString()).toList(),
      j['maks_foto'] as int,
    );
  }

  Future<HasilCari> cari({String q = '', String jenis = '', int? kategoriId, String kota = '', double? lat, double? lng, bool terdekat = false, int hal = 1}) async {
    final p = <String, String>{
      if (q.isNotEmpty) 'q': q,
      if (jenis.isNotEmpty) 'jenis': jenis,
      if (kategoriId != null) 'kategori_id': '$kategoriId',
      if (kota.isNotEmpty) 'kota': kota,
      if (lat != null) 'lat': '$lat',
      if (lng != null) 'lng': '$lng',
      if (terdekat) 'urut': 'terdekat',
      'hal': '$hal',
    };
    final j = await _get('usaha.php?${Uri(queryParameters: p).query}');
    return HasilCari(
      (j['usaha'] as List).map((u) => Usaha.dariJson(Map<String, dynamic>.from(u as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<Usaha> detail(int id) async {
    final j = await _get('usaha.php?id=$id');
    return Usaha.dariJson(Map<String, dynamic>.from(j['usaha'] as Map));
  }

  Future<List<Usaha>> usahaSaya() async {
    final j = await _get('usaha_saya.php');
    return (j['usaha'] as List).map((u) => Usaha.dariJson(Map<String, dynamic>.from(u as Map))).toList();
  }

  Future<void> hapusUsaha(int id) async {
    await _post('usaha_saya.php?aksi=hapus', {'id': id});
  }

  Future<String> simpanUsaha(FormUsahaData d) async {
    final req = http.MultipartRequest('POST', Uri.parse('$alamatApi/usaha_saya.php?aksi=simpan'));
    req.headers.addAll(_header);
    req.fields.addAll({
      'id': d.id?.toString() ?? '',
      'nama_brand': d.namaBrand,
      'jenis': d.jenis,
      'kategori_id': d.kategoriId?.toString() ?? '',
      'deskripsi': d.deskripsi,
      'no_wa': d.noWa,
      'jam_buka': d.jamBuka,
      'alamat': d.alamat,
      'kelurahan': d.kelurahan,
      'kecamatan': d.kecamatan,
      'kota': d.kota,
      'provinsi': d.provinsi,
      'lat': d.lat?.toString() ?? '',
      'lng': d.lng?.toString() ?? '',
      'hapus_foto': jsonEncode(d.hapusFoto),
    });
    final izin = <Map<String, dynamic>>[];
    for (var n = 0; n < d.izin.length; n++) {
      final iz = d.izin[n];
      String? kunciFile;
      if (iz.dokumenBaru != null) {
        kunciFile = 'izin_file_$n';
        req.files.add(await http.MultipartFile.fromPath(kunciFile, iz.dokumenBaru!.path));
      }
      izin.add({
        if (iz.id != null) 'id': iz.id,
        'jenis': iz.jenis,
        'nomor': iz.nomor,
        'berlaku_sampai': iz.berlakuSampai ?? '',
        if (kunciFile != null) 'file': kunciFile,
      });
    }
    req.fields['izin'] = jsonEncode(izin);
    if (d.logo != null) req.files.add(await http.MultipartFile.fromPath('logo', d.logo!.path));
    for (final f in d.fotoBaru) {
      req.files.add(await http.MultipartFile.fromPath('foto[]', f.path));
    }
    try {
      final s = await req.send().timeout(const Duration(seconds: 120));
      final r = await http.Response.fromStream(s);
      final j = await _olah(r);
      return (j['pesan'] ?? 'Tersimpan.').toString();
    } on SocketException {
      throw GalatApi('Tidak ada koneksi internet.');
    } on GalatApi {
      rethrow;
    } catch (e) {
      throw GalatApi('Gagal mengunggah. Periksa koneksi lalu coba lagi.');
    }
  }
}
