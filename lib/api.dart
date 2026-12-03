import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat API di hosting. Untuk uji lokal di emulator: http://10.0.2.2/pasardigital05/api (CodeIgniter 4)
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
  final String? username; // untuk masuk selain nomor HP
  final String noHp;
  final String? email;
  final String peran; // umum | pengusaha
  final int kelompok; // 0 - kelompokMaks
  final bool subadmin; // diangkat Admin: memverifikasi usaha & mengurus anggota kelompoknya
  final String statusDaftar; // menunggu | disetujui | ditolak (diverifikasi subadmin kelompok)
  final String? catatanDaftar; // alasan bila ditolak
  // Hanya terisi di daftar anggota menu Verifikasi.
  final bool aktif;
  final int jmlUsaha;

  Anggota({
    required this.id,
    required this.nama,
    this.username,
    required this.noHp,
    this.email,
    required this.peran,
    this.kelompok = 0,
    this.subadmin = false,
    this.statusDaftar = 'disetujui',
    this.catatanDaftar,
    this.aktif = true,
    this.jmlUsaha = 0,
  });

  bool get pengusaha => peran == 'pengusaha';
  bool get disetujui => statusDaftar == 'disetujui';

  factory Anggota.dariJson(Map<String, dynamic> j) => Anggota(
        id: j['id'] as int,
        nama: j['nama'] as String,
        username: j['username'] as String?,
        noHp: j['no_hp'] as String,
        email: j['email'] as String?,
        peran: j['peran'] as String,
        kelompok: (j['kelompok'] as num?)?.toInt() ?? 0,
        subadmin: j['subadmin'] == true,
        statusDaftar: (j['status_daftar'] as String?) ?? 'disetujui',
        catatanDaftar: j['catatan_daftar'] as String?,
        aktif: j['aktif'] != false,
        jmlUsaha: (j['jml_usaha'] as num?)?.toInt() ?? 0,
      );
}

/// Satu baris riwayat review usaha.
class RiwayatReview {
  final String status;
  final String? catatan;
  final String oleh;
  final String waktu;
  RiwayatReview(this.status, this.catatan, this.oleh, this.waktu);
}

/// Satu baris log perubahan data anggota.
class LogAnggota {
  final String anggota;
  final String oleh;
  final String perubahan;
  final String waktu;
  LogAnggota(this.anggota, this.oleh, this.perubahan, this.waktu);
}

/// Detail usaha untuk subadmin.
class DetailVerifikasi {
  final Usaha usaha;
  final String? noHpPemilik;
  final bool milikSendiri;
  final List<RiwayatReview> riwayat;
  DetailVerifikasi(this.usaha, this.noHpPemilik, this.milikSendiri, this.riwayat);
}

/// Kelompok anggota & subadmin: 0 sampai 13 (sama dengan Pasar::KELOMPOK_MAKS di server).
const kelompokMaks = 13;

class Kategori {
  final int id;
  final String nama;
  final String jenis; // produk | jasa | keduanya (subkategori ikut induknya)
  final int? indukId; // terisi = subkategori, mis. Makanan & Minuman > Snack & Camilan
  Kategori(this.id, this.nama, this.jenis, [this.indukId]);

  bool get utama => indukId == null;
}

/// Promo pengusaha yang tampil di beranda.
class Promo {
  final int id;
  final int usahaId;
  final String namaBrand;
  final String? logo;
  final String kota;
  final String judul;
  final String deskripsi;
  final String? gambar;
  final String mulai; // yyyy-mm-dd
  final String selesai;
  final String status; // tayang | diturunkan
  final String keadaan; // berjalan | terjadwal | selesai | diturunkan | menunggu_usaha
  final String? catatan;
  final bool milikSendiri;

  Promo({
    required this.id,
    required this.usahaId,
    required this.namaBrand,
    this.logo,
    required this.kota,
    required this.judul,
    this.deskripsi = '',
    this.gambar,
    required this.mulai,
    required this.selesai,
    required this.status,
    required this.keadaan,
    this.catatan,
    this.milikSendiri = false,
  });

  factory Promo.dariJson(Map<String, dynamic> j) => Promo(
        id: j['id'] as int,
        usahaId: j['usaha_id'] as int,
        namaBrand: j['nama_brand'] as String,
        logo: j['logo'] as String?,
        kota: (j['kota'] as String?) ?? '',
        judul: j['judul'] as String,
        deskripsi: (j['deskripsi'] as String?) ?? '',
        gambar: j['gambar'] as String?,
        mulai: j['mulai'] as String,
        selesai: j['selesai'] as String,
        status: j['status'] as String,
        keadaan: j['keadaan'] as String,
        catatan: j['catatan'] as String?,
        milikSendiri: j['milik_sendiri'] == true,
      );
}

const Map<String, String> labelKeadaanPromo = {
  'berjalan': 'Sedang tayang',
  'terjadwal': 'Terjadwal',
  'selesai': 'Selesai',
  'diturunkan': 'Diturunkan',
  'menunggu_usaha': 'Menunggu usaha disetujui',
};

/// Kategori informasi: pengumuman (pengurus), vokasi (pelatihan, mis. BPVP), umum (sewa tempat usaha, dll.).
const Map<String, String> labelKategoriInfo = {'pengumuman': 'Pengumuman', 'vokasi': 'Vokasi', 'umum': 'Umum'};

/// Informasi dari Admin.
class Informasi {
  final int id;
  final String judul;
  final String isi;
  final String? gambar;
  final int? kelompok; // null = untuk semua anggota
  final bool disematkan;
  final String waktu;
  final String kategori;

  /// Terisi bila informasi ini berupa postingan Instagram: alamat postingan & halaman embed resminya.
  final String? instagram;
  final String? instagramEmbed;
  Informasi(this.id, this.judul, this.isi, this.gambar, this.kelompok, this.disematkan, this.waktu,
      [this.kategori = 'pengumuman', this.instagram, this.instagramEmbed]);

  factory Informasi.dariJson(Map<String, dynamic> j) => Informasi(
        j['id'] as int,
        j['judul'] as String,
        (j['isi'] as String?) ?? '',
        j['gambar'] as String?,
        j['kelompok'] as int?,
        j['disematkan'] == true,
        (j['waktu'] as String?) ?? '',
        (j['kategori'] as String?) ?? 'pengumuman',
        j['instagram'] as String?,
        j['instagram_embed'] as String?,
      );
}

/// Quote di beranda, diisi Admin.
class Kutipan {
  final String teks;
  final String oleh;
  Kutipan(this.teks, this.oleh);
}

const Map<String, String> labelTipeLoker = {
  'penuh_waktu': 'Penuh waktu',
  'paruh_waktu': 'Paruh waktu',
  'harian': 'Harian',
  'magang': 'Magang',
  'lepas': 'Lepas / proyek',
};

