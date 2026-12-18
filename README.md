# Jelajah Indonesia

Jelajah Indonesia adalah prototipe aplikasi mobile untuk menemukan destinasi
wisata nusantara. Beranda menggunakan data contoh lokal, sedangkan halaman
Jelajah dan Detail terhubung ke API Wisata Indonesia publik.

## Tugas UTS dan UAS

- **UTS — Praktikum Modul 01–13:** [lihat di branch `main`](https://github.com/addid-cloud/240605110082-Muhammad-Alif-Mujaddid-Praktikum-Mobile-Programming-A/tree/main).
- **UAS — Jelajah Indonesia:** [lihat aplikasi dan laporan di branch `uas-jelajah-indonesia`](https://github.com/addid-cloud/240605110082-Muhammad-Alif-Mujaddid-Praktikum-Mobile-Programming-A/tree/uas-jelajah-indonesia). Laporan tersedia dalam [PDF](Laporan_UAS_Jelajah_Indonesia.pdf) dan [DOCX](Laporan_UAS_Jelajah_Indonesia.docx).

## Halaman aplikasi

- **Masuk dan daftar** — akun lokal untuk demo, validasi email, kata sandi
  minimal 8 karakter, konfirmasi kata sandi, sesi tersimpan, dan akses tamu.
- **Akun** — profil singkat, jumlah destinasi tersimpan, dan keluar akun.

- **Beranda** — menampilkan destinasi pilihan, kategori, dan akses cepat ke
  halaman jelajah.
- **Jelajah** — mengambil daftar provinsi dan destinasi dari API, dengan
  pencarian berdasarkan nama/alamat serta filter kategori.
- **Disimpan** — menampilkan destinasi yang ditambahkan ke koleksi favorit.
- **Detail destinasi** — mengambil detail terbaru dari API dan menampilkan
  lokasi, alamat, kategori, rating, gambar, serta deskripsi. Halaman ini
  dibuka dari kartu destinasi dan memiliki kontrol untuk menyimpan favorit.

## Maps, akun, dan komentar

### Foto kenangan dan Feed

Tab **Feed** menampilkan kenangan perjalanan dari akun pada perangkat yang sama.
Masuk, tekan tombol tambah foto, pilih 1–4 foto JPG/PNG/WebP (maksimal 2 MB per
foto), isi destinasi, tanggal kunjungan, dan cerita opsional, lalu pilih
**Bagikan ke feed**. Dari detail wisata, tombol **Bagikan kenangan di sini**
mengisi destinasi secara otomatis. Foto dapat digeser dan diperbesar.

Feed menyediakan filter **Semua cerita** / **Kenangan saya**, suka per akun,
dan penghapusan unggahan sendiri setelah konfirmasi. Foto disalin ke IndexedDB
di Chrome atau database lokal aplikasi pada perangkat; bukan sekadar tautan
sementara ke galeri. Unggahan tetap tersedia setelah refresh, tetapi belum
disinkronkan ke server atau perangkat lain. Menghapus data situs/aplikasi juga
menghapus kenangan lokalnya.

Detail destinasi memiliki tombol **Buka Maps** dan **Petunjuk arah**. Google
Maps dibuka di aplikasi eksternal atau browser. Jika tautan Maps dari API tidak
tersedia, aplikasi mencari berdasarkan nama dan alamat/provinsi; pengguna
dapat memilih hasil lokasi serta titik awal perjalanan di Google Maps.
Integrasi ini tidak memerlukan API key dan tidak menyematkan peta di aplikasi.

Login/register memakai **akun lokal untuk demo**, sesuai lingkup proyek ini.
Tidak ada backend, verifikasi email, pemulihan kata sandi, atau sinkronisasi
antarperangkat. Kata sandi disimpan sebagai hash PBKDF2-HMAC-SHA256 dengan
salt acak dan 600.000 iterasi, bukan teks asli. Penyimpanan preferensi dan sesi
lokal bukan sistem otorisasi untuk aplikasi produksi; backend diperlukan untuk
penggunaan publik. Keluar akun menghapus sesi, tetapi mempertahankan koleksi.
Favorit disimpan permanen dan dipisahkan untuk setiap akun serta tamu.

Pengguna yang masuk dapat menulis komentar pada detail wisata (1–500 karakter),
melihat nama penulis dan waktu, serta menghapus komentar sendiri setelah
konfirmasi. Tamu dapat membaca komentar dan membuka login dari detail.
Komentar dipisahkan per destinasi dan dibagikan antar akun **pada perangkat
yang sama**; komentar tidak dikirim ke API wisata atau server publik.

Beranda menggunakan foto lokal Raja Ampat, Bromo, dan Ubud, dengan fallback
ilustrasi untuk destinasi lainnya. Atribusi dan lisensi tersedia melalui detail
destinasi dan [kredit foto](assets/images/CREDITS.md).

Untuk membuat preview layar ponsel di `build/previews/`:

```sh
flutter test tool/preview_test.dart
```

Navigasi utama menggunakan `NavigationBar`, sedangkan detail destinasi dibuka
menggunakan `Navigator.push` melalui `MaterialPageRoute`.

## Struktur data

Model `Destination` berada di `lib/models/destination.dart`, `TourismProvince`
di `lib/models/tourism_province.dart`, dan pemanggilan HTTP/JSON di
`lib/services/tourism_api.dart`. Data contoh untuk beranda didefinisikan di
`lib/data/destinations.dart`.

## API Pariwisata

API yang digunakan: [Dokumentasi API Wisata Indonesia](https://public-api-wisata.vercel.app/).
API ini merupakan layanan pihak ketiga, bukan API resmi pemerintah, dan tidak
memerlukan API key. [Repositori sumber API](https://github.com/DevanoAlif22/public_api_wisata).

Base URL:

```text
https://public-api-wisata.vercel.app/api
```

Endpoint yang dipakai:

- `GET https://public-api-wisata.vercel.app/api/provinsi` — daftar provinsi.
- `GET https://public-api-wisata.vercel.app/api/wisata?kodeProvinsi=2` —
  daftar tempat wisata; contoh kode `2` adalah Bali.
- `GET https://public-api-wisata.vercel.app/api/detail?kodeProvinsi=2&place_id=3j93Diq8o` —
  detail tempat; contoh `place_id` tersebut adalah Tanah Lot.

Data awal Jelajah memilih Bali. Pengguna dapat memilih provinsi lain dari
dropdown. Koneksi internet diperlukan. API upstream tidak mengirim header
CORS. Flutter Web memakai proxy lokal `tool/web_server.py`; Android/iOS tetap
mengakses upstream langsung. Saat memakai server pengembangan Flutter di
localhost, API otomatis mengarah ke `http://127.0.0.1:8080/api`.
Build web yang di-host menggunakan `/api` pada origin yang sama.
Proxy hanya meneruskan tiga endpoint wisata yang diizinkan, tanpa mengubah data.
Rating API berupa angka, string angka, `-`, atau null ditangani oleh model.

### Menjalankan di Web tanpa error CORS

Dari folder proyek:

```sh
flutter build web --release
python tool/web_server.py
```

Buka http://127.0.0.1:8080. Tidak perlu ekstensi CORS atau flag
`--disable-web-security`. Server ini hanya untuk lokal, bukan server produksi.

Untuk pengembangan di Chrome dengan hot reload, cukup satu perintah:

```sh
python tool/run_web.py
```

Perintah ini mengaktifkan proxy wisata lalu menjalankan Flutter di Chrome.
Proxy yang sudah berjalan digunakan kembali. Port dapat diubah menggunakan
`--api-port 8081 --web-port 5174`. Di VS Code, pilih konfigurasi
**Jelajah Indonesia (Chrome + API)** dan tekan F5; proxy dijalankan otomatis.

Jika ingin menjalankan kedua proses secara terpisah, aktifkan
`python tool/web_server.py` terlebih dahulu, kemudian di terminal lain:

```sh
flutter run -d chrome --dart-define=TOURISM_API_BASE_URL=http://127.0.0.1:8080/api
```

`flutter run -d chrome` juga dapat digunakan saat proxy port 8080 sudah aktif.
Server pengembangan Flutter tidak menyediakan endpoint `/api` sendiri.
Untuk deployment publik, host build web dan reverse proxy `/api` pada domain
yang sama, atau tentukan backend CORS sendiri lewat `TOURISM_API_BASE_URL`.

Tes proxy lokal: `python -m unittest discover -s tool -p test_web_server.py`.
Tes model rating: `flutter test test/models/destination_rating_test.dart`.

## Menjalankan aplikasi

Pastikan Flutter SDK telah terpasang, lalu dari direktori proyek jalankan:

```sh
flutter pub get
flutter run
```

Untuk menjalankan pengujian widget:

```sh
flutter test
```

## Pengujian dan dokumentasi laporan

[Laporan UAS Jelajah Indonesia (PDF)](Laporan_UAS_Jelajah_Indonesia.pdf) ·
[Versi Word (DOCX)](Laporan_UAS_Jelajah_Indonesia.docx)

Laporan UAS memuat teknologi, alur pengguna, tangkapan layar tiap fitur,
dan hasil pengujian aplikasi.

[Laporan Praktikum Jelajah Indonesia (PDF)](Laporan_Praktikum_Jelajah_Indonesia.pdf)
mendokumentasikan empat sesi demonstrasi, status fitur, kendala, dan usulan
evaluasi untuk Aslab.

Untuk membuat APK Android dari direktori proyek:

```sh
flutter build apk --release
```

APK tersedia di `build/app/outputs/flutter-apk/app-release.apk` setelah build.

Pengujian mencakup pemetaan respons API dan pemanggilan endpoint, navigasi
beranda ke detail, penyimpanan destinasi ke koleksi, dan tampilan Jelajah
menggunakan API tiruan. Untuk laporan UTS, jalankan aplikasi pada
emulator/perangkat dan ambil tangkapan layar halaman beranda, jelajah, koleksi,
serta detail. Lampirkan gambar desain awal dari Figma atau referensi visual
pilihan pada laporan.
