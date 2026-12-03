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
| **Umum** (pencari) | Aplikasi | Mencari usaha berdasarkan kata kunci, jenis produk/jasa, kategori, dan **wilayah** (seluruh provinsi atau satu kabupaten/kota di Jateng/DIY). Bisa membuka detail dan chat WhatsApp pengusaha, termasuk untuk meminta lokasi Google Maps. |
| **Pengusaha** | Aplikasi | Semua yang bisa dilakukan Umum, ditambah mendaftarkan **1 usaha atau lebih**: brand, kategori + subkategori, deskripsi, perijinan (cukup tandai **sudah/belum** untuk NIB, PIRT, Halal, BPOM, dll.), lokasi (alamat + pilihan **ada/tidak ada di Google Maps**; lokasinya diminta pencari lewat WhatsApp), **logo**, maksimal 6 **foto produk**, dan maksimal 3 **foto tempat usaha**. Juga bisa membuat **promo** yang tampil di beranda semua anggota dan memasang **lowongan pekerjaan**. |
| **Subadmin** | Aplikasi (menu **Verifikasi**) | Anggota Umum/Pengusaha biasa yang diangkat Admin, dengan satu akun yang sama. Tetap bisa mencari dan memasang usaha sendiri. Di menu Verifikasi ia menyetujui/menolak **pendaftar baru**, memverifikasi usaha (setujui, minta revisi, tolak, nonaktifkan), melihat dokumen izin, menurunkan promo yang tidak pantas, dan mengubah data anggota (nama, email, peran, aktif, reset password), **hanya untuk kelompoknya**. |
| **Admin** | Panel web | Melihat semua kelompok. Menyetujui pendaftar (terutama di kelompok yang belum punya subadmin), mereview usaha, mengawasi promo, mengangkat/mencabut subadmin, memindah anggota ke kelompok lain, menonaktifkan anggota, mengelola kategori/subkategori dan akun admin, serta membaca log perubahan. |

Anggota Umum bisa beralih menjadi Pengusaha kapan saja lewat menu Akun.

### Pendaftaran

1. Pendaftar mengisi nama, nomor HP, password, peran, dan **memilih kelompoknya** (0–13) di aplikasi.
2. Akunnya berstatus **menunggu verifikasi**. Ia bisa masuk, tetapi hanya melihat layar "Menunggu verifikasi" dengan tombol **Cek status lagi**.
3. Subadmin kelompok yang dipilih melihatnya di tab **Pendaftar** menu Verifikasi (terfilter otomatis ke kelompoknya), lalu **Setujui** atau **Tolak** dengan alasan. Kelompok yang belum punya subadmin diurus Admin lewat menu **Anggota & Subadmin** (saringan "Pendaftaran: Menunggu verifikasi").
4. Setelah disetujui, pendaftar bisa memakai aplikasi sepenuhnya. Bila ditolak, alasannya tampil di layarnya.
5. Keputusan ini tercatat di log. Salah pilih kelompok: subadmin menolak dengan catatan, lalu Admin memindah kelompok dan menyetujuinya.

Beranda panel menampilkan jumlah pendaftar yang menunggu, total dan per kelompok. Anggota yang diangkat menjadi subadmin otomatis berstatus disetujui.

### Kategori & subkategori

Kategori punya dua tingkat: kategori utama dan subkategori. Contohnya **Makanan & Minuman** dengan subkategori Makanan Berat, Snack & Camilan, Kue & Roti, Minuman, Frozen Food, Bumbu/Sambal/Rempah, serta Katering & Nasi Kotak.
- Kolom **Muncul untuk** (dulu "Untuk") menentukan di jenis usaha mana kategori itu bisa dipilih dan disaring: usaha produk, usaha jasa, atau keduanya. Subkategori selalu ikut jenis induknya.
- Admin menambah subkategori di menu **Kategori** dengan memilih **Induk**.
- Di formulir usaha, pengusaha memilih kategori lalu subkategori (opsional, "Lainnya / campuran" = kategori utama saja).
- Di pencarian, memilih kategori utama ikut menampilkan semua usaha di subkategorinya. Nama kategori tampil sebagai "Makanan & Minuman › Snack & Camilan".
- **Usaha yang tidak ada di daftar:** pengusaha memilih kategori **Lainnya** lalu wajib menulis **usulan kategori** (mis. "Jasa pijat refleksi"). Usulan ikut dicari lewat kata kunci dan tampil di detail usaha.
- Admin melihat usulan di bagian atas menu **Kategori** (angka di menu Konten), dikelompokkan per nama beserta jumlah usahanya. Satu klik **Terapkan** membuat kategori utama/subkategori baru dari usulan, atau mengarahkannya ke kategori yang sudah ada, lalu memindah semua usaha dengan usulan itu ke sana (status review tidak berubah). **Abaikan** menghapus usulan dan membiarkan usaha tetap di Lainnya.
- **Admin bisa mengganti jenis dan kategori usaha anggota; subadmin hanya kategorinya** bila pemilik salah pilih (mis. tercatat "Produk & Jasa" padahal hanya jasa, atau warung makan tercatat non-kuliner). Admin: pilihan jenis + kategori dan tombol **Simpan jenis & kategori** di halaman detail usaha panel (semua kelompok). Subadmin: tombol **Ganti kategori** di layar Verifikasi usaha (hanya kelompoknya, bukan usaha milik sendiri; daftar kategorinya sesuai jenis usaha). Kategori harus cocok dengan jenisnya (kategori khusus produk tidak bisa untuk usaha jasa saja, dan sebaliknya); bila Admin mengganti jenis dan kategori lama tidak cocok, kategori harus dipilih sekaligus. Status review tidak berubah, usulan kategori dihapus bila kategori diganti, perubahan tercatat di riwayat usaha ("Diubah oleh …: jenis lama → baru; kategori lama → baru"), dan item yang sedang antre/tampil di beranda ikut pindah deret Kuliner/Non-kuliner.