/// Lowongan pekerjaan dari pengusaha.
class Lowongan {
  final int id;
  final int usahaId;
  final String namaBrand;
  final String? logo;
  final String kota;
  final String? kecamatan;
  final String posisi;
  final String tipe;
  final String? gaji;
  final String deskripsi;
  final String? wa; // nomor tujuan lamaran (WA lowongan / WA usaha / HP pemilik)
  final String? noWa; // isian pemilik (hanya untuk pemilik)
  final String batas; // yyyy-mm-dd
  final String status; // tayang | diturunkan
  final String keadaan; // berjalan | selesai | diturunkan | menunggu_usaha
  final String? catatan;
  final bool milikSendiri;

  Lowongan({
    required this.id,
    required this.usahaId,
    required this.namaBrand,
    this.logo,
    required this.kota,
    this.kecamatan,
    required this.posisi,
    required this.tipe,
    this.gaji,
    required this.deskripsi,
    this.wa,
    this.noWa,
    required this.batas,
    required this.status,
    required this.keadaan,
    this.catatan,
    this.milikSendiri = false,
  });

  factory Lowongan.dariJson(Map<String, dynamic> j) => Lowongan(
        id: j['id'] as int,
        usahaId: j['usaha_id'] as int,
        namaBrand: j['nama_brand'] as String,
        logo: j['logo'] as String?,
        kota: (j['kota'] as String?) ?? '',
        kecamatan: j['kecamatan'] as String?,
        posisi: j['posisi'] as String,
        tipe: j['tipe'] as String,
        gaji: j['gaji'] as String?,
        deskripsi: (j['deskripsi'] as String?) ?? '',
        wa: j['wa'] as String?,
        noWa: j['no_wa'] as String?,
        batas: j['batas'] as String,
        status: j['status'] as String,
        keadaan: j['keadaan'] as String,
        catatan: j['catatan'] as String?,
        milikSendiri: j['milik_sendiri'] == true,
      );
}

const Map<String, String> labelKeadaanLoker = {
  'berjalan': 'Dibuka',
  'selesai': 'Ditutup',
  'diturunkan': 'Diturunkan',
  'menunggu_usaha': 'Menunggu usaha disetujui',
};

/// Data lowongan yang dikirim dari formulir.
class FormLowonganData {
  int? id;
  int? usahaId;
  String posisi = '';
  String tipe = 'penuh_waktu';
  String gaji = '';
  String deskripsi = '';
  String noWa = '';
  DateTime? batas;
}

/// Data promo yang dikirim dari formulir.
class FormPromoData {
  int? id;
  int? usahaId;
  String judul = '';
  String deskripsi = '';
  DateTime? mulai;
  DateTime? selesai;
  File? gambar;
  bool hapusGambar = false;
}

class Izin {
  int? id;
  String jenis;
  String nomor;
  String? berlakuSampai; // yyyy-mm-dd
  bool adaDokumen;
  File? dokumenBaru; // diisi saat memilih file di formulir
  String? dokumenUrl; // tautan sementara, hanya untuk subadmin

  Izin({this.id, required this.jenis, required this.nomor, this.berlakuSampai, this.adaDokumen = false, this.dokumenBaru, this.dokumenUrl});

  factory Izin.dariJson(Map<String, dynamic> j) => Izin(
        id: j['id'] as int?,
        jenis: j['jenis'] as String,
        nomor: (j['nomor'] as String?) ?? '',
        berlakuSampai: j['berlaku_sampai'] as String?,
        adaDokumen: j['ada_dokumen'] == true,
        dokumenUrl: j['dokumen_url'] as String?,
      );
}

// ---------------------------------------------------------------- katalog produk/jasa

const Map<String, String> labelJenisHarga = {'tetap': 'Harga tetap', 'mulai': 'Mulai dari', 'nego': 'Harga nego'};
const Map<String, String> labelStok = {'tersedia': 'Tersedia', 'habis': 'Habis', 'preorder': 'Pre-order'};

/// Rp 15.000
String formatRupiah(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp $b';
}

class FotoKatalog {
  final String file;
  final String url;
  const FotoKatalog(this.file, this.url);
}

/// Satu item katalog: menu kuliner, barang, atau layanan jasa beserta harganya.
class ItemKatalog {
  final int id;
  final int usahaId;
  final String nama;
  final String jenisHarga; // tetap | mulai | nego
  final int? harga;
  final String satuan;
  final String keterangan;
  final List<FotoKatalog> foto;
  final String stok; // tersedia | habis | preorder
  final String status; // tayang | diturunkan
  final String? catatan;
  // Menu Verifikasi
  final String namaBrand;
  final String pemilik;
  final bool milikSendiri;
  // Beranda & daftar semua produk
  final String kota;
  final String kecamatan;

  ItemKatalog({
    required this.id,
    required this.usahaId,
    required this.nama,
    this.jenisHarga = 'tetap',
    this.harga,
    this.satuan = '',
    this.keterangan = '',
    this.foto = const [],
    this.stok = 'tersedia',
    this.status = 'tayang',
    this.catatan,
    this.namaBrand = '',
    this.pemilik = '',
    this.milikSendiri = false,
    this.kota = '',
    this.kecamatan = '',
  });

  /// "Rp 15.000 / porsi", "Mulai Rp 50.000", "Harga nego".
  String get teksHarga {
    final rp = harga != null ? formatRupiah(harga!) : '';
    final dasar = switch (jenisHarga) {
      'nego' => rp.isNotEmpty ? 'Nego, kisaran $rp' : 'Harga nego',
      'mulai' => 'Mulai $rp',
      _ => rp,
    };
    return satuan.isNotEmpty && jenisHarga != 'nego' ? '$dasar / $satuan' : dasar;
  }

  factory ItemKatalog.dariJson(Map<String, dynamic> j) => ItemKatalog(
        id: j['id'] as int,
        usahaId: j['usaha_id'] as int,
        nama: j['nama'] as String,
        jenisHarga: (j['jenis_harga'] as String?) ?? 'tetap',
        harga: j['harga'] as int?,
        satuan: (j['satuan'] as String?) ?? '',
        keterangan: (j['keterangan'] as String?) ?? '',
        foto: ((j['foto'] as List?) ?? [])
            .map((f) => FotoKatalog((f as Map)['file'] as String, f['url'] as String))
            .toList(),
        stok: (j['stok'] as String?) ?? 'tersedia',
        status: (j['status'] as String?) ?? 'tayang',
        catatan: j['catatan'] as String?,
        namaBrand: (j['nama_brand'] as String?) ?? '',
        pemilik: (j['pemilik'] as String?) ?? '',
        milikSendiri: j['milik_sendiri'] == true,
        kota: (j['kota'] as String?) ?? '',
        kecamatan: (j['kecamatan'] as String?) ?? '',
      );
}

/// Deret beranda: kuliner | non_kuliner.
const Map<String, String> labelKelompokProduk = {'kuliner': 'Kuliner', 'non_kuliner': 'Non-kuliner'};

/// Item katalog satu usaha yang sedang antre / tampil di beranda.
class StatusBeranda {
  final int katalogId;
  final String nama;
  final String kelompok;
  final String keadaan; // antre | tampil
  final int urutan; // posisi di antrian (1 = terdepan); 0 bila sedang tampil
  final String? perkiraanMulai;
  final String? selesai;
  const StatusBeranda({
    required this.katalogId,
    required this.nama,
    required this.kelompok,
    required this.keadaan,
    this.urutan = 0,
    this.perkiraanMulai,
    this.selesai,
  });

