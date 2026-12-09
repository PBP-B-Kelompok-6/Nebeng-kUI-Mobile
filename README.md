# Nebeng-kUI Mobile

## Deskripsi Aplikasi
**Nebeng-kUI Mobile** adalah aplikasi *ride-sharing* atau berbagi tebengan berbasis *mobile* (Flutter) yang dikhususkan bagi mahasiswa di lingkungan Universitas Indonesia. Aplikasi ini merupakan perluasan ekosistem dari situs web **Nebeng-kUI** yang telah dibangun pada Proyek Tengah Semester, memungkinkan pengguna untuk menawarkan maupun mencari tumpangan saat berangkat dan pulang kampus secara praktis langsung dari perangkat seluler. Untuk mendorong partisipasi aktif, aplikasi ini juga dilengkapi dengan sistem *reward* (poin emisi) bagi pengguna yang memberikan tumpangan.

Manfaat aplikasi ini bagi sivitas akademika adalah membantu mahasiswa menghemat biaya transportasi, mengurangi kepadatan dan kesulitan mencari slot parkir di area kampus, serta berkontribusi langsung dalam menekan jejak emisi karbon dengan meminimalkan penggunaan kendaraan pribadi secara individu.

* **Tema Proyek:** Sustainable Living
* **Sub-tema:** Clean Energy & Carbon Footprint

---

## Anggota Kelompok
1. **Fadlan Fathul Islam** — `2506601275`
2. **Muhammad Ridho Anwar** — `2506595745`
3. **Andrew Chandra Halim** — `2506656431`
4. **Vincent Armando** — `2506618540`

---

## Peran dan Target Pengguna
**Target Pengguna:** Mahasiswa UI yang membawa kendaraan pribadi maupun mahasiswa yang membutuhkan tumpangan di sekitar lingkungan kampus.

**Peran Pengguna:**
1. **Pemberi Tebengan (*Driver*):** Pengguna yang membawa kendaraan pribadi (motor atau mobil) dan memiliki kapasitas kursi kosong untuk ditawarkan kepada mahasiswa lain.
2. **Pencari Tebengan (*Passenger*):** Pengguna yang mencari dan memesan tumpangan menuju atau dari lingkungan kampus.

> **Catatan:** Setiap akun pengguna bersifat fleksibel dan dapat berperan sebagai *Driver* maupun *Passenger* sesuai kebutuhan perjalanan.

---

## Daftar Modul dan Pembagian Kerja

Seluruh modul pada aplikasi *mobile* terhubung langsung dengan *web service* Django REST Framework (DRF) pada proyek situs web Nebeng-kUI:

### 1. Modul Profil, Kendaraan & Reward (*User Management*) — **Andrew Chandra Halim (`2506656431`)**
* **Deskripsi:** Mengelola informasi profil pengguna, pendataan kendaraan pribadi, serta tampilan sistem *reward* (poin pengurangan emisi) bagi pemberi tumpangan melalui antarmuka *mobile*.
* **Operasi CRUD via API:**
  * **Create:** Menambahkan data kendaraan baru (jenis kendaraan motor/mobil, pelat nomor, dan kapasitas kursi) melalui formulir *mobile*.
  * **Read:** Menampilkan halaman profil pengguna, daftar kendaraan terdaftar, dan akumulasi poin *reward* yang diperoleh *driver*.
  * **Update:** Memperbarui detail informasi profil atau kendaraan, serta sinkronisasi otomatis pembaruan poin *reward* ketika perjalanan tebengan selesai.
  * **Delete:** Menghapus data kendaraan yang sudah tidak digunakan.

### 2. Modul Forum Tebengan (*Social Media Feed*) — **Vincent Armando (`2506618540`)**
* **Deskripsi:** Menyediakan lini masa (*feed*) interaktif di aplikasi *mobile* bagi mahasiswa untuk memublikasikan dan menelusuri penawaran maupun pencarian tebengan.
* **Operasi CRUD via API:**
  * **Create:** Membuat unggahan tebengan baru (*"Mencari Tebengan"* atau *"Memberi Tebengan"*) lengkap dengan titik kumpul, tujuan, jadwal, dan kuota kursi maksimal.
  * **Read:** Mengambil dan menampilkan daftar unggahan tebengan yang masih berstatus aktif pada halaman utama forum.
  * **Update:** Memperbarui status unggahan secara otomatis menjadi *"Penuh"* (dan menyembunyikannya dari daftar aktif) apabila kapasitas kuota telah terpenuhi.
  * **Delete:** Menghapus unggahan tebengan yang dibuat oleh pengguna yang bersangkutan.

