# TIX — Aplikasi Manajemen Penjualan Tiket Acara

Aplikasi mobile berbasis **Flutter** untuk membantu panitia acara musik mengelola event, kategori tiket, transaksi penjualan, e-ticket berbasis QR Code, check-in pengunjung, dan laporan penjualan.

TIX menggunakan **SQLite sebagai penyimpanan lokal**, sehingga data dapat dikelola secara offline dan tetap tersimpan ketika aplikasi ditutup.

## Identitas Pengembang

| Informasi | Keterangan |
|---|---|
| Nama | I Nyoman Prema Duta |
| NIM | 2401010048 |
| Mata Kuliah | Pemrograman Mobile |
| Nama Aplikasi | TIX |
| Platform | Android |

## Fitur Utama

### 1. Manajemen Event
- Menambahkan, melihat, mengubah, dan menghapus event.
- Mengelola nama event, tanggal pelaksanaan, dan batas waktu Early Bird.
- Mempertahankan riwayat transaksi event yang telah dihapus.

### 2. Manajemen Kategori Tiket
- Mengelola kategori tiket untuk setiap event.
- Mengatur nama kategori, harga, dan kuota tiket.
- Memantau jumlah tiket terjual dan sisa kuota.

### 3. Transaksi Penjualan Tiket
- Mencatat transaksi pembelian tiket oleh panitia.
- Menghasilkan kode tiket unik untuk setiap tiket.
- Menerapkan diskon Early Bird sebesar 20%.
- Membatasi pembelian maksimal 4 tiket per nomor telepon untuk setiap event.
- Memvalidasi ketersediaan kuota sebelum transaksi diproses.

### 4. E-Ticket dan QR Code
- Menghasilkan QR Code untuk setiap tiket.
- Menampilkan detail tiket dan kode tiket unik.
- Memudahkan proses verifikasi tiket pengunjung.

### 5. Check-in Pengunjung
- Melakukan check-in melalui pemindaian QR Code.
- Mendukung input kode tiket secara manual.
- Mencegah penggunaan kode tiket yang sama lebih dari satu kali.
- Menyimpan status dan waktu check-in.

### 6. Laporan Penjualan
- Menampilkan jumlah tiket terjual berdasarkan kategori.
- Menampilkan sisa kuota tiket.
- Menampilkan total pendapatan berdasarkan transaksi yang berhasil.
- Menampilkan informasi check-in pengunjung.

## Business Rules

TIX menerapkan aturan bisnis berikut:

| Aturan | Ketentuan |
|---|---|
| Early Bird | Diskon 20% untuk pembelian pada atau sebelum tanggal batas Early Bird. |
| Batas Pembelian | Maksimal 4 tiket per nomor telepon untuk setiap event. |
| Ketersediaan Kuota | Transaksi ditolak jika kuota tiket tidak mencukupi. |
| Kode Tiket | Setiap tiket memiliki kode unik. |
| Check-in | Satu kode tiket hanya dapat digunakan untuk satu kali check-in. |

## Teknologi yang Digunakan

| Teknologi | Kegunaan |
|---|---|
| Flutter | Framework pengembangan aplikasi |
| Dart | Bahasa pemrograman |
| Riverpod | State management |
| GoRouter | Navigasi aplikasi |
| SQLite (sqflite) | Penyimpanan data lokal |
| qr_flutter | Pembuatan QR Code |
| mobile_scanner | Pemindaian QR Code |
| intl | Format tanggal dan mata uang |
| uuid | Pembuatan identifier unik |

## Struktur Proyek

```text
TIX/
├── android/
├── assets/
├── docs/
│   └── screenshots/
├── lib/
│   ├── core/
│   │   ├── database/
│   │   ├── errors/
│   │   ├── router/
│   │   ├── theme/
│   │   └── utils/
│   ├── models/
│   ├── providers/
│   ├── repositories/
│   └── views/
│       └── widgets/
├── test/
├── web/
├── windows/
├── .gitignore
├── analysis_options.yaml
├── pubspec.lock
├── pubspec.yaml
└── README.md
```

## Instalasi dan Menjalankan Aplikasi

### Persyaratan
- Flutter SDK
- Dart SDK (termasuk dalam Flutter)
- Android Studio atau Visual Studio Code
- Android SDK

### Langkah Menjalankan

1. Clone repository:

```bash
git clone https://github.com/USERNAME/TIX.git
```

2. Masuk ke direktori project:

```bash
cd TIX
```

3. Instal dependencies:

```bash
flutter pub get
```

4. Periksa kode:

```bash
flutter analyze
```

5. Jalankan pengujian:

```bash
flutter test
```

6. Jalankan aplikasi:

```bash
flutter run
```

## Build APK

Untuk membuat APK versi release, jalankan:

```bash
flutter build apk --release
```

File APK akan tersedia pada:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Screenshots Aplikasi

Berikut dokumentasi tampilan aplikasi TIX.

### 1. Daftar Event

![Daftar Event](docs/screenshots/01-daftar-acara.jpeg)

### 2. Detail Event dan Kategori Tiket

![Detail Event](docs/screenshots/02-detail-acara.jpeg)

### 3. Transaksi Penjualan Tiket

![Transaksi Penjualan](docs/screenshots/03-pembelian-tiket.jpeg)

### 4. E-Ticket dan QR Code

![E-Ticket QR](docs/screenshots/04-e-ticket-qr.jpeg)

### 5. Check-in Pengunjung

![Check-in](docs/screenshots/05-check-in.jpeg)

### 6. Laporan Penjualan

![Laporan Penjualan](docs/screenshots/06-laporan-penjualan.jpeg)

## Pengujian

Pengujian dilakukan menggunakan Flutter Test untuk memeriksa fungsionalitas dan aturan bisnis aplikasi.

Jalankan perintah:

```bash
flutter test
```

Pemeriksaan kualitas kode dilakukan menggunakan:

```bash
flutter analyze
```

## Penyimpanan Data

TIX menggunakan SQLite sebagai database lokal untuk menyimpan data event, kategori tiket, transaksi, tiket, dan status check-in.

Data disimpan secara lokal pada perangkat sehingga aplikasi dapat digunakan tanpa koneksi internet.

---

**TIX — Event Ticket Management Application**

Developed by **I Nyoman Prema Duta**  
NIM: **2401010048**