  bool get tampil => keadaan == 'tampil';

  static StatusBeranda? dariJson(Object? o) {
    if (o is! Map) return null;
    final j = Map<String, dynamic>.from(o);
    return StatusBeranda(
      katalogId: j['katalog_id'] as int,
      nama: (j['nama'] as String?) ?? '',
      kelompok: (j['kelompok'] as String?) ?? 'non_kuliner',
      keadaan: (j['keadaan'] as String?) ?? 'antre',
      urutan: (j['urutan'] as int?) ?? 0,
      perkiraanMulai: j['perkiraan_mulai'] as String?,
      selesai: j['selesai'] as String?,
    );
  }
}

/// Isi beranda: deret produk & barang bekas (masing-masing 5, bergilir tiap 2 jam).
class IsiBeranda {
  final List<ItemKatalog> kuliner;
  final List<ItemKatalog> nonKuliner;
  final List<BarangBekas> barang;
  const IsiBeranda(this.kuliner, this.nonKuliner, this.barang);
  static const kosong = IsiBeranda([], [], []);
}

class FormKatalogData {
  int? id;
  int usahaId = 0;
  String nama = '';
  String jenisHarga = 'tetap';
  String harga = '';
  String satuan = '';
  String keterangan = '';
  String stok = 'tersedia';
  List<File> fotoBaru = [];
  List<String> hapusFoto = [];
}

/// Isi layar kelola katalog satu usaha.
class KatalogSaya {
  final List<ItemKatalog> item;
  final String statusUsaha;
  final int maksItem;
  final int maksFoto;
  final StatusBeranda? beranda;
  final int lamaBerandaJam;
  const KatalogSaya(this.item, this.statusUsaha, this.maksItem, this.maksFoto, {this.beranda, this.lamaBerandaJam = 2});
}

class FotoUsaha {
  final int id;
  final String url;
  final String jenis; // produk | tempat
  FotoUsaha(this.id, this.url, [this.jenis = 'produk']);
}

class Usaha {
  final int id;
  final String namaBrand;
  final String jenis; // produk | jasa | produk_jasa
  final int? kategoriId;
  final String? kategori;
  final String? usulanKategori; // diisi pemilik bila memilih "Lainnya"
  final String? logo;
  final String kota;
  final String? kecamatan;
  final bool adaMaps; // pemilik punya lokasi di Google Maps (diminta lewat WhatsApp)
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
  final bool milikSendiri; // menu Verifikasi: usaha milik subadmin yang login
  final String? updatedAt;
  final List<FotoUsaha> foto;
  final List<Izin> izin;
  final List<ItemKatalog> katalog; // hanya di detail: item yang tayang
  final double? rating; // rata-rata bintang dari anggota lain, null bila belum ada ulasan
  final int jmlUlasan;
  final RingkasanUlasan? ulasan; // hanya di detail
  final bool bolehMenilai; // hanya di detail: bukan usaha sendiri

  Usaha({
    required this.id,
    required this.namaBrand,
    required this.jenis,
    this.kategoriId,
    this.kategori,
    this.usulanKategori,
    this.logo,
    required this.kota,
    this.kecamatan,
    this.adaMaps = false,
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
    this.milikSendiri = false,
    this.updatedAt,
    this.foto = const [],
    this.izin = const [],
    this.katalog = const [],
    this.rating,
    this.jmlUlasan = 0,
    this.ulasan,
    this.bolehMenilai = false,
  });

  String? get gambar => fotoUtama ?? logo;

  factory Usaha.dariJson(Map<String, dynamic> j) => Usaha(
        id: j['id'] as int,
        namaBrand: j['nama_brand'] as String,
        jenis: j['jenis'] as String,
        kategoriId: j['kategori_id'] as int?,
        kategori: j['kategori'] as String?,
        usulanKategori: j['usulan_kategori'] as String?,
        logo: j['logo'] as String?,
        kota: j['kota'] as String,
        kecamatan: j['kecamatan'] as String?,
        adaMaps: j['ada_maps'] == true,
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
        milikSendiri: j['milik_sendiri'] == true,
        updatedAt: j['updated_at'] as String?,
        foto: ((j['foto'] as List?) ?? [])
            .map((f) => FotoUsaha((f as Map)['id'] as int, f['url'] as String, (f['jenis'] as String?) ?? 'produk'))
            .toList(),
        izin: ((j['izin'] as List?) ?? []).map((i) => Izin.dariJson(Map<String, dynamic>.from(i as Map))).toList(),
        katalog: ((j['katalog'] as List?) ?? [])
            .map((k) => ItemKatalog.dariJson(Map<String, dynamic>.from(k as Map)))
            .toList(),
        rating: (j['rating'] as num?)?.toDouble(),
        jmlUlasan: (j['jml_ulasan'] as int?) ?? 0,
        ulasan: j['ulasan'] is Map ? RingkasanUlasan.dariJson(Map<String, dynamic>.from(j['ulasan'] as Map)) : null,
        bolehMenilai: j['boleh_menilai'] == true,
      );
}

// ---- rating & ulasan usaha

class UlasanItem {
  final int id;
  final int bintang;
  final String komentar;
  final String nama;
  final String status; // tayang | diturunkan
  final String? catatan;
  final String waktu;
  const UlasanItem(this.id, this.bintang, this.komentar, this.nama, this.status, this.catatan, this.waktu);

  factory UlasanItem.dariJson(Map<String, dynamic> j) => UlasanItem(
        j['id'] as int,
        j['bintang'] as int,
        (j['komentar'] as String?) ?? '',
        (j['nama'] as String?) ?? '',
        (j['status'] as String?) ?? 'tayang',
        j['catatan'] as String?,
        (j['waktu'] as String?) ?? '',
      );
}

class RingkasanUlasan {
  final double? rata;
  final int jumlah;
  final Map<int, int> sebaran; // bintang -> jumlah
  final List<UlasanItem> terbaru;
  final UlasanItem? saya;
  const RingkasanUlasan({this.rata, this.jumlah = 0, this.sebaran = const {}, this.terbaru = const [], this.saya});

  factory RingkasanUlasan.dariJson(Map<String, dynamic> j) => RingkasanUlasan(
        rata: (j['rata'] as num?)?.toDouble(),
        jumlah: (j['jumlah'] as int?) ?? 0,
        sebaran: ((j['sebaran'] as Map?) ?? {}).map((k, v) => MapEntry(int.parse('$k'), (v as num).toInt())),
        terbaru: ((j['terbaru'] as List?) ?? []).map((r) => UlasanItem.dariJson(Map<String, dynamic>.from(r as Map))).toList(),
        saya: j['saya'] is Map ? UlasanItem.dariJson(Map<String, dynamic>.from(j['saya'] as Map)) : null,
      );
}

// ---- barang bekas

