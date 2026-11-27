# Pasar Digital 05

Aplikasi Android internal grup untuk mendata usaha anggota, baik produk maupun jasa.
APK dibagikan langsung ke anggota grup dan tidak dipasang di Play Store.

| Bagian | Lokasi |
|---|---|
| Aplikasi Flutter (folder ini) | `Documents\pasar-digital-05` |
| API + panel admin (CodeIgniter 4.7, MySQL) | `C:\xampp\htdocs\pasardigital05` → diunggah ke `gembalausaha.online/pasardigital05` |

## Peran

| Peran | Di mana | Bisa apa |
|---|---|---|
| **Umum** (pencari) | Aplikasi | Mencari usaha berdasarkan kata kunci, jenis produk/jasa, kategori, kota, atau yang terdekat. Bisa membuka detail, rute Google Maps, dan chat WhatsApp. |
| **Pengusaha** | Aplikasi | Semua yang bisa dilakukan Umum, ditambah mendaftarkan **1 usaha atau lebih**: brand, logo, kategori, deskripsi, perijinan (NIB/PIRT/Halal/BPOM/dll. beserta foto dokumen), lokasi (alamat + titik GPS), dan maksimal 6 foto. |
| **Subadmin** | Aplikasi (menu **Verifikasi**) | Anggota Umum/Pengusaha biasa yang diangkat Admin, dengan satu akun yang sama. Tetap bisa mencari dan memasang usaha sendiri. Di menu Verifikasi ia memverifikasi usaha (setujui, minta revisi, tolak, nonaktifkan), melihat dokumen izin, dan mengubah data anggota (nama, email, peran, aktif, reset password), **hanya untuk kelompoknya**. |
| **Admin** | Panel web | Melihat semua kelompok. Mereview usaha, mengangkat/mencabut subadmin, memindah anggota ke kelompok lain, menonaktifkan anggota, mengelola kategori dan akun admin, serta membaca log perubahan. |

Anggota Umum bisa beralih menjadi Pengusaha kapan saja lewat menu Akun.

### Kelompok & subadmin

Ada 14 kelompok, bernomor 0 sampai 13.
- Anggota memilih kelompoknya saat daftar di aplikasi. Setelah itu hanya Admin yang bisa memindahkannya (menu **Anggota & Subadmin**).
- Usaha ikut kelompok pemiliknya.
- Admin mengangkat subadmin dengan tombol **Angkat** di menu Anggota & Subadmin. Subadmin mengurus kelompok tempat ia terdaftar, dan satu kelompok boleh punya lebih dari satu subadmin. Menu Verifikasi muncul setelah ia membuka ulang aplikasi.
- Subadmin tidak bisa memverifikasi usahanya sendiri. Usaha itu diverifikasi subadmin lain di kelompoknya atau Admin.
- Subadmin tidak bisa mengubah datanya sendiri (lewat menu Akun), data sesama subadmin, kelompok, atau status subadmin. Semua itu urusan Admin.
- **Setiap perubahan data anggota tercatat di log**: siapa, kapan, dan nilai lama → baru. Password hanya ditulis "direset". Subadmin melihat log kelompoknya di tab Log, sedangkan Admin melihat semua log di menu **Log** panel.
- Beranda Admin menampilkan ringkasan per kelompok, termasuk kelompok yang belum punya subadmin.
- Pencarian di aplikasi tetap menampilkan usaha dari semua kelompok.

## Alur review

```
Pengusaha simpan ─► MENUNGGU ─► subadmin kelompok / admin ─► DISETUJUI (tampil di pencarian)
                                                          ├► PERLU REVISI (dengan catatan) ─► pengusaha perbaiki ─► MENUNGGU
                                                          └► DITOLAK (dengan catatan)
DISETUJUI ─► diubah pemilik ─► MENUNGGU lagi    DISETUJUI ─► NONAKTIF (diturunkan admin)
```

Logo dan foto usaha disimpan di `public/uploads/`. Foto dokumen izin disimpan di `writable/uploads/izin/`, yang tidak bisa diakses dari internet.
- Admin membukanya lewat panel.
- Subadmin membukanya dari aplikasi lewat tautan bertanda tangan yang hanya berlaku 30 menit.
- Kunci tanda tangannya dibuat otomatis di `writable/kunci-tautan.key`.

