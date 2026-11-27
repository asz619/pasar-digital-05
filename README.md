# Pasar Digital 05

Aplikasi Android internal grup untuk mendata usaha anggota, baik produk maupun jasa.
APK dibagikan langsung ke anggota grup dan tidak dipasang di Play Store.

| Bagian | Lokasi |
|---|---|
| Aplikasi Flutter (folder ini) | `Documents\pasar-digital-05` |
| API + panel admin (PHP/MySQL) | `C:\xampp\htdocs\pasardigital05` → diunggah ke `gembalausaha.online/pasardigital05` |

## Peran

| Peran | Di mana | Bisa apa |
|---|---|---|
| **Umum** (pencari) | Aplikasi | Mencari usaha berdasarkan kata kunci, jenis produk/jasa, kategori, kota, atau yang terdekat. Bisa membuka detail, rute Google Maps, dan chat WhatsApp. |
| **Pengusaha** | Aplikasi | Semua yang bisa dilakukan Umum, ditambah mendaftarkan **1 usaha atau lebih**: brand, logo, kategori, deskripsi, perijinan (NIB/PIRT/Halal/BPOM/dll. beserta foto dokumen), lokasi (alamat + titik GPS), dan maksimal 6 foto. |
| **Subadmin** | Panel web | Mereview usaha (setujui, minta revisi, tolak, nonaktifkan) dan melihat daftar anggota. Kalau kolom *wilayah* diisi, subadmin hanya melihat usaha di kota tersebut. |
| **Admin** | Panel web | Semua yang bisa dilakukan Subadmin, ditambah mengelola akun admin/subadmin, kategori, dan menonaktifkan anggota. |

Anggota Umum bisa beralih menjadi Pengusaha kapan saja lewat menu Akun.

## Alur review

```
Pengusaha simpan ─► MENUNGGU ─► admin/subadmin ─► DISETUJUI (tampil di pencarian)
                                               ├► PERLU REVISI (dengan catatan) ─► pengusaha perbaiki ─► MENUNGGU
                                               └► DITOLAK (dengan catatan)
DISETUJUI ─► diubah pemilik ─► MENUNGGU lagi    DISETUJUI ─► NONAKTIF (diturunkan admin)
```

Foto dokumen izin hanya bisa dibuka admin/subadmin. Folder `uploads/izin` tertutup untuk publik.

## Memasang server di gembalausaha.online

1. Di cPanel, buka **MySQL Databases** lalu buat **database baru**, misalnya `uqfoctte_pasardigital05`, beserta user-nya. Beri user itu hak ALL pada database tersebut.
   Jangan memakai database Pengawalan karena di sana ada data asli.
2. Di phpMyAdmin, pilih database baru tadi, buka **Import**, lalu pilih `install.sql`.
3. Ubah `config.php` dengan nilai DB_NAME, DB_USER, dan DB_PASS dari cPanel, lalu isi
   `BASE_URL = 'https://gembalausaha.online/pasardigital05'`.
4. Unggah seluruh isi `htdocs\pasardigital05` ke `public_html/website_6b234ceb/pasardigital05/`. File `.htaccess` (tersembunyi) ikut diunggah. Pastikan folder `uploads/` bisa ditulis (izin 755).
5. Buka `https://gembalausaha.online/pasardigital05/login.php`, masuk dengan **admin / admin123**, lalu **langsung ganti password**.
6. Buat akun subadmin di menu **Admin & Subadmin**.

## Build APK (GitHub Actions)

1. Buat repo privat `asz619/pasar-digital-05`, lalu push folder ini ke branch `main`.
2. **Sekali saja:** buka Settings → Secrets → Actions, isi `KEYSTORE_PASSWORD` (minimal 6 karakter). Setelah itu jalankan workflow **Buat kunci rilis** dari tab Actions. Unduh artefaknya, isi secret `KEYSTORE_BASE64` dengan isi file `KEYSTORE_BASE64.txt`, dan simpan file `.jks`-nya di tempat aman.
   Tanpa langkah ini, setiap build memakai kunci acak, sehingga APK baru tidak bisa dipasang menimpa APK lama di HP anggota.
3. Setiap push ke `main` otomatis menghasilkan artefak `pasar-digital-05-apk` (disimpan 3 hari). Bagikan file APK-nya ke grup.

Alamat API diatur di `lib/api.dart` (`alamatApi`).

## Endpoint API

| Endpoint | Fungsi |
|---|---|
| `api/auth.php?aksi=daftar / masuk / keluar / saya / profil` | Akun anggota (token Bearer) |
| `api/kategori.php` | Daftar kategori, kota, jenis izin |
| `api/usaha.php?q=&jenis=&kategori_id=&kota=&lat=&lng=&urut=terdekat&hal=` | Pencarian usaha yang sudah disetujui |
| `api/usaha.php?id=` | Detail usaha |
| `api/usaha_saya.php` · `?aksi=simpan` · `?aksi=hapus` | Usaha milik anggota yang login |