### Promo

- Pengusaha membuat promo dari **Usaha Saya → Promo**: pilih usaha, judul, keterangan, periode (**maks. 30 hari**), dan gambar opsional. Satu usaha paling banyak **3 promo** yang berjalan/terjadwal.
- Promo **langsung tampil** di bagian atas beranda (tab Cari) semua anggota selama periodenya, asalkan usahanya sudah disetujui. Urutannya acak supaya adil. Pita promo disembunyikan saat anggota sedang mengetik kata kunci atau memakai saringan.
- Subadmin bisa **menurunkan** promo di kelompoknya (tab **Promo** menu Verifikasi, wajib alasan) atau menayangkannya lagi. Admin melakukan hal yang sama di menu **Promo** panel.
- Promo milik subadmin sendiri diurus subadmin lain atau Admin.

### Katalog produk/jasa

Setiap usaha bisa punya katalog: menu kuliner, barang, atau layanan jasa beserta harganya.
- Pengusaha membuka **Usaha Saya → Katalog produk/jasa & harga** (tombol di bawah tiap usaha). Satu usaha paling banyak **30 item**.
- Isi satu item: nama, harga (**harga tetap**, **mulai dari**, atau **harga nego**), satuan (porsi, pcs, per jam, dll.), keterangan maks. 300 huruf, foto maks. 3 (≤3 MB, dikecilkan aplikasi), dan ketersediaan **Tersedia / Habis / Pre-order**. Stok bisa diganti cepat dari menu titik tiga tanpa membuka formulir. Urutan diatur dengan tekan lama lalu geser.
- Item **langsung tampil** di detail usaha (bagian "Produk & harga" / "Layanan & harga") bila usahanya sudah disetujui, tanpa review. Pembeli bisa menekan ikon WhatsApp di tiap item untuk mengirim pesan siap kirim berisi nama item dan harganya. Item yang habis tidak bisa dipesan.
- Nama item ikut **pencarian kata kunci**: mencari "rendang" juga menemukan warung yang punya menu rendang.
- Subadmin bisa **menurunkan** item di kelompoknya (tab **Katalog** menu Verifikasi, wajib alasan) atau menayangkannya lagi. Admin melakukannya di menu **Usaha → Katalog produk/jasa** panel, atau di halaman detail usaha. Item milik subadmin sendiri diurus subadmin lain atau Admin. Item yang diturunkan tetap diturunkan walau diubah pemiliknya.
- Foto katalog disimpan di `public/uploads/katalog` (ikut ZIP cadangan berkas) dan ikut terhapus saat item atau usahanya dihapus.

### Beranda: produk & barang bekas bergilir