### 3. Modul Reservasi & Obrolan (*Booking & Chat*) — **Fadlan Fathul Islam (`2506601275`)**
* **Deskripsi:** Menangani proses pemesanan kursi tebengan serta fitur komunikasi (*chat*) untuk koordinasi titik temu antar-mahasiswa secara langsung di aplikasi *mobile*.
* **Operasi CRUD via API:**
  * **Create:** Membuat permintaan reservasi tebengan saat pengguna menekan tombol *"Join"* pada suatu unggahan, serta mengirimkan pesan baru di ruang obrolan.
  * **Read:** Menampilkan daftar kotak masuk (*Inbox*), status reservasi berjalan, dan riwayat percakapan antara *driver* dan *passenger*.
  * **Update:** Mengubah status reservasi oleh *driver* (*Diterima*, *Ditolak*, atau *Selesai*).
  * **Delete:** Membatalkan pengajuan reservasi yang masih tertunda atau menghapus riwayat pesan obrolan.

### 4. Modul Peta & Titik Kumpul (*Maps & Pick-up Points*) — **Muhammad Ridho Anwar (`2506595745`)**
* **Deskripsi:** Menampilkan lokasi titik kumpul strategis di sekitar kampus UI dan Depok (halte Bikun, stasiun KRL, gerbang kampus, dan area kos) serta mengelola titik kumpul favorit pengguna.
* **Operasi CRUD via API:**
  * **Create:** Menyimpan titik kumpul kustom atau favorit baru ke dalam daftar akun pribadi pengguna.
  * **Read:** Menampilkan daftar dan titik koordinat lokasi penjemputan strategis yang bersumber dari integrasi OpenStreetMap (Overpass API) pada backend Django.
  * **Update:** Menyunting catatan khusus pada titik kumpul favorit (contoh: *"Tunggu di depan pos satpam gerbang Kutek"*).
  * **Delete:** Menghapus titik kumpul dari daftar lokasi favorit pengguna.

---

## Alur Pengintegrasian Data dengan Web Service (Django REST Framework)

Aplikasi **Nebeng-kUI Mobile** menerapkan arsitektur *client-server* di mana seluruh penyimpanan *database* dan validasi logika bisnis tetap terpusat pada proyek situs web Django yang di-*deploy* di PWS, sedangkan aplikasi Flutter bertindak sebagai antarmuka pengguna (*client*).

Alur pertukaran data berjalan melalui tahapan berikut:
1. **Autentikasi & Manajemen Sesi:** Pengguna melakukan *login* atau *register* melalui layar autentikasi Flutter. Aplikasi mengirimkan kredensial secara asinkron menggunakan paket `pbp_django_auth` ke *endpoint* autentikasi DRF di PWS. Server memvalidasi akun dan mengembalikan *session cookie* yang disimpan oleh aplikasi untuk mengotorisasi permintaan berikutnya.
2. **Permintaan Data Asinkron (*HTTP Request*):** Saat pengguna membuka suatu halaman modul atau mengirimkan formulir, Flutter memanggil fungsi asinkron (`async`/`await`) untuk mengirim permintaan HTTP (`GET`, `POST`, `PUT`/`PATCH`, atau `DELETE`) ke *endpoint* URL Django REST Framework yang sesuai.
3. **Pemrosesan Logika Bisnis di Backend Django:** Server Django di PWS menerima permintaan tersebut, memverifikasi hak akses pengguna, menjalankan aturan bisnis (seperti pengecekan sisa kuota kursi atau perhitungan poin emisi), dan melakukan operasi pada *database* utama.
4. **Serialisasi & Rendering UI di Flutter:** Django REST Framework mengubah data dari *model* Django menjadi respons berformat **JSON** melalui *Serializer*. Aplikasi Flutter menerima respons JSON tersebut, memetakannya (*parsing*) ke dalam kelas *model* Dart (`fromJson`), dan memperbarui tampilan *widget* di layar secara reaktif.

---

### Endpoint API Modul Reservasi & Obrolan
- GET /api/reservasi/ — Mengambil daftar reservasi aktif (DITERIMA & arsip SELESAI < 12 jam) milik pengguna yang sedang login.
- POST /api/reservasi/join/<int:post_id>/ — Mengajukan permintaan reservasi nebeng pada suatu RidePost.
- POST /api/reservasi/<int:pk>/decide/ — Menerima (accept) atau menolak (reject) permintaan reservasi oleh driver.
- POST /api/reservasi/<int:reservasi_id>/selesaikan/ — Menyelesaikan perjalanan dan menambahkan poin reward ke driver.
- GET, POST /api/reservasi/<int:reservasi_id>/chat/ — Mengambil riwayat pesan atau mengirim pesan baru pada reservasi yang sudah diterima.
- PATCH, DELETE /api/chat/<int:pesan_id>/ — Mengubah atau menarik pesan terakhir yang dikirim pengguna.