const Map<String, String> labelKategoriBarang = {
  'elektronik': 'Elektronik & gadget',
  'rumah_tangga': 'Perabot & rumah tangga',
  'pakaian': 'Pakaian & aksesoris',
  'kendaraan': 'Kendaraan & onderdil',
  'bayi_anak': 'Bayi & anak',
  'hobi': 'Buku, hobi & olahraga',
  'alat_usaha': 'Peralatan usaha',
  'lainnya': 'Lainnya',
};

const Map<String, String> labelKondisi = {
  'seperti_baru': 'Seperti baru',
  'baik': 'Baik',
  'layak': 'Layak pakai',
  'perlu_perbaikan': 'Perlu perbaikan',
};

const Map<String, String> labelKeadaanBarang = {
  'tersedia': 'Tersedia',
  'dipesan': 'Sudah dipesan',
  'terjual': 'Terjual',
};

class BarangBekas {
  final int id;
  final String judul;
  final String kategori;
  final String kondisi;
  final int? harga;
  final bool nego;
  final String keterangan;
  final List<FotoKatalog> foto;
  final String provinsi;
  final String kota;
  final String kecamatan;
  final String wa;
  final String penjual;
  final String keadaan; // tersedia | dipesan | terjual
  final String status; // tayang | diturunkan
  final String? catatan;
  final String waktu;
  final String noWa; // hanya untuk pemilik (kosong = nomor HP akun)
  final bool milikSendiri;

  BarangBekas({
    required this.id,
    required this.judul,
    this.kategori = 'lainnya',
    this.kondisi = 'baik',
    this.harga,
    this.nego = false,
    this.keterangan = '',
    this.foto = const [],
    this.provinsi = '',
    this.kota = '',
    this.kecamatan = '',
    this.wa = '',
    this.penjual = '',
    this.keadaan = 'tersedia',
    this.status = 'tayang',
    this.catatan,
    this.waktu = '',
    this.noWa = '',
    this.milikSendiri = false,
  });

  /// "Rp 150.000 (nego)" atau "Harga nego".
  String get teksHarga => harga == null ? 'Harga nego' : '${formatRupiah(harga!)}${nego ? ' (nego)' : ''}';
  String? get gambar => foto.isEmpty ? null : foto.first.url;

  factory BarangBekas.dariJson(Map<String, dynamic> j) => BarangBekas(
        id: j['id'] as int,
        judul: j['judul'] as String,
        kategori: (j['kategori'] as String?) ?? 'lainnya',
        kondisi: (j['kondisi'] as String?) ?? 'baik',
        harga: j['harga'] as int?,
        nego: j['nego'] == true,
        keterangan: (j['keterangan'] as String?) ?? '',
        foto: ((j['foto'] as List?) ?? []).map((f) => FotoKatalog((f as Map)['file'] as String, f['url'] as String)).toList(),
        provinsi: (j['provinsi'] as String?) ?? '',
        kota: (j['kota'] as String?) ?? '',
        kecamatan: (j['kecamatan'] as String?) ?? '',
        wa: (j['wa'] as String?) ?? '',
        penjual: (j['penjual'] as String?) ?? '',
        keadaan: (j['keadaan'] as String?) ?? 'tersedia',
        status: (j['status'] as String?) ?? 'tayang',
        catatan: j['catatan'] as String?,
        waktu: (j['waktu'] as String?) ?? '',
        noWa: (j['no_wa'] as String?) ?? '',
        milikSendiri: j['milik_sendiri'] == true,
      );
}

class FormBarangData {
  int? id;
  String judul = '';
  String kategori = 'lainnya';
  String kondisi = 'baik';
  String harga = '';
  bool nego = false;
  String keterangan = '';
  String provinsi = '';
  String kota = '';
  String kecamatan = '';
  String noWa = '';
  List<File> fotoBaru = [];
  List<String> hapusFoto = [];
}

class BarangSaya {
  final List<BarangBekas> barang;
  final int maksAktif;
  final int maksFoto;
  const BarangSaya(this.barang, this.maksAktif, this.maksFoto);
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
  final int maksFotoTempat;
  /// Wilayah layanan: provinsi -> daftar kabupaten/kota (Jawa Tengah & DI Yogyakarta).
  final Map<String, List<String>> wilayah;
  /// Jumlah usaha tayang per kabupaten/kota.
  final Map<String, int> jumlahKota;
  DataAwal(this.kategori, this.kota, this.jenisIzin, this.maksFoto,
      [this.maksFotoTempat = 3, this.wilayah = const {}, this.jumlahKota = const {}]);

  /// SEMUA kategori utama; yang paling cocok dengan jenis usaha ditaruh di atas.
  /// Tidak ada yang disembunyikan, karena usaha makanan bisa juga jasa (katering) dan sebaliknya.
  List<Kategori> utama([String jenis = '']) {
    final semua = kategori.where((k) => k.utama).toList();
    if (jenis.isEmpty || jenis == 'produk_jasa') return semua;
    bool cocok(Kategori k) => k.jenis == 'keduanya' || k.jenis == jenis;
    return [...semua.where(cocok), ...semua.where((k) => !cocok(k))];
  }

  List<Kategori> subDari(int? indukId) => indukId == null ? [] : kategori.where((k) => k.indukId == indukId).toList();

  Kategori? cari(int? id) {
    for (final k in kategori) {
      if (k.id == id) return k;
    }
    return null;
  }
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
  String usulanKategori = ''; // dikirim hanya bila kategori "Lainnya"
  String deskripsi = '';
  String noWa = '';
  String jamBuka = '';
  String alamat = '';
  String kelurahan = '';
  String kecamatan = '';
  String kota = '';
  String provinsi = '';
  bool adaMaps = false; // punya lokasi di Google Maps? (tautannya tidak ditampilkan)
  double? lat; // titik GPS bila tidak punya tautan Maps
  double? lng;
  File? logo;
  List<File> fotoBaru = []; // foto produk
  List<File> fotoTempatBaru = []; // foto tempat usaha
  List<int> hapusFoto = [];
  Set<String> izin = {}; // izin yang SUDAH dimiliki, mis. {"NIB", "PIRT"}
}

// ---------------------------------------------------------------- layanan

class Api {
  Api._();
  static final Api i = Api._();

  String? _token;
  Anggota? saya;
  DataAwal? _dataAwal;

  bool get sudahMasuk => _token != null && saya != null;

  // ---- keluar otomatis bila tidak aktif (data anggota bersifat pribadi)

  /// Sama dengan Pasar::BATAS_DIAM di server.
  static const batasDiam = Duration(minutes: 2);

  DateTime _aktifTerakhir = DateTime.now();
  DateTime _pingTerakhir = DateTime.now();
  DateTime _simpanTerakhir = DateTime.fromMillisecondsSinceEpoch(0);

  /// Dipanggil aplikasi saat sesi diputus (diam 2 menit atau token ditolak server) untuk kembali ke layar masuk.
  void Function()? onSesiHabis;

  /// Pesan untuk layar masuk setelah keluar otomatis; dibaca sekali.
  String? pesanKeluar;