Saat belum ada kata kunci/saringan, tab **Cari** (beranda) berisi: quotes, promo, deret **Kuliner anggota**, deret **Produk & jasa non-kuliner**, deret **Barang bekas anggota**, lalu daftar usaha. Tiap deret berisi 5 kartu dan diakhiri kartu **Selengkapnya**.
- **Kuliner** = usaha berkategori *Makanan & Minuman* (atau subkategorinya). Selain itu masuk **non-kuliner**.
- Deret produk diisi lewat **antrian**: pemilik membuka katalog usahanya, ketuk titik tiga pada satu item → **Tampilkan di beranda**. Tiap deret menampilkan **5 item sekaligus**; tiap item tampil **2 jam**, lalu tempatnya diisi item berikutnya di antrian. Siapa pun dapat giliran, tinggal menunggu antrian.
- Satu usaha hanya boleh punya **1 item** yang antre atau sedang tampil. Setelah gilirannya selesai, pemilik bisa mengantrekan lagi (kembali di belakang). Layar katalog menampilkan urutan antrian dan perkiraan jam tampil; pemilik bisa membatalkan antrian atau menghentikan tampil lebih awal.
- Hanya item yang tayang, tidak habis, dari usaha yang disetujui yang bisa diantrekan. Item yang diturunkan subadmin/Admin, dihapus, atau usahanya tidak lagi disetujui otomatis keluar dari antrian dan beranda.
- Bila antrian kosong, deret tetap menampilkan item yang terakhir tampil agar beranda tidak kosong.
- **Selengkapnya** (tombol di judul deret atau kartu terakhir) di deret produk membuka daftar seluruh item katalog (pilihan Kuliner / Non-kuliner / Semua, dengan pencarian). Ketuk item untuk membuka detail usahanya.
- Deret **Barang bekas anggota** juga bergilir: **5 barang sekaligus**, masing-masing **2 jam** (kolom `barang_bekas.beranda_mulai/beranda_selesai`, patch 012). Semua barang yang tersedia antre **otomatis** (penjual tidak perlu menekan apa pun): yang belum pernah tampil didahulukan (terlama dipasang lebih dulu), sesudah itu yang paling lama tidak tampil. Barang yang dipesan, terjual, atau diturunkan langsung keluar dan tempatnya diisi barang berikutnya. **Selengkapnya** membuka daftar Barang Bekas.

### Rating & ulasan usaha

Anggota bisa menilai usaha milik anggota lain dengan **1–5 bintang** dan ulasan singkat (opsional, maks. 500 huruf).
- Di detail usaha ada bagian **Rating & ulasan anggota**: rata-rata, jumlah ulasan, sebaran bintang, 3 ulasan terbaru, dan **Lihat semua ulasan**. Tombol **Beri penilaian** / **Ubah penilaian saya** ada di bagian ini.
- Satu anggota **satu ulasan per usaha**. Ulasan bisa diubah atau dihapus kapan saja. Pemilik **tidak bisa** menilai usahanya sendiri. Hanya usaha yang sudah disetujui yang bisa dinilai.
- Rating tampil di kartu hasil pencarian (★ 4,5 (12)). Pencarian punya pilihan **Rating tertinggi**.
- Ulasan langsung tayang tanpa review. Admin bisa **menurunkan** ulasan yang tidak pantas di menu **Usaha → Rating & ulasan** panel (wajib alasan). Ulasan yang diturunkan tidak tampil dan tidak dihitung di rata-rata. Daftar Data Usaha di panel juga menampilkan rating tiap usaha.

### Barang bekas

Semua anggota yang sudah disetujui (tidak harus Pengusaha) bisa menjual barang bekas ke sesama anggota.
- Tempatnya di tab **Info → Barang Bekas**: cari, saring kategori dan wilayah, ketuk barang untuk melihat foto dan keterangannya, lalu **Tanya penjual lewat WhatsApp**.
- Tombol **Jual** (atau **Akun → Barang bekas saya**) membuka daftar barang sendiri. Isi satu barang: nama, kategori, kondisi (**Seperti baru / Baik / Layak pakai / Perlu perbaikan**), harga dan/atau **bisa nego**, keterangan maks. 1000 huruf, lokasi (provinsi, kab/kota, kecamatan), nomor WA (kosong = nomor HP akun), dan **1–4 foto** (≤5 MB).
- Paling banyak **10 barang yang belum terjual** per anggota. Tandai barang lewat menu titik tiga: **Tersedia**, **Sudah dipesan** (tetap tampil di bawah daftar), atau **Terjual** (hilang dari daftar, tetap ada di Barang bekas saya).
- Barang **langsung tampil**. Subadmin bisa menurunkan barang anggota kelompoknya (tab **Barang** menu Verifikasi, wajib alasan). Admin melakukannya di menu **Usaha → Barang bekas** panel. Barang yang diturunkan tetap diturunkan walau diubah penjualnya.
- Foto disimpan di `public/uploads/barang` (ikut ZIP cadangan berkas) dan ikut terhapus saat barang dihapus.

### Keluar otomatis (2 menit tidak aktif)

Data anggota bersifat pribadi, jadi aplikasi dan panel admin **keluar otomatis setelah 2 menit tanpa aktivitas**.
- **Aplikasi:** setiap sentuhan layar dihitung sebagai aktivitas. Mengetik di kolom isian juga dihitung, selama aplikasi tampil di layar. Aplikasi yang ditinggal ke latar belakang atau layar mati lebih dari 2 menit langsung kembali ke layar masuk dengan pesan alasannya. Begitu juga aplikasi yang ditutup lalu dibuka lagi setelah 2 menit.
- **Panel admin: tidak ada batas.** Admin tetap masuk sampai menekan **Keluar** (sesi berlaku paling lama 30 hari, diatur di `Config\Session::$expiration`). Karena itu, selalu tekan Keluar bila memakai komputer bersama.
- **Server ikut menjaga:** token aplikasi yang diam lebih dari 2 menit + 30 detik kelonggaran ditolak dan dihapus. Jadi aturan ini tetap berlaku walau aplikasi diakali. Selama anggota masih aktif, aplikasi memberi tanda ke server paling sering tiap 45 detik.
- Batasnya diatur di `Pasar::BATAS_DIAM` (server) dan `Api.batasDiam` (aplikasi). Keduanya harus sama.