### Endpoint API Modul Auth & Profil Rewards
Prefix semua endpoint: `/api/v1/`. Login memakai cookie sesi (`sessionid`), jadi request yang butuh login harus membawa cookie tersebut.

#### Auth
- POST /api/v1/auth/register/ — Mendaftarkan akun baru (`username`, `email`, `first_name`, `last_name`, `npm`, `password1`, `password2`). Tidak otomatis login. Error validasi dikembalikan per field di `errors`.
- POST /api/v1/auth/login/ — Masuk dengan `username` dan `password`, lalu server mengirim cookie sesi. Salah username atau password mengembalikan 401.
- POST /api/v1/auth/logout/ — Mengakhiri sesi pengguna yang sedang login.

#### Profil
- GET, PATCH /api/v1/profile/ — Mengambil profil pengguna yang sedang login (termasuk poin reward, saldo, jumlah perjalanan, dan CO2 yang dihemat), atau mengubah sebagian data (`first_name`, `last_name`, `npm`, `phone_number`, `faculty`, `bio`, `profile_picture`). Data akun, poin, dan saldo tidak bisa diubah lewat endpoint ini. Respons GET memuat ringkasan reward: `reward_points`, `balance`, `balance_display`, `exchange_lots` (jumlah paket yang bisa ditukar), `points_to_next` (poin menuju paket berikutnya), dan `progress_percent`.

#### Kendaraan
- GET, POST /api/v1/vehicles/ — Mengambil daftar kendaraan milik pengguna, atau menambah kendaraan baru (`vehicle_type`: motor/mobil/sepeda, `name`, `plate_number`, `capacity`). Pemilik diambil dari sesi, bukan dari body. Pelat nomor dinormalisasi (contoh: `B 4567 XYZ`) dan tidak boleh duplikat.
- GET, PUT, PATCH, DELETE /api/v1/vehicles/<int:vehicle_id>/ — Melihat, mengubah, atau menghapus satu kendaraan. Hanya kendaraan milik sendiri yang bisa diakses; milik orang lain mengembalikan 404. Hapus berhasil dengan 204.

#### Reward
Aturan: 1 paket = 100 poin = Rp 5.000. Pengguna mendapat 10 poin untuk setiap penumpang yang perjalanannya diselesaikan (dari modul Reservasi).

- POST /api/v1/rewards/redeem/ — Menukar poin reward menjadi saldo, dengan body `{"lots": <jumlah paket>}`. Poin dipotong dan saldo ditambah dalam satu proses sehingga poin tidak bisa negatif. Penukaran langsung berstatus disetujui dan dicatat sebagai `Redemption`. Berhasil dengan 201, berisi pesan hasil dan profil terbaru. Gagal dengan 400 kalau `lots` bukan angka, kurang dari 1 (minimal 1 paket / 100 poin), atau poin tidak cukup.

### Endpoint API Modul Maps & Titik Kumpul
- GET /api/v1/maps/titik/ — Mengambil daftar titik.
- POST /api/v1/maps/titik/<int:id>/star/ — Toggle star pada titik kumpul. Wajib login.
- GET /api/v1/maps/catatan/ — Mengambil daftar catatan penjemputan milik pengguna.
- POST /api/v1/maps/catatan/ — Membuat catatan baru.
- PATCH /api/v1/maps/catatan/<int:id>/ — Mengubah teks catatan.
- DELETE /api/v1/maps/catatan/<int:id>/ — Menghapus catatan.

### Endpoint API Modul Forum Tebengan
- GET /api/forum/posts/ — Mengambil daftar seluruh post tebengan aktif (publik) atau filter milik sendiri (`?mine=1`, wajib login).
- POST /api/forum/posts/ — Membuat post tebengan baru dengan memilih kendaraan, titik jemput, dan titik tujuan dari peta (wajib login).
- GET /api/forum/posts/<int:pk>/ — Mengambil detail terbaru suatu post tebengan (sisa kursi, koordinat peta, kendaraan, dan status reservasi).
- DELETE /api/forum/posts/<int:pk>/ — Menghapus post tebengan milik pengguna yang sedang login (hanya pembuat post).

