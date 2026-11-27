# 240605110082 — Muhammad Alif Mujaddid — Praktikum Mobile Programming A

- **Nama** Muhammad Alif Mujaddid
- **NIM** 240605110082
- **Kelas** Mobile Programming Practicum A

Repositori ini berisi satu aplikasi Flutter yang menggabungkan praktikum dan tugas Modul 01–13. Setiap modul dapat dibuka dari menu **Praktikum Mobile**.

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

## Penjelasan Modul 12 dan 13

### Modul 12 — Reverse geocoding

Tombol **Tampilkan Lokasi Saat Ini** mengubah koordinat yang sudah ditetapkan di kode menjadi nama kelurahan atau kecamatan dan kota. Modul ini menggunakan paket `geocoding` dan menampilkan indikator pemuatan serta pesan jika pencarian alamat gagal.

### Modul 13 — REST API JSONPlaceholder

Modul ini menggunakan paket `http` untuk mengirim permintaan `POST`, `PUT`, dan `DELETE`. Aplikasi menampilkan postingan dari respons API, menyediakan formulir tambah dan ubah, serta meminta konfirmasi sebelum menghapus. Operasi melalui JSONPlaceholder bersifat simulasi. Permintaan `PUT` pada implementasi saat ini diarahkan ke `/posts/1`.

## Cara menjalankan

Siapkan Flutter SDK dan jalankan emulator Android atau sambungkan perangkat Android. Dari folder utama proyek, jalankan perintah berikut.

```bash
flutter pub get
flutter devices
flutter run -t lib/main.dart
```

Pilih modul dari menu **Praktikum Mobile** setelah aplikasi terbuka. Siapkan koneksi internet untuk modul yang mengambil data dari API.

## Sumber kode awal

Proyek ini dikembangkan dari [nabilareyna/praktikum_mobile](https://github.com/nabilareyna/praktikum_mobile/tree/3cdb4900a141b73ae30dd26b7eee3caaf619d897).