### Ingat password (10 kali masuk)

Karena sering keluar otomatis, layar masuk punya centang **Ingat password di HP ini**.
- Setelah masuk dengan mengetik password, username/HP dan password terisi otomatis untuk **10 kali masuk** berikutnya. Sisa jatahnya tampil di bawah centang. Setelah jatah habis, password dihapus dan wajib diketik ulang. Mengetik ulang mengisi jatahnya kembali menjadi 10.
- Password yang diingat tidak bisa diintip lewat tombol mata, hanya bisa dihapus (tombol ×).
- Password yang diingat otomatis dihapus bila: centang dilepas lalu masuk, password ditolak server (mis. sudah direset admin), atau anggota mengganti password di menu Akun.
- Password disimpan di penyimpanan pribadi aplikasi (SharedPreferences, tidak terenkripsi). Pencadangan Android dimatikan (`allowBackup="false"` di workflow build) agar tidak ikut tersalin ke Google Drive. Jatah 10 kali diatur di `Api.batasIngat`.

### Informasi

- Admin menulis informasi di menu **Konten → Informasi** panel: kategori, judul, isi, gambar opsional, untuk **semua anggota** atau **satu kelompok** saja, dan bisa **disematkan** di urutan teratas.
- Tiga kategori, masing-masing satu tab di **Info** aplikasi (bersama tab Lowongan):
  - **Pengumuman**: dari pengurus grup. Informasi lama otomatis masuk ke sini.
  - **Vokasi**: pelatihan dan sertifikasi, misalnya dari BPVP.
  - **Umum**: misalnya sewa tempat usaha atau pameran.
- Anggota hanya melihat informasi untuk semua anggota dan untuk kelompoknya.
- **Postingan Instagram** (opsi kedua selain tulisan): di formulir pilih jenis **Postingan Instagram**, lalu tempel link share postingan/reels (Instagram › Bagikan › Salin link, mis. `https://www.instagram.com/p/ABC123/?igsh=...`). Server hanya menyimpan kodenya (`p/ABC123` / `reel/ABC123`, kolom `informasi.instagram`, patch 011). Aplikasi menampilkan **embed resmi Instagram** (foto/video, nama akun, caption) di halaman baca informasi lewat WebView (`lib/layar/instagram.dart`, paket `webview_flutter`), plus tombol **Buka di Instagram**. Di daftar tampil penanda "Postingan Instagram". Judul & isi opsional (catatan tambahan; judul kosong = "Postingan Instagram"). Panel menampilkan pratinjau embed saat mengubah.
  - Data tidak di-scrape dan foto tidak disalin ke server: semuanya dimuat langsung dari Instagram. Akun harus publik; bila postingan dihapus atau akun dikunci, tampil pesan "tidak bisa dimuat".
  - Link pendek `instagram.com/share/...` diikuti dulu ke alamat aslinya; bila gagal, buka link itu di browser lalu salin alamat lengkapnya.
- Gambar informasi tampil utuh di halaman baca; ketuk untuk membukanya layar penuh dan perbesar dengan cubit dua jari.

### Angka notifikasi di menu bawah

- Menu **Info** menampilkan angka (lencana merah) jumlah informasi, lowongan, dan barang bekas yang baru masuk sejak terakhir dilihat; tiap sub-tab (Pengumuman, Vokasi, Umum, Lowongan, Barang Bekas) punya angkanya sendiri. Angka sub-tab hilang saat sub-tab itu dibuka, dan daftarnya langsung dimuat ulang supaya yang baru terlihat.
- Menu **Cari** menampilkan angka produk/jasa katalog baru; hilang saat daftar produk **Selengkapnya** dibuka.
- Aplikasi menyimpan id terbesar yang sudah dilihat per jenis di HP, lalu menanyakan `GET api/baru` saat dibuka, saat kembali ke aplikasi, dan tiap 5 menit. Pertama kali pasang/masuk semuanya dianggap sudah dilihat (tidak langsung muncul angka besar). Milik sendiri tidak dihitung; di atas 99 tampil "99+".
- Ini notifikasi di dalam aplikasi, bukan notifikasi HP (push) saat aplikasi tertutup.