  bool get sudahDiamTerlaluLama => DateTime.now().difference(_aktifTerakhir) > batasDiam;

  /// Dipanggil pada setiap sentuhan layar.
  void catatAktivitas() {
    final sekarang = DateTime.now();
    _aktifTerakhir = sekarang;
    if (!sudahMasuk) return;
    // Simpan waktu aktif agar aplikasi yang ditutup lalu dibuka lagi bisa menilai lamanya diam.
    if (sekarang.difference(_simpanTerakhir).inSeconds >= 10) {
      _simpanTerakhir = sekarang;
      SharedPreferences.getInstance().then((p) => p.setInt('aktif_terakhir', sekarang.millisecondsSinceEpoch));
    }
    // Beri tahu server paling sering tiap 45 detik agar token tidak kedaluwarsa saat anggota masih membaca.
    if (sekarang.difference(_pingTerakhir).inSeconds >= 45) {
      _pingTerakhir = sekarang;
      _get('auth/saya').then((j) => _simpanSaya(j['anggota'])).catchError((Object _) {});
    }
  }

  /// Putus sesi karena tidak aktif lalu kembali ke layar masuk.
  Future<void> keluarKarenaDiam() async {
    if (!sudahMasuk) return;
    pesanKeluar = 'Anda otomatis keluar karena ${batasDiam.inMinutes} menit tidak aktif. Silakan masuk lagi.';
    await keluarLokal();
    onSesiHabis?.call();
  }

  Future<void> muat() async {
    final p = await SharedPreferences.getInstance();
    _token = p.getString('token');
    final s = p.getString('anggota');
    final aktif = p.getInt('aktif_terakhir');
    if (_token != null &&
        (aktif == null || DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(aktif)) > batasDiam)) {
      // Aplikasi dibuka lagi setelah lebih dari 2 menit: wajib masuk ulang.
      pesanKeluar = 'Anda otomatis keluar karena ${batasDiam.inMinutes} menit tidak aktif. Silakan masuk lagi.';
      await keluarLokal();
      return;
    }
    if (_token != null && s != null) {
      saya = Anggota.dariJson(jsonDecode(s) as Map<String, dynamic>);
      // Perbarui profil di belakang; bila token sudah dicabut, keluar.
      _get('auth/saya').then((j) => _simpanSaya(j['anggota'])).catchError((Object e) {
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
      if (r.statusCode == 401 && _token != null) {
        // Token ditolak (mis. diam terlalu lama): keluar dan kembali ke layar masuk.
        pesanKeluar = (j['error'] ?? 'Sesi login habis. Silakan masuk lagi.').toString();
        await keluarLokal();
        onSesiHabis?.call();
      }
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
    final sekarang = DateTime.now();
    _aktifTerakhir = sekarang;
    _pingTerakhir = sekarang;
    pesanKeluar = null;
    await p.setInt('aktif_terakhir', sekarang.millisecondsSinceEpoch);
    await _simpanSaya(j['anggota']);
  }

  Future<void> keluarLokal() async {
    _token = null;
    saya = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('anggota');
    await p.remove('aktif_terakhir');
  }

  // ---- ingat password (hanya untuk N kali masuk, lalu wajib mengetik ulang)

  /// Password yang diingat hanya boleh dipakai sebanyak ini; setelah itu dihapus.
  static const batasIngat = 10;

  /// Akun yang diingat di HP ini: (login, password, sisa pemakaian), atau null.
  Future<({String login, String password, int sisa})?> akunTersimpan() async {
    final p = await SharedPreferences.getInstance();
    final login = p.getString('ingat_login');
    final pass = p.getString('ingat_pass');
    final sisa = p.getInt('ingat_sisa') ?? 0;
    if (login == null || pass == null || sisa <= 0) {
      await lupakanAkun();
      return null;
    }
    return (login: login, password: utf8.decode(base64Decode(pass)), sisa: sisa);
  }

  /// Simpan akun setelah masuk dengan mengetik password; jatah pakai kembali penuh.
  Future<void> ingatAkun(String login, String password) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('ingat_login', login);
    await p.setString('ingat_pass', base64Encode(utf8.encode(password)));
    await p.setInt('ingat_sisa', batasIngat);
  }

  /// Kurangi jatah setelah masuk memakai password yang diingat. Mengembalikan sisa (0 = sudah dihapus).
  Future<int> pakaiAkunTersimpan() async {
    final p = await SharedPreferences.getInstance();
    final sisa = (p.getInt('ingat_sisa') ?? 0) - 1;
    if (sisa <= 0) {
      await lupakanAkun();
      return 0;
    }
    await p.setInt('ingat_sisa', sisa);
    return sisa;
  }

  Future<void> lupakanAkun() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('ingat_login');
    await p.remove('ingat_pass');
    await p.remove('ingat_sisa');
  }

  // ---- akun

  Future<void> daftar({
    required String nama,
    required String username,
    required String noHp,
    String email = '',
    required String password,
    required String peran,
    required int kelompok,
  }) async {
    final j = await _post('auth/daftar',
        {'nama': nama, 'username': username, 'no_hp': noHp, 'email': email, 'password': password, 'peran': peran, 'kelompok': kelompok});
    await _simpanLogin(j);
  }

  /// [login]: username atau nomor HP.
  Future<void> masuk(String login, String password) async {
    final j = await _post('auth/masuk', {'login': login, 'no_hp': login, 'password': password});
    await _simpanLogin(j);
  }

  /// Ambil ulang profil (mis. untuk melihat apakah pendaftaran sudah disetujui).
  Future<Anggota> segarkanSaya() async {
    final j = await _get('auth/saya');
    await _simpanSaya(j['anggota']);
    return saya!;
  }

  Future<void> keluar() async {
    try {
      await _post('auth/keluar', {});
    } catch (_) {}
    await keluarLokal();
  }

  Future<void> ubahProfil(
      {required String nama, String email = '', String? username, String? peran, String passwordLama = '', String passwordBaru = ''}) async {
    final j = await _post('auth/profil', {
      'nama': nama,
      'email': email,
      if (username != null && username.isNotEmpty) 'username': username,
      if (peran != null) 'peran': peran,
      'password_lama': passwordLama,
      'password_baru': passwordBaru,
    });
    await _simpanSaya(j['anggota']);
    // Password yang diingat sudah tidak berlaku; berikutnya wajib mengetik password baru.
    if (passwordBaru.isNotEmpty) await lupakanAkun();
  }

  // ---- data