## Memasang server di gembalausaha.online

Servernya memakai CodeIgniter 4. Seperti Pengawalan, file `.htaccess` di folder akar meneruskan semua permintaan ke `public/`.

1. Di cPanel, buka **MySQL Databases** lalu buat **database baru**, misalnya `uqfoctte_pasardigital05`, beserta user-nya. Beri user itu hak ALL pada database tersebut.
   Jangan memakai database Pengawalan karena di sana ada data asli.
2. Di phpMyAdmin, pilih database baru tadi, buka **Import**, lalu pilih `install.sql`. File ini juga mengisi tabel `migrations`, jadi `php spark migrate` tidak akan mengulang skema.
   Kalau punya akses SSH, bisa juga pakai `php spark migrate` lalu `php spark db:seed DataAwal`.
3. Unggah seluruh isi `htdocs\pasardigital05`, **termasuk folder `vendor/`**, ke `public_html/website_6b234ceb/pasardigital05/`. Jangan ikut unggah file `.env` lokal.
4. Di hosting, salin `env-hosting` menjadi `.env`, lalu isi nama, user, dan password database dari cPanel.
5. Pastikan folder `writable/` (termasuk `writable/uploads/izin`) dan `public/uploads/` bisa ditulis (izin 755).
6. Buka `https://gembalausaha.online/pasardigital05/login`, masuk dengan **admin / admin123**, lalu **langsung ganti password**.
7. Minta calon subadmin mendaftar di aplikasi dengan kelompoknya. Setelah itu tekan **Angkat** pada namanya di menu **Anggota & Subadmin**.

Kalau database sudah terlanjur diimpor dari `install.sql` versi sebelum ada kelompok, jalankan sekali `patch/001-kelompok.sql` di phpMyAdmin. File ini tidak perlu untuk database baru.

## Build APK (GitHub Actions)

1. Buat repo privat `asz619/pasar-digital-05`, lalu push folder ini ke branch `main`.
2. **Sekali saja:** buka Settings → Secrets → Actions, isi `KEYSTORE_PASSWORD` (minimal 6 karakter). Setelah itu jalankan workflow **Buat kunci rilis** dari tab Actions. Unduh artefaknya, isi secret `KEYSTORE_BASE64` dengan isi file `KEYSTORE_BASE64.txt`, dan simpan file `.jks`-nya di tempat aman.
   Tanpa langkah ini, setiap build memakai kunci acak, sehingga APK baru tidak bisa dipasang menimpa APK lama di HP anggota.
3. Setiap push ke `main` otomatis menghasilkan artefak `pasar-digital-05-apk` (disimpan 3 hari). Bagikan file APK-nya ke grup.

Alamat API diatur di `lib/api.dart` (`alamatApi`).

## Endpoint API

| Endpoint | Fungsi |
|---|---|
| `POST api/auth/daftar` (wajib `kelompok` 0–13) · `masuk` · `keluar` · `profil`, `GET api/auth/saya` | Akun anggota (token Bearer) |
| `GET api/kategori` | Daftar kategori, kota, jenis izin |
| `GET api/usaha?q=&jenis=&kategori_id=&kota=&lat=&lng=&urut=terdekat&hal=` | Pencarian usaha yang sudah disetujui |
| `GET api/usaha/{id}` | Detail usaha |
| `GET api/usaha-saya`, `POST api/usaha-saya/simpan`, `POST api/usaha-saya/hapus` | Usaha milik anggota yang login |
| `GET api/verifikasi/ringkasan`, `GET api/verifikasi/usaha?status=&q=&hal=`, `GET api/verifikasi/usaha/{id}`, `POST api/verifikasi/usaha/{id}/review` | Khusus subadmin: verifikasi usaha kelompoknya |
| `GET api/verifikasi/anggota?q=&peran=&hal=`, `POST api/verifikasi/anggota/{id}`, `GET api/verifikasi/log?hal=` | Khusus subadmin: ubah anggota kelompoknya (tercatat di log) |
| `GET api/verifikasi/izin/{id}?exp=&sig=` | Dokumen izin lewat tautan bertanda tangan (30 menit) |