### Klik WhatsApp (laporan Admin)

- Setiap anggota menekan tombol WhatsApp di aplikasi tercatat (`POST api/klik-wa`, tabel `klik_wa`, patch 013): **Chat WhatsApp** dan **minta lokasi** di detail usaha, **Pesan lewat WhatsApp** pada item produk/jasa, **Tanya penjual** barang bekas, dan **Lamar** lowongan.
- Admin melihatnya di panel **Anggota → Klik WhatsApp**: siapa (nama, HP, kelompok), kapan, jenis, dan usaha/produk yang dihubungi; bisa disaring tanggal (bawaan 30 hari terakhir), jenis, kelompok, dan kata kunci. Di atas tampil total klik, jumlah anggota, dan 10 usaha yang paling banyak dihubungi.
- Klik ke usaha/barang milik sendiri tidak dicatat; klik berulang ke tujuan yang sama dalam 10 menit dihitung sekali. Yang tercatat adalah tombol ditekan; apakah chat benar-benar dikirim tidak bisa diketahui.

### Quotes beranda

- Admin mengelola **bank quotes** di menu **Konten → Quotes beranda** panel. Isi awalnya **300 quotes** bertema usaha, pelanggan, jualan, keuangan, kebiasaan, ketekunan, kejujuran, kerja sama, belajar, dan usaha digital (30 di antaranya dari bank quotes web manajemen harian).
- Beranda menampilkan **2 baris**: kalimat **tetap** "Gunakanlah Produk dan Jasa Kemah Abraham; dari kita, oleh kita dan untuk kita bersama" (diatur di `Api\Kutipan::TETAP`), lalu **1 quote harian** yang berganti otomatis secara bergiliran (zona WIB); 300 quotes habis dalam 300 hari tanpa berulang. Panel memperlihatkan quotes hari ini dan besok.
- Quote bisa **disematkan** (maks. 1) agar selalu tampil menggantikan giliran harian, disembunyikan, diubah, atau dihapus.
- **Unggah banyak quotes** dari file `.csv` (kolom 1 teks, kolom 2 oleh/sumber) atau `.txt`, atau tempel langsung (satu quote per baris; nomor/poin dibuang, sumber dipisah ` — `, ` | `, atau tab). Cocok untuk menyalin quotes dari chat atau catatan buku yang dijadikan konten. Quote yang sudah ada dilewati. Seluruh bank bisa diunduh sebagai CSV.
- Quotes tampil di bagian paling atas beranda (tab Cari), di atas pita promo, dan disembunyikan saat anggota sedang mencari atau memakai saringan.

### Cadangan database

- Khusus Admin utama: menu nama admin → **Cadangan database**.
- Unduh `.sql.gz` atau `.sql` berisi struktur dan isi semua tabel (sesi login `token_login` hanya strukturnya). Pulihkan lewat phpMyAdmin → Impor.
- Unduh ZIP foto & dokumen: berisi `public/uploads` (logo, foto usaha, gambar promo/informasi, foto katalog) dan `writable/uploads` (dokumen izin). Pulihkan dengan mengekstrak ZIP di folder aplikasi (yang berisi `app/`, `public/`, `writable/`).
- File cadangan memuat data pribadi anggota dan hash password: simpan di tempat aman.

### Foto: kompres, thumbnail & cache
- **Di HP sebelum diunggah:** aplikasi memperkecil foto (logo 800 px, foto usaha 1.600 px, katalog/barang/promo 1.280 px; kualitas 80–85%).
- **Di server saat disimpan** (`Pasar::olahGambar`, butuh ekstensi GD PHP): foto yang masih lebih besar dari batas folder (`Pasar::GAMBAR_MAKS`) diperkecil, JPG di atas 400 KB dikompres ulang, arah putar EXIF diluruskan, lalu dibuatkan **thumbnail 480 px** di `public/uploads/{folder}/thumb/` (nama file sama). Berlaku juga untuk gambar yang diunggah dari panel Admin. Thumbnail ikut terhapus bersama fotonya. Bila GD tidak aktif, foto tetap tersimpan apa adanya tanpa thumbnail.
- **Di aplikasi:** kartu & daftar (kotak <= 200 px) memakai thumbnail (`urlThumb` di `lib/widget.dart`); bila thumbnail belum ada, otomatis jatuh ke foto asli. Semua foto tersimpan di cache HP (`cached_network_image`) sehingga tidak diunduh ulang saat aplikasi dibuka lagi. Foto ukuran asli hanya dimuat di slide detail dan penampil layar penuh.
- **Foto lama** (diunggah sebelum fitur ini): Admin utama › menu nama admin › **Kompres foto** › **Proses foto lama**. Dikerjakan ±20 detik per klik; klik lagi sampai semua foto punya thumbnail. Halaman itu juga menampilkan jumlah & ukuran foto per folder.