## Tautan Penting
* **Tautan Deployment Web & API (PWS):** [https://muhammad-ridho52-nebengkui.pws.cs.ui.ac.id/](https://muhammad-ridho52-nebengkui.pws.cs.ui.ac.id/)
* **Tautan Desain UI/Wireframe Web (Referensi Proyek Tengah Semester):** [Figma Nebeng-kUI Web](https://www.figma.com/design/NBWjUCqdKOdoI8wgXfTb5E/Nebeng-kUI?node-id=0-1&t=calHUAJZhuKMqxEM-1)
* **Tautan Desain UI/Wireframe Mobile (Figma):** [Figma Nebeng-kUI Mobile](https://www.figma.com/design/NBWjUCqdKOdoI8wgXfTb5E/Nebeng-kUI?node-id=145-12232&p=f&t=gfpZS3Fg5zEIKI49-0)
* **Tautan Rilis APK (GitHub Releases & Bitrise):** [Tautan Rilis APK](https://github.com/PBP-B-Kelompok-6/Nebeng-kUI-Mobile/releases/tag/v1.0.0)
* **Tautan Video Promosi (Bonus):** *[Akan ditambahkan pada Pengumpulan Akhir]*

---

## AI DISCLOSURE
Fadlan Fathul Islam / 2506601275
   Saya menggunakan AI Gemini 4 Hydrogen sepanjang pengerjaan tugas ini, mulai dari alur kerja, penjelasan logika flutter, mempercepat penulisan kode dart, styling flutter, dan pembuatan unittest. Memang AI terasa sangat membantu untuk mempercepat pekerjaan terutama pekerjaan yang memerlukan pengetikan banyak, tapi penggunaan AI tetap harus dalam kendali manusia karena konteks AI itu lemah. berkali kali AI lupa tentang konteks logika yang saya inginkan sehingga pengambilan keputusan, penentuan pemakaian kode, dan juga hasil akhir tetap ada di tangan saya. berikut link pdf sebagian chat saya dengan gemini: https://drive.google.com/file/d/1D6mWDSVHB-0P0gdMRlyzcuPEJAiD7NB8/view?usp=sharing (terjadi error ketika mencoba share chat, mungkin karena saya hanya menggunakan satu sesi chat untuk semua hal sehingga sangat banyak jika dihitung semuanya(termasuk hal di luar pbp))

Vincent Armando / 2506618540
  Dalam pengembangan modul **Forum** (Backend Django REST Framework & Frontend Flutter) pada proyek **Nebeng-kUI**, saya menggunakan bantuan AI gemini dan claude sonnet.
  ### 1. Peran & Bantuan AI
  * **Perancangan Arsitektur & Boilerplate Kode:** Membantu menyusun kerangka awal *serializer*, *API views*, *URL routing*, dan *unit test* pada Django, serta pembuatan *model* JSON, *API service* terpisah (`forum_api.dart`), dan antarmuka layar (*feed*, *detail*, *form*) pada Flutter.
  * **Best Practices & Pencegahan Konflik:** Merekomendasikan pemisahan *service* API dari file bersama (`api_client.dart`) untuk mencegah konflik *merge*, serta menangani dekode UTF-8 pada respons HTTP.

  ### 2. Kelemahan & Keterbatasan AI yang Ditemui
  * **Tidak Memiliki Akses ke Lingkungan Eksekusi Lokal:** AI tidak dapat menjalankan server Django maupun Flutter SDK secara langsung sehingga kode yang dihasilkan hanya melewati pemeriksaan sintaksis tanpa pengujian *runtime*.
  * **Asumsi Konfigurasi & Konteks Tim yang Terbatas:** AI membuat asumsi terkait skema token autentikasi (menggunakan DRF *TokenAuthentication* standar) dan belum melihat seluruh struktur navigasi maupun modul anggota tim lain (seperti modul *Reservasi* dan *Login*).

  ### 3. Pekerjaan & Validasi Manual oleh Penulis
  * **Integrasi & Penyesuaian Kode:** Menyesuaikan *routing* pada `urls.py` utama proyek, menyambungkan navigasi layar forum ke menu/drawer aplikasi, serta menyelaraskan alur autentikasi dan relasi data dengan modul milik anggota tim lain.
  * **Pengujian & Verifikasi:** Menjalankan pengujian otomatis (`python manage.py test forum` dan `flutter analyze`), menguji antarmuka secara langsung di peramban/emulator, serta memastikan seluruh kode dipahami sepenuhnya sebelum di-*commit* ke repositori.

## Cara Menjalankan Proyek Secara Lokal
1. Pastikan **Flutter SDK** sudah terpasang dan terkonfigurasi dengan baik pada perangkat (verifikasi dengan menjalankan `flutter doctor`).
2. *Clone* repositori ini ke komputer lokal:
   ```bash
   git clone <URL_REPOSITORI_FLUTTER_KELOMPOK>
   cd <NAMA_FOLDER_PROYEK>
   ```
3. Unduh seluruh dependensi yang terdaftar pada `pubspec.yaml`:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi pada emulator Android, perangkat fisik yang terhubung via USB Debugging, atau peramban Chrome:
   ```bash
   flutter run
   ```

---