  Future<DataAwal> dataAwal({bool segarkan = false}) async {
    if (_dataAwal != null && !segarkan) return _dataAwal!;
    final j = await _get('kategori');
    return _dataAwal = DataAwal(
      (j['kategori'] as List)
          .map((k) => Kategori(k['id'] as int, k['nama'] as String, k['jenis'] as String, k['induk_id'] as int?))
          .toList(),
      (j['kota'] as List).map((k) => k.toString()).toList(),
      (j['jenis_izin'] as List).map((k) => k.toString()).toList(),
      j['maks_foto'] as int,
      (j['maks_foto_tempat'] as num?)?.toInt() ?? 3,
      ((j['wilayah'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), (v as List).map((e) => e.toString()).toList())),
      ((j['jumlah_kota'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
    );
  }

  Future<HasilCari> cari(
      {String q = '', String jenis = '', int? kategoriId, String provinsi = '', String kota = '', double? lat, double? lng, bool terdekat = false, bool ratingTertinggi = false, int hal = 1}) async {
    final p = <String, String>{
      if (q.isNotEmpty) 'q': q,
      if (jenis.isNotEmpty) 'jenis': jenis,
      if (kategoriId != null) 'kategori_id': '$kategoriId',
      if (provinsi.isNotEmpty) 'provinsi': provinsi,
      if (kota.isNotEmpty) 'kota': kota,
      if (lat != null) 'lat': '$lat',
      if (lng != null) 'lng': '$lng',
      if (terdekat) 'urut': 'terdekat' else if (ratingTertinggi) 'urut': 'rating',
      'hal': '$hal',
    };
    final j = await _get('usaha?${Uri(queryParameters: p).query}');
    return HasilCari(
      (j['usaha'] as List).map((u) => Usaha.dariJson(Map<String, dynamic>.from(u as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  // ---- menu Verifikasi (khusus subadmin, dibatasi kelompoknya)

  Future<Map<String, int>> ringkasanVerifikasi() async {
    final j = await _get('verifikasi/ringkasan');
    return {
      ...(j['jumlah'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      'pendaftar': (j['pendaftar'] as num?)?.toInt() ?? 0,
    };
  }

  /// Pendaftar baru di kelompok subadmin. status: menunggu | ditolak.
  Future<(List<Anggota>, bool)> pendaftarKelompok({String status = 'menunggu', int hal = 1}) async {
    final j = await _get('verifikasi/pendaftar?status=$status&hal=$hal');
    return (
      (j['anggota'] as List).map((a) => Anggota.dariJson(Map<String, dynamic>.from(a as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// aksi: setujui | tolak. Tercatat di log.
  Future<String> putuskanPendaftar(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/pendaftar/$id', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<(List<Promo>, bool)> promoKelompok({int hal = 1}) async {
    final j = await _get('verifikasi/promo?hal=$hal');
    return (
      (j['promo'] as List).map((p) => Promo.dariJson(Map<String, dynamic>.from(p as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// aksi: turunkan | tayangkan.
  Future<String> aturPromo(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/promo/$id', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<HasilCari> daftarVerifikasi({String status = '', String q = '', int hal = 1}) async {
    final p = {if (status.isNotEmpty) 'status': status, if (q.isNotEmpty) 'q': q, 'hal': '$hal'};
    final j = await _get('verifikasi/usaha?${Uri(queryParameters: p).query}');
    return HasilCari(
      (j['usaha'] as List).map((u) => Usaha.dariJson(Map<String, dynamic>.from(u as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<DetailVerifikasi> detailVerifikasi(int id) async {
    final j = await _get('verifikasi/usaha/$id');
    final u = Map<String, dynamic>.from(j['usaha'] as Map);
    return DetailVerifikasi(
      Usaha.dariJson(u),
      u['no_hp_pemilik'] as String?,
      u['milik_sendiri'] == true,
      ((u['riwayat'] as List?) ?? [])
          .map((r) => RiwayatReview(r['status'] as String, r['catatan'] as String?, r['oleh'] as String, r['waktu'] as String))
          .toList(),
    );
  }

  /// Subadmin mengganti kategori usaha anggota kelompoknya. Mengembalikan pesan dari server.
  Future<String> ubahKategoriUsaha(int id, int kategoriId) async {
    final j = await _post('verifikasi/usaha/$id/kategori', {'kategori_id': kategoriId});
    return (j['pesan'] ?? 'Kategori diubah.').toString();
  }

  /// aksi: setujui | revisi | tolak | nonaktif. Mengembalikan pesan dari server.
  Future<String> reviewUsaha(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/usaha/$id/review', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<(List<Anggota>, bool)> anggotaKelompok({String q = '', String peran = '', int hal = 1}) async {
    final p = {if (q.isNotEmpty) 'q': q, if (peran.isNotEmpty) 'peran': peran, 'hal': '$hal'};
    final j = await _get('verifikasi/anggota?${Uri(queryParameters: p).query}');
    return (
      (j['anggota'] as List).map((a) => Anggota.dariJson(Map<String, dynamic>.from(a as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// Ubah data anggota sekelompok; server mencatatnya di log.
  Future<(Anggota, String)> ubahAnggotaKelompok(int id,
      {required String nama, String email = '', required String peran, required bool aktif, String passwordBaru = ''}) async {
    final j = await _post('verifikasi/anggota/$id', {
      'nama': nama,
      'email': email,
      'peran': peran,
      'aktif': aktif ? '1' : '0',
      'password_baru': passwordBaru,
    });
    return (Anggota.dariJson(Map<String, dynamic>.from(j['anggota'] as Map)), (j['pesan'] ?? 'Tersimpan.').toString());
  }

  Future<(List<LogAnggota>, bool)> logKelompok({int hal = 1}) async {
    final j = await _get('verifikasi/log?hal=$hal');
    return (
      (j['log'] as List)
          .map((r) => LogAnggota(r['anggota'] as String, r['oleh'] as String, r['perubahan'] as String, r['waktu'] as String))
          .toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<Usaha> detail(int id) async {
    final j = await _get('usaha/$id');
    return Usaha.dariJson(Map<String, dynamic>.from(j['usaha'] as Map));
  }

  Future<List<Usaha>> usahaSaya() async {
    final j = await _get('usaha-saya');
    return (j['usaha'] as List).map((u) => Usaha.dariJson(Map<String, dynamic>.from(u as Map))).toList();
  }

  Future<void> hapusUsaha(int id) async {
    await _post('usaha-saya/hapus', {'id': id});
  }

  // ---- informasi & lowongan

  Future<List<Kutipan>> kutipan() async {
    final j = await _get('kutipan');
    return ((j['kutipan'] as List?) ?? [])
        .map((k) => Kutipan(((k as Map)['teks'] ?? '').toString(), (k['oleh'] ?? '').toString()))
        .where((k) => k.teks.isNotEmpty)
        .toList();
  }

  Future<(List<Informasi>, bool)> informasi({String kategori = '', int hal = 1}) async {
    final j = await _get('informasi?${kategori.isNotEmpty ? 'kategori=$kategori&' : ''}hal=$hal');
    return (
      (j['informasi'] as List).map((i) => Informasi.dariJson(Map<String, dynamic>.from(i as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<(List<Lowongan>, bool)> lowongan({String q = '', String tipe = '', String provinsi = '', String kota = '', int hal = 1}) async {
    final p = {
      if (q.isNotEmpty) 'q': q,
      if (tipe.isNotEmpty) 'tipe': tipe,
      if (provinsi.isNotEmpty) 'provinsi': provinsi,
      if (kota.isNotEmpty) 'kota': kota,
      'hal': '$hal',
    };
    final j = await _get('lowongan?${Uri(queryParameters: p).query}');
    return (
      (j['lowongan'] as List).map((l) => Lowongan.dariJson(Map<String, dynamic>.from(l as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<List<Lowongan>> lowonganSaya() async {
    final j = await _get('lowongan-saya');
    return (j['lowongan'] as List).map((l) => Lowongan.dariJson(Map<String, dynamic>.from(l as Map))).toList();
  }

  Future<String> simpanLowongan(FormLowonganData d) async {
    final b = d.batas;
    final j = await _post('lowongan-saya/simpan', {
      'id': d.id?.toString() ?? '',
      'usaha_id': d.usahaId?.toString() ?? '',
      'posisi': d.posisi,
      'tipe': d.tipe,
      'gaji': d.gaji,
      'deskripsi': d.deskripsi,
      'no_wa': d.noWa,
      'batas': b == null ? '' : '${b.year}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}',
    });
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<void> hapusLowongan(int id) async {
    await _post('lowongan-saya/hapus', {'id': id});
  }

  Future<(List<Lowongan>, bool)> lowonganKelompok({int hal = 1}) async {
    final j = await _get('verifikasi/lowongan?hal=$hal');
    return (
      (j['lowongan'] as List).map((l) => Lowongan.dariJson(Map<String, dynamic>.from(l as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// aksi: turunkan | tayangkan.
  Future<String> aturLowongan(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/lowongan/$id', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  // ---- promo

  /// Promo yang sedang berjalan, untuk beranda (urutan acak dari server).
  Future<List<Promo>> promoBerjalan() async {
    final j = await _get('promo');
    return (j['promo'] as List).map((p) => Promo.dariJson(Map<String, dynamic>.from(p as Map))).toList();
  }

  Future<List<Promo>> promoSaya() async {
    final j = await _get('promo-saya');
    return (j['promo'] as List).map((p) => Promo.dariJson(Map<String, dynamic>.from(p as Map))).toList();
  }

  Future<void> hapusPromo(int id) async {
    await _post('promo-saya/hapus', {'id': id});
  }

  Future<String> simpanPromo(FormPromoData d) async {
    String tgl(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
    final req = http.MultipartRequest('POST', Uri.parse('$alamatApi/promo-saya/simpan'));
    req.headers.addAll(_header);
    req.fields.addAll({
      'id': d.id?.toString() ?? '',
      'usaha_id': d.usahaId?.toString() ?? '',
      'judul': d.judul,
      'deskripsi': d.deskripsi,
      'mulai': d.mulai != null ? tgl(d.mulai!) : '',
      'selesai': d.selesai != null ? tgl(d.selesai!) : '',
      'hapus_gambar': d.hapusGambar ? '1' : '',
    });
    if (d.gambar != null) req.files.add(await http.MultipartFile.fromPath('gambar', d.gambar!.path));
    final j = await _kirimMultipart(req);
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  // ---- katalog produk/jasa

  Future<KatalogSaya> katalogSaya(int usahaId) async {
    final j = await _get('katalog-saya?usaha_id=$usahaId');
    return KatalogSaya(
      (j['katalog'] as List).map((k) => ItemKatalog.dariJson(Map<String, dynamic>.from(k as Map))).toList(),
      (j['status_usaha'] as String?) ?? '',
      (j['maks_item'] as int?) ?? 30,
      (j['maks_foto'] as int?) ?? 3,
      beranda: StatusBeranda.dariJson(j['beranda']),
      lamaBerandaJam: (j['lama_beranda_jam'] as int?) ?? 2,
    );
  }

  /// Antrekan satu item katalog untuk tampil di beranda. Mengembalikan pesan dari server.
  Future<String> tampilkanDiBeranda(int katalogId) async {
    final j = await _post('katalog-saya/beranda', {'id': katalogId});
    return (j['pesan'] ?? 'Masuk antrian beranda.').toString();
  }

  Future<String> batalBeranda(int usahaId) async {
    final j = await _post('katalog-saya/beranda-batal', {'usaha_id': usahaId});
    return (j['pesan'] ?? 'Dikeluarkan dari beranda.').toString();
  }

  // ---- beranda & semua produk

  Future<IsiBeranda> beranda() async {
    final j = await _get('beranda');
    List<ItemKatalog> produk(String k) =>
        ((j[k] as List?) ?? []).map((c) => ItemKatalog.dariJson(Map<String, dynamic>.from(c as Map))).toList();
    return IsiBeranda(
      produk('kuliner'),
      produk('non_kuliner'),
      ((j['barang'] as List?) ?? []).map((b) => BarangBekas.dariJson(Map<String, dynamic>.from(b as Map))).toList(),
    );
  }

  /// Catat klik tombol WhatsApp untuk laporan Admin. Tidak menunggu & tidak pernah menggagalkan apa pun.
  /// jenis: usaha | lokasi | katalog | barang | lowongan.
  void catatKlikWa(String jenis, int id) {
    _post('klik-wa', {'jenis': jenis, 'id': id}).catchError((Object _) => <String, dynamic>{});
  }

  /// Angka notifikasi: per jenis (pengumuman, vokasi, umum, lowongan, barang, produk) -> (jumlah baru, id terbesar).
  /// [sejak] = id terbesar yang sudah dilihat; jenis yang tidak dikirim dihitung 0.
  Future<Map<String, (int, int)>> hitungBaru(Map<String, int> sejak) async {
    final q = Uri(queryParameters: sejak.map((k, v) => MapEntry(k, '$v'))).query;
    final j = await _get(q.isEmpty ? 'baru' : 'baru?$q');
    return {
      for (final e in j.entries)
        if (e.value is Map)
          e.key: (((e.value as Map)['baru'] as num?)?.toInt() ?? 0, ((e.value as Map)['maks'] as num?)?.toInt() ?? 0),
    };
  }

  /// Semua item katalog yang tayang. kelompok: '' | kuliner | non_kuliner.
  Future<(List<ItemKatalog>, bool)> produk({String kelompok = '', String q = '', String kota = '', int hal = 1}) async {
    final p = <String, String>{
      if (kelompok.isNotEmpty) 'kelompok': kelompok,
      if (q.isNotEmpty) 'q': q,
      if (kota.isNotEmpty) 'kota': kota,
      'hal': '$hal',
    };
    final j = await _get('produk?${Uri(queryParameters: p).query}');
    return (
      (j['produk'] as List).map((c) => ItemKatalog.dariJson(Map<String, dynamic>.from(c as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<String> simpanKatalog(FormKatalogData d) async {
    final req = http.MultipartRequest('POST', Uri.parse('$alamatApi/katalog-saya/simpan'));
    req.headers.addAll(_header);
    req.fields.addAll({
      'id': d.id?.toString() ?? '',
      'usaha_id': d.usahaId.toString(),
      'nama': d.nama,
      'jenis_harga': d.jenisHarga,
      'harga': d.harga,
      'satuan': d.satuan,
      'keterangan': d.keterangan,
      'stok': d.stok,
      'hapus_foto': jsonEncode(d.hapusFoto),
    });
    for (final f in d.fotoBaru) {
      req.files.add(await http.MultipartFile.fromPath('foto[]', f.path));
    }
    final j = await _kirimMultipart(req);
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<void> ubahStokKatalog(int id, String stok) async {
    await _post('katalog-saya/stok', {'id': id, 'stok': stok});
  }

  Future<void> urutkanKatalog(int usahaId, List<int> ids) async {
    await _post('katalog-saya/urutan', {'usaha_id': usahaId, 'ids': ids.join(',')});
  }

  Future<void> hapusKatalog(int id) async {
    await _post('katalog-saya/hapus', {'id': id});
  }

  Future<(List<ItemKatalog>, bool)> katalogKelompok({int hal = 1}) async {
    final j = await _get('verifikasi/katalog?hal=$hal');
    return (
      (j['katalog'] as List).map((k) => ItemKatalog.dariJson(Map<String, dynamic>.from(k as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// aksi: turunkan | tayangkan.
  Future<String> aturKatalog(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/katalog/$id', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  // ---- rating & ulasan

  Future<(List<UlasanItem>, bool, RingkasanUlasan?)> daftarUlasan(int usahaId, {int hal = 1}) async {
    final j = await _get('usaha/$usahaId/ulasan?hal=$hal');
    return (
      (j['ulasan'] as List).map((r) => UlasanItem.dariJson(Map<String, dynamic>.from(r as Map))).toList(),
      j['ada_lagi'] == true,
      j['ringkasan'] is Map ? RingkasanUlasan.dariJson(Map<String, dynamic>.from(j['ringkasan'] as Map)) : null,
    );
  }

  Future<(String, RingkasanUlasan)> simpanUlasan(int usahaId, int bintang, String komentar) async {
    final j = await _post('ulasan/simpan', {'usaha_id': usahaId, 'bintang': bintang, 'komentar': komentar});
    return ((j['pesan'] ?? 'Tersimpan.').toString(), RingkasanUlasan.dariJson(Map<String, dynamic>.from(j['ringkasan'] as Map)));
  }

  Future<RingkasanUlasan> hapusUlasan(int usahaId) async {
    final j = await _post('ulasan/hapus', {'usaha_id': usahaId});
    return RingkasanUlasan.dariJson(Map<String, dynamic>.from(j['ringkasan'] as Map));
  }

  // ---- barang bekas

  Future<(List<BarangBekas>, bool)> barang({String q = '', String kategori = '', String provinsi = '', String kota = '', int hal = 1}) async {
    final p = <String, String>{
      if (q.isNotEmpty) 'q': q,
      if (kategori.isNotEmpty) 'kategori': kategori,
      if (provinsi.isNotEmpty) 'provinsi': provinsi,
      if (kota.isNotEmpty) 'kota': kota,
      'hal': '$hal',
    };
    final j = await _get('barang?${Uri(queryParameters: p).query}');
    return (
      (j['barang'] as List).map((b) => BarangBekas.dariJson(Map<String, dynamic>.from(b as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  Future<BarangSaya> barangSaya() async {
    final j = await _get('barang-saya');
    return BarangSaya(
      (j['barang'] as List).map((b) => BarangBekas.dariJson(Map<String, dynamic>.from(b as Map))).toList(),
      (j['maks_aktif'] as int?) ?? 10,
      (j['maks_foto'] as int?) ?? 4,
    );
  }

  Future<String> simpanBarang(FormBarangData d) async {
    final req = http.MultipartRequest('POST', Uri.parse('$alamatApi/barang-saya/simpan'));
    req.headers.addAll(_header);
    req.fields.addAll({
      'id': d.id?.toString() ?? '',
      'judul': d.judul,
      'kategori': d.kategori,
      'kondisi': d.kondisi,
      'harga': d.harga,
      'nego': d.nego ? '1' : '0',
      'keterangan': d.keterangan,
      'provinsi': d.provinsi,
      'kota': d.kota,
      'kecamatan': d.kecamatan,
      'no_wa': d.noWa,
      'hapus_foto': jsonEncode(d.hapusFoto),
    });
    for (final f in d.fotoBaru) {
      req.files.add(await http.MultipartFile.fromPath('foto[]', f.path));
    }
    final j = await _kirimMultipart(req);
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<String> ubahKeadaanBarang(int id, String keadaan) async {
    final j = await _post('barang-saya/keadaan', {'id': id, 'keadaan': keadaan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<void> hapusBarang(int id) async {
    await _post('barang-saya/hapus', {'id': id});
  }

  Future<(List<BarangBekas>, bool)> barangKelompok({int hal = 1}) async {
    final j = await _get('verifikasi/barang?hal=$hal');
    return (
      (j['barang'] as List).map((b) => BarangBekas.dariJson(Map<String, dynamic>.from(b as Map))).toList(),
      j['ada_lagi'] == true,
    );
  }

  /// aksi: turunkan | tayangkan.
  Future<String> aturBarang(int id, String aksi, String catatan) async {
    final j = await _post('verifikasi/barang/$id', {'aksi': aksi, 'catatan': catatan});
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }

  Future<Map<String, dynamic>> _kirimMultipart(http.MultipartRequest req) async {
    try {
      final s = await req.send().timeout(const Duration(seconds: 120));
      final r = await http.Response.fromStream(s);
      return await _olah(r);
    } on SocketException {
      throw GalatApi('Tidak ada koneksi internet.');
    } on GalatApi {
      rethrow;
    } catch (e) {
      throw GalatApi('Gagal mengunggah. Periksa koneksi lalu coba lagi.');
    }
  }

  Future<String> simpanUsaha(FormUsahaData d) async {
    final req = http.MultipartRequest('POST', Uri.parse('$alamatApi/usaha-saya/simpan'));
    req.headers.addAll(_header);
    req.fields.addAll({
      'id': d.id?.toString() ?? '',
      'nama_brand': d.namaBrand,
      'jenis': d.jenis,
      'kategori_id': d.kategoriId?.toString() ?? '',
      'usulan_kategori': d.usulanKategori,
      'deskripsi': d.deskripsi,
      'no_wa': d.noWa,
      'jam_buka': d.jamBuka,
      'alamat': d.alamat,
      'kelurahan': d.kelurahan,
      'kecamatan': d.kecamatan,
      'kota': d.kota,
      'provinsi': d.provinsi,
      'ada_maps': d.adaMaps ? '1' : '0',
      'lat': d.lat?.toString() ?? '',
      'lng': d.lng?.toString() ?? '',
      'hapus_foto': jsonEncode(d.hapusFoto),
      'izin': jsonEncode(d.izin.toList()),
    });
    if (d.logo != null) req.files.add(await http.MultipartFile.fromPath('logo', d.logo!.path));
    for (final f in d.fotoBaru) {
      req.files.add(await http.MultipartFile.fromPath('foto[]', f.path));
    }
    for (final f in d.fotoTempatBaru) {
      req.files.add(await http.MultipartFile.fromPath('foto_tempat[]', f.path));
    }
    final j = await _kirimMultipart(req);
    return (j['pesan'] ?? 'Tersimpan.').toString();
  }
}