### Lowongan pekerjaan

- Pengusaha memasang lowongan dari **Usaha Saya → Loker**: usaha, posisi, tipe (penuh waktu, paruh waktu, harian, magang, lepas/proyek), gaji opsional, tugas & syarat, nomor WA lamaran (kosong = WA usaha / HP pemilik), dan tanggal batas (**maks. 60 hari**). Satu usaha paling banyak **5 lowongan** dibuka.
- Lowongan **langsung tampil** di tab **Info → Lowongan** semua anggota sampai tanggal batas, asalkan usahanya sudah disetujui. Anggota bisa mencari dan menyaring per tipe, lalu menekan **Lamar lewat WhatsApp** (pesan sudah terisi).
- Subadmin bisa menurunkan lowongan di kelompoknya (tab **Loker** menu Verifikasi, wajib alasan). Admin melakukan hal yang sama di menu **Lowongan** panel.

### Kelompok & subadmin

Ada 14 kelompok, bernomor 0 sampai 13.
- Anggota memilih kelompoknya saat daftar di aplikasi. Setelah itu hanya Admin yang bisa memindahkannya (menu **Anggota & Subadmin**).
- Usaha ikut kelompok pemiliknya.
- Admin mengangkat subadmin dengan tombol **Angkat** di menu Anggota & Subadmin. Subadmin mengurus kelompok tempat ia terdaftar, dan satu kelompok boleh punya lebih dari satu subadmin. Menu Verifikasi muncul setelah ia membuka ulang aplikasi.
- Subadmin menyetujui pendaftar baru di kelompoknya (lihat **Pendaftaran** di atas).
- Subadmin tidak bisa memverifikasi usahanya sendiri. Usaha itu diverifikasi subadmin lain di kelompoknya atau Admin.
- Subadmin tidak bisa mengubah datanya sendiri (lewat menu Akun), data sesama subadmin, kelompok, atau status subadmin. Semua itu urusan Admin.
- **Ganti password anggota** (mis. anggota lupa password): Admin lewat tombol **Ganti password** di menu Anggota panel (semua anggota, termasuk subadmin); subadmin lewat Verifikasi › tab Anggota › ubah anggota › kolom **Reset password** (hanya kelompoknya, bukan dirinya sendiri atau sesama subadmin). Minimal 6 karakter. Setelah diganti, anggota itu otomatis keluar dari aplikasi di semua HP dan harus masuk dengan password baru; password yang diingat di HP-nya ikut terhapus saat ditolak server. Tercatat di log sebagai "password: direset".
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

Logo dan foto usaha disimpan di `public/uploads/`.

### Formulir usaha (sejak patch 004)

- **Perijinan:** cukup tandai **Sudah / Belum** untuk setiap jenis izin (NIB, PIRT, Sertifikat Halal, BPOM, SIUP, IUMK, NPWP Usaha), ditambah kolom bebas untuk izin lain. Tidak ada lagi nomor dan unggahan dokumen. Dokumen dari data lama tetap bisa dibuka Admin di panel dan subadmin lewat tautan 30 menit; dokumen itu ada di `writable/uploads/izin/` dan tidak bisa diakses dari internet.
- **Wilayah:** layanan hanya untuk **Jawa Tengah** (29 kabupaten + 6 kota) dan **DI Yogyakarta** (4 kabupaten + Kota Yogyakarta). Provinsi lalu kabupaten/kota dipilih lewat **dropdown**, dan pilihan kabupaten/kota menyesuaikan provinsinya. Daftarnya ada di `Pasar::WILAYAH` di server dan dikirim lewat `GET api/kategori`. Server menolak provinsi atau kabupaten/kota di luar daftar itu. Kecamatan dan kelurahan tetap diketik bebas.
- **Lokasi:** selain alamat, pemilik cukup memilih apakah usahanya **Ada / Tidak** di Google Maps. Tautan dan titik peta **tidak ditampilkan** di aplikasi. Bila "Ada", halaman usaha menampilkan "Lokasi tersedia di Google Maps", yang membuka WhatsApp ke pengusaha dengan pesan siap kirim untuk meminta lokasinya. Tombol Rute dan saringan **Terdekat** dihapus karena tidak ada lagi titik peta baru. Titik GPS dari data lama tetap tersimpan di database tetapi tidak dipakai.
- **Logo & foto:** logo punya isian sendiri. **Foto produk / jasa** (maks. 6) dan **foto tempat usaha** (maks. 3) diunggah terpisah. Sampul usaha memakai foto produk pertama, dan halaman usaha punya bagian "Tempat usaha" sendiri.

### Masuk dengan username

