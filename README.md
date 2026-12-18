# 240605110082 — Muhammad Alif Mujaddid — Praktikum Mobile Programming A

- **Nama** Muhammad Alif Mujaddid
- **NIM** 240605110082
- **Kelas** Mobile Programming Practicum A

Repositori ini berisi satu aplikasi Flutter yang menggabungkan praktikum dan tugas Modul 01–13. Setiap modul dapat dibuka dari menu **Praktikum Mobile**.

## Tugas UTS dan UAS

- **UTS — Praktikum Modul 01–13:** dokumentasi dan source code tersedia di branch ini.
- **UAS — Jelajah Indonesia:** [lihat aplikasi dan laporan di branch `uas-jelajah-indonesia`](https://github.com/addid-cloud/240605110082-Muhammad-Alif-Mujaddid-Praktikum-Mobile-Programming-A/tree/uas-jelajah-indonesia). Laporan tersedia dalam PDF dan DOCX.

## Struktur proyek

- [`lib/main.dart`](lib/main.dart) menjalankan aplikasi.
- [`lib/modules/`](lib/modules/) berisi kode Modul 01–13 dan laporan yang tersedia.
- [`lib/routes/`](lib/routes/) mendaftarkan rute aplikasi dengan GetX.
- [`assets/icon/`](assets/icon/) menyimpan ikon yang digunakan pada beberapa modul.

## Daftar modul

| Modul | Materi | Laporan |
| --- | --- | --- |
| [01](lib/modules/modul_1/) | Aplikasi Flutter pertama dan tampilan `Hello, World!` | [PDF](lib/modules/modul_1/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [02](lib/modules/modul_2/) | Tata letak dengan `Row` dan `Column` | [PDF](lib/modules/modul_2/240605110082_Muhammad%20Alif%20Mujaddid%20%281%29.pdf) |
| [03](lib/modules/modul_3/) | Perataan widget dan tampilan cuaca | [PDF](lib/modules/modul_3/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [04](lib/modules/modul_4/) | `Flexible` dan tata letak halaman pemutar musik | [PDF](lib/modules/modul_4/240605110082_Muhammad%20Alif%20Mujaddid%20%281%29.pdf) |
| [05](lib/modules/modul_5/) | `SizedBox`, `Spacer`, `Card`, dan tampilan lagu | [PDF](lib/modules/modul_5/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [06](lib/modules/modul_6/) | `GridView`, `ListView`, dan daftar berita serta gim dari API | [PDF](lib/modules/modul_6/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [07](lib/modules/modul_7/) | Navigasi antarhalaman dengan `Navigator.pushNamed` | [DOCX](lib/modules/modul_7/240605110082_muhammad%20alif%20mujaddid.docx) |
| [08](lib/modules/modul_8/) | Named route dan pengiriman argumen berupa informasi gim | [DOCX](lib/modules/modul_8/240605110082_muhammad%20alif%20mujaddid%20%281%29.docx) |
| [09](lib/modules/modul_9/) | Pengelolaan state dengan `setState` pada tombol suka dan penghitung tasbih | [PDF](lib/modules/modul_9/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [10](lib/modules/modul_10/) | Daftar dan detail gim menggunakan API FreeToGame | [PDF](lib/modules/modul_10/240605110082_Muhammad%20Alif%20Mujaddid%20%281%29.pdf) |
| [11](lib/modules/modul_11/) | Tasbih digital dengan GetX, indikator progres, dan tombol reset | [PDF](lib/modules/modul_11/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [12](lib/modules/modul_12/) | Reverse geocoding dari koordinat tetap | [PDF](lib/modules/modul_12/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |
| [13](lib/modules/modul_13/) | Demo pengelolaan postingan dengan REST API JSONPlaceholder | [PDF](lib/modules/modul_13/240605110082_Muhammad%20Alif%20Mujaddid.pdf) |

## Penjelasan Modul 1–13

### Modul 01 — Pengenalan Flutter

Halaman **Program Pertamaku** dibuat sebagai `StatelessWidget` untuk memperkenalkan struktur dasar layar Flutter. `Scaffold` menyediakan `AppBar` dan area konten, lalu `Center` menempatkan teks `Hello, World!` di tengah layar.

### Modul 02 — Tata letak dengan Row dan Column

Praktikum menyusun kotak ikon secara vertikal dengan `Column`. Pada tugas, dua `Row` di dalam `Column` membentuk susunan empat ikon berlabel. Setiap ikon memakai widget `IconContainerWidget` yang dapat digunakan kembali dengan warna, ikon, dan teks berbeda.

### Modul 03 — Perataan widget dan tampilan cuaca

Demo menempatkan tiga kotak berukuran berbeda dalam satu `Row` yang berada di tengah layar. Tugas menerapkan `MainAxisAlignment.spaceEvenly` untuk meratakan jarak antara nama kota, suhu, dan prakiraan tiga hari pada contoh tampilan cuaca Malang dengan data statis.

### Modul 04 — Pembagian ruang dengan Flexible dan Expanded

Demo memperlihatkan bagaimana `Flexible` dengan `FlexFit.loose` memberi batas ukuran, sedangkan `Expanded` mengisi jatah ruang yang tersedia. Tugas menerapkan kedua widget tersebut untuk mengatur lebar kontrol pada tampilan pemutar musik.

### Modul 05 — Ukuran, jarak, dan kartu

`SizedBox` menetapkan ukuran widget atau jarak tetap, sedangkan `Spacer` membagi ruang kosong berdasarkan nilai `flex`. Demo `Card` mengelompokkan informasi wisata Bromo, lalu tugas memakai pola kartu untuk menampilkan judul lagu, nama artis, dan ikon favorit.

### Modul 06 — GridView dan ListView

Demo dasar menyusun item lokal dalam kisi dan daftar. `GridView.builder` dan `ListView.builder` memakai data berita teknologi dari API, sedangkan tugas menampilkan katalog gim FreeToGame dalam daftar yang bisa digulir.

### Modul 07 — Navigasi antarhalaman

Praktikum mendaftarkan halaman awal dan `/tujuan` sebagai rute bernama. Tombol **Ke halaman tujuan** membuka layar kedua dengan `Navigator.pushNamed`, lalu `Navigator.pop` mengembalikan pengguna ke halaman sebelumnya.

### Modul 08 — Pengiriman data melalui named route

Halaman awal mengambil informasi gim dari FreeToGame. Saat pengguna membuka halaman tujuan, `Navigator.pushNamed` mengirim objek `ScreenArgument`. Halaman tujuan mengambil argumen melalui `ModalRoute` dan menampilkan sampul, judul, serta deskripsi gim.

### Modul 09 — Pengelolaan state dengan StatefulWidget

Demo tombol suka memakai `setState` untuk memperbarui ikon dan jumlah suka saat pengguna menekan tombol. Tugas menerapkan pola yang sama pada penghitung tasbih hingga 33. `ValueNotifier` meneruskan persentase hitungan ke indikator progres berbentuk lingkaran, dan tombol reset mengembalikannya ke nol.

### Modul 10 — Katalog gim dan deserialisasi JSON

Aplikasi mengambil daftar gim dari FreeToGame dan mengirim ID gim yang dipilih ke halaman detail untuk memuat data tambahan. Respons JSON dipetakan ke model `Game` dan `Detailgame`. `FutureBuilder` menangani tampilan pemuatan, galat, dan data, sedangkan halaman detail menyajikan persyaratan sistem, tangkapan layar, serta deskripsi yang dapat diperluas.

### Modul 11 — Pengelolaan state reaktif dengan GetX

`CTasbihPage` menyimpan hitungan dan progres sebagai variabel reaktif dengan `.obs`. Widget `Obx` memperbarui angka dan bilah progres ketika pengguna menambah hitungan hingga 33 atau menekan tombol reset.

### Modul 12 — Lokasi dan reverse geocoding

Tombol **Tampilkan Lokasi Saat Ini** memanggil `placemarkFromCoordinates` dari paket `geocoding` dengan koordinat tetap. Aplikasi menampilkan kelurahan atau kecamatan dan kota berdasarkan hasil pertama. Selama pencarian berlangsung, indikator pemuatan tampil dan tombol dinonaktifkan. Pesan galat muncul jika pencarian gagal atau hasilnya kosong.

### Modul 13 — REST API JSONPlaceholder

Aplikasi memakai paket `http` untuk mengirim `POST`, `PUT`, dan `DELETE` ke JSONPlaceholder. Data dari respons tambah dan ubah ditampilkan dalam satu kartu. Penghapusan memakai dialog konfirmasi dan mengosongkan kartu setelah respons berhasil. Perubahan di JSONPlaceholder bersifat simulasi, dan permintaan `PUT` pada demo ini selalu diarahkan ke `/posts/1`.

## Cara menjalankan

Siapkan Flutter SDK dan jalankan emulator Android atau sambungkan perangkat Android. Dari folder utama proyek, jalankan perintah berikut.

```bash
flutter pub get
flutter devices
flutter run -t lib/main.dart
```

Pilih modul dari menu **Praktikum Mobile** setelah aplikasi terbuka. Siapkan koneksi internet untuk modul yang mengambil data dari API.