Saat daftar, anggota membuat **username** (3–30 karakter: huruf kecil, angka, titik, garis bawah, wajib ada hurufnya). Di layar masuk, kolomnya **Username atau nomor HP**, jadi keduanya bisa dipakai. Anggota lama yang belum punya username bisa membuatnya di **Akun → Ubah profil**, dan tetap bisa masuk dengan nomor HP.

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

Kalau database sudah terlanjur diimpor dari `install.sql` versi lama, jalankan patch yang belum pernah dijalankan, **berurutan**, masing-masing sekali di phpMyAdmin. Database baru dari `install.sql` terbaru tidak perlu patch.

| Patch | Isi |
|---|---|
| `patch/001-kelompok.sql` | Kelompok 0–13, subadmin lewat aplikasi, log anggota. |
| `patch/002-pendaftaran-subkategori-promo.sql` | Verifikasi pendaftaran (anggota lama otomatis disetujui), subkategori Makanan & Minuman, tabel promo. **Wajib** untuk gembalausaha.online yang dipasang 27 Nov 2026. |
| `patch/003-informasi-lowongan.sql` | Tabel informasi dan lowongan. Jalankan setelah 002. |
| `patch/004-username-maps-foto-izin.sql` | Username anggota, pilihan ada/tidak di Google Maps, jenis foto (produk/tempat), nomor izin jadi opsional. Jalankan setelah 003. |
| `patch/005-kategori-informasi-quotes.sql` | Kategori informasi (Pengumuman/Vokasi/Umum) dan tabel quotes beranda. Jalankan setelah 004. |
| `patch/006-bank-quotes-300.sql` | Bank quotes (giliran harian, sematkan) + isi awal 300 quotes. Jalankan setelah 005. |
| `patch/007-usulan-kategori.sql` | Kolom usulan kategori di usaha. Jalankan setelah 006. |
| `patch/008-katalog.sql` | Tabel katalog produk/jasa per usaha. Jalankan setelah 007. |
| `patch/009-ulasan-barang-bekas.sql` | Tabel rating & ulasan usaha dan tabel barang bekas. Jalankan setelah 008. |
| `patch/010-antrian-beranda.sql` | Tabel antrian produk tampil di beranda. Jalankan setelah 009. |
| `patch/011-informasi-instagram.sql` | Kolom `instagram` di tabel informasi (informasi berupa postingan Instagram). Jalankan setelah 010. |
| `patch/012-antrian-barang-bekas.sql` | Kolom giliran beranda di tabel barang bekas (deret barang bekas bergilir). Jalankan setelah 011. |
| `patch/013-klik-wa.sql` | Tabel `klik_wa` (catatan klik tombol WhatsApp untuk laporan Admin). Jalankan setelah 012. |

## Build APK (GitHub Actions)

1. Buat repo privat `asz619/pasar-digital-05`, lalu push folder ini ke branch `main`.
2. **Sekali saja:** buka Settings → Secrets → Actions, isi `KEYSTORE_PASSWORD` (minimal 6 karakter). Setelah itu jalankan workflow **Buat kunci rilis** dari tab Actions. Unduh artefaknya, isi secret `KEYSTORE_BASE64` dengan isi file `KEYSTORE_BASE64.txt`, dan simpan file `.jks`-nya di tempat aman.
   Tanpa langkah ini, setiap build memakai kunci acak, sehingga APK baru tidak bisa dipasang menimpa APK lama di HP anggota.
3. Setiap push ke `main` otomatis menghasilkan artefak `pasar-digital-05-apk` (disimpan 3 hari). Bagikan file APK-nya ke grup.

Alamat API diatur di `lib/api.dart` (`alamatApi`).

### Ikon & logo

Ikon aplikasi memakai konsep **Tas Belanja Digital**: tas krem bertali kunyit, angka 05, dan tiga piksel di atas latar hijau #0B6E4F.
- `grafis/android-res/` berisi ikon peluncur untuk semua kepadatan layar: ikon biasa, ikon bulat, dan ikon adaptif Android 8+ (lapisan depan + warna latar). Workflow menyalinnya ke `android/app/src/main/res/` saat build.
- `grafis/ikon-512.png` dipakai di layar Masuk. `grafis/ikon-1024.png` untuk keperluan lain (grup WA, spanduk). `grafis/pratinjau-ikon.png` menampilkan semua variannya.

## Endpoint API

| Endpoint | Fungsi |
|---|---|
| `POST api/auth/daftar` (wajib `kelompok` 0–13, `username`) · `masuk` (`login` = username atau nomor HP) · `keluar` · `profil`, `GET api/auth/saya` | Akun anggota (token Bearer) |
| `GET api/kategori` | Daftar kategori (dengan `induk_id` untuk subkategori), kota, jenis izin |
| `GET api/usaha?q=&jenis=&kategori_id=&provinsi=&kota=&urut=rating\|terdekat&hal=` | Pencarian usaha yang sudah disetujui (memuat `rating` & `jml_ulasan`) |
| `GET api/usaha/{id}` | Detail usaha (memuat ringkasan `ulasan` dan `boleh_menilai`) |
| `GET api/usaha/{id}/ulasan?hal=`, `POST api/ulasan/simpan` (`usaha_id`, `bintang`, `komentar`), `POST api/ulasan/hapus` | Rating & ulasan usaha |
| `GET api/barang?q=&kategori=&provinsi=&kota=&hal=` | Barang bekas yang masih dijual (perlu login) |
| `GET api/barang-saya`, `POST api/barang-saya/simpan`, `.../keadaan`, `.../hapus` | Barang bekas milik anggota yang login |
| `GET api/verifikasi/barang`, `POST api/verifikasi/barang/{id}` | Subadmin: barang bekas kelompoknya, turunkan/tayangkan |
| `GET api/promo` | Promo yang sedang berjalan (beranda) |
| `GET api/baru?pengumuman=&vokasi=&umum=&lowongan=&barang=&produk=` | Angka notifikasi menu bawah: per jenis `{baru, maks}` sejak id terakhir yang dilihat |
| `POST api/klik-wa` (`jenis`: usaha\|lokasi\|katalog\|barang\|lowongan, `id`) | Catat klik tombol WhatsApp |
| `GET api/beranda` | Deret beranda: `kuliner` & `non_kuliner` (5 item dari antrian) dan `barang` (5 barang bekas bergilir 2 jam, perlu login) |
| `GET api/produk?kelompok=kuliner\|non_kuliner&q=&kota=&hal=` | Semua item katalog yang tayang |
| `POST api/katalog-saya/beranda` (`id`), `POST api/katalog-saya/beranda-batal` (`usaha_id`) | Antrekan item ke beranda / batalkan; status antrian ada di `beranda` pada `GET api/katalog-saya` |
| `GET api/promo-saya`, `POST api/promo-saya/simpan`, `POST api/promo-saya/hapus` | Promo milik pengusaha yang login |
| `GET api/katalog-saya?usaha_id=`, `POST api/katalog-saya/simpan`, `.../stok`, `.../urutan`, `.../hapus` | Katalog produk/jasa milik pengusaha (detail usaha `GET api/usaha/{id}` sudah memuat item yang tayang) |
| `GET api/verifikasi/katalog`, `POST api/verifikasi/katalog/{id}` | Subadmin: item katalog kelompoknya, turunkan/tayangkan |
| `GET api/informasi?kategori=pengumuman\|vokasi\|umum&hal=` | Informasi untuk semua anggota + kelompok anggota yang login |
| `GET api/kutipan` | 2 quotes beranda hari ini (bergiliran dari bank quotes) |
| `GET api/lowongan?q=&tipe=&provinsi=&kota=&hal=`, `GET api/lowongan/{id}` | Lowongan yang masih dibuka |
| `GET api/lowongan-saya`, `POST api/lowongan-saya/simpan`, `POST api/lowongan-saya/hapus` | Lowongan milik pengusaha yang login |
| `GET api/usaha-saya`, `POST api/usaha-saya/simpan`, `POST api/usaha-saya/hapus` | Usaha milik anggota yang login |
| `GET api/verifikasi/ringkasan`, `GET api/verifikasi/usaha?status=&q=&hal=`, `GET api/verifikasi/usaha/{id}`, `POST api/verifikasi/usaha/{id}/review`, `POST api/verifikasi/usaha/{id}/kategori` (`kategori_id`) | Khusus subadmin: verifikasi usaha kelompoknya, ganti kategorinya |
| `GET api/verifikasi/anggota?q=&peran=&hal=`, `POST api/verifikasi/anggota/{id}`, `GET api/verifikasi/log?hal=` | Khusus subadmin: ubah anggota kelompoknya (tercatat di log) |
| `GET api/verifikasi/izin/{id}?exp=&sig=` | Dokumen izin lewat tautan bertanda tangan (30 menit) |
| `GET api/verifikasi/pendaftar?status=menunggu\|ditolak`, `POST api/verifikasi/pendaftar/{id}` | Khusus subadmin: setujui/tolak pendaftar kelompoknya (tercatat di log) |
| `GET api/verifikasi/promo`, `POST api/verifikasi/promo/{id}` | Khusus subadmin: turunkan / tayangkan lagi promo kelompoknya |
| `GET api/verifikasi/lowongan`, `POST api/verifikasi/lowongan/{id}` | Khusus subadmin: turunkan / tayangkan lagi lowongan kelompoknya |

Endpoint selain `api/auth/*`, `api/kategori`, `api/usaha`, `api/promo`, `api/kutipan`, dan `api/lowongan` menolak anggota yang pendaftarannya belum disetujui.
