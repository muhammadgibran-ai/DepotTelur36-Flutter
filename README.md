# DepotTelur36: Mobile POS & Inventory Management

Aplikasi **Point of Sales (POS) & Inventory Management Mobile** berbasis **Offline-First & Cloud Realtime Sync** untuk UMKM **DepotTelur36**.

## Tim Pengembang

| Role | Nama |
| :--- | :--- |
| **Project Manager (PM)** | **Rafli Abid Ghalid** |
| **Business Analyst (BA)** | **Mahier Mohammad Hinandar** |
| **Risk Manager (RM)** | **Muhammad Rakha Fadhlany** |
| **System Analyst 1 (SA-1)** | **Fakhri Shafwan Malik** |
| **System Analyst 2 (SA-2)** | **Muhammad Gibran Ramadhan** |

## Arsitektur & Tech Stack

- **Mobile Framework**: Flutter (Dart)
- **Software Architecture**: MVVM (*Model, View, ViewModel*) dengan *Repository Pattern*
- **Local Offline Database**: SQLite (`sqflite` skema versi 5) yang terdiri dari 9 tabel relasional (`supplier`, `petugas`, `customer`, `barang` termasuk kolom foto teroptimasi WebP, `faktur`, `detail_faktur`, `nota`, `detail_nota`, dan `pending_deletes`)
- **Cloud Realtime Database**: Firebase Cloud Firestore (`depottelur36-570a9`)
- **Sinkronisasi**: *Offline-First Auto-Sync* (Petugas tetap dapat mencatat Faktur Supplier dan Nota Penjualan secara luring, lalu data otomatis disinkronkan ke Cloud Firestore dan perangkat Owner saat internet kembali tersedia)

## Desain Basis Data & Relasi 3NF (SQLite v5)

Skema basis data DepotTelur36 dirancang mengikuti normalisasi **Third Normal Form (3NF)** berdasarkan ERD dan PDM resmi proyek:

1. **Relasi Supplier dan Barang bersifat Many-to-Many melalui Faktur Masuk**
   - Satu komoditas (misalnya *Telur Ayam Negeri*) dapat dipasok oleh banyak supplier berbeda sesuai harga dan ketersediaan harian, sementara satu supplier juga dapat memasok beragam komoditas.
   - Oleh karena itu, tabel `barang` **secara sengaja tidak memiliki kolom Foreign Key `id_supplier` tunggal** dan form Master Barang tidak memuat pilihan supplier.
   - Relasi bisnisnya dimodelkan secara dinamis melalui entitas transaksi:
     `supplier (1) -> (N) faktur (1) -> (N) detail_faktur (N) <- (1) barang`
   - Modul **Pemantauan Stok Menipis (`R-14`)** memanfaatkan riwayat `faktur` dan `detail_faktur` untuk merekomendasikan supplier terkait saat membuat faktur restok cepat.
2. **Integritas Harga Historis Transaksi**
   - Setiap baris `detail_nota` menyimpan `jumlah` (subtotal transaksi pada saat nota dicatat) dan `banyaknya`, sedangkan `detail_faktur` menyimpan `jumlah` dan `quantity`.
   - Perubahan `harga_satuan` pada Master Barang atau layar Atur Harga hanya berlaku untuk transaksi baru atau item baru yang ditambahkan saat edit transaksi. Harga historis pada Nota dan Faktur lama tetap terkunci (`jumlah / banyaknya` atau `jumlah / quantity`) agar arsip transaksi dan rekap omzet tetap akurat.
3. **Sinkronisasi & Penghapusan Aman**
   - Tabel `pending_deletes` mencatat *tombstone* penghapusan lokal agar data yang dihapus saat offline ikut terhapus di Cloud Firestore tanpa tertimpa ulang oleh *snapshot* lama.

## Daftar Kebutuhan Fungsional (`R-01` s.d. `R-16`)

| Req ID | Modul / Fitur | Deskripsi Singkat | Hak Akses |
| :--- | :--- | :--- | :--- |
| **R-01** | Login ID Akun / Email | Autentikasi menggunakan ID Akun atau Email dan kata sandi dengan validasi lokal sebelum akses jaringan. | Owner & Petugas |
| **R-02** | Registrasi Akun | Pendaftaran akun baru beserta validasi format nama, email, kata sandi, dan pemetaan profil petugas. | Pengguna Baru |
| **R-03** | Login Google | Autentikasi satu ketukan melalui Google Sign-In yang terhubung ke Firebase Authentication. | Owner & Petugas |
| **R-04** | Reset Password | Pengiriman tautan atur ulang kata sandi berdasarkan email atau ID akun yang terdaftar. | Owner & Petugas |
| **R-05** | Login Offline & Pemulihan Sesi | Pemulihan sesi terakhir dan login luring menggunakan hash kredensial lokal saat perangkat tanpa internet. | Owner & Petugas |
| **R-06** | Hak Akses Berbasis Peran (RBAC) | Pemisahan menu dan layar khusus Owner (Omzet, Atur Harga, Akun Petugas) dan operasional Petugas/Kasir. | Owner & Petugas |
| **R-07** | Master Barang | Pengelolaan CRUD katalog barang, satuan, stok, harga jual, serta unggah foto galeri terkompresi WebP ringan. | Owner & Petugas |
| **R-08** | Master Supplier | Pengelolaan CRUD daftar pemasok (nama, alamat, nomor telepon tervalidasi). | Owner & Petugas |
| **R-09** | Master Pelanggan | Pengelolaan CRUD data pelanggan eceran maupun grosir untuk transaksi kasir. | Owner & Petugas |
| **R-10** | Akun Petugas | Pengelolaan akun kasir/owner, pengaturan peran, email, dan PIN 4 digit. | Khusus Owner |
| **R-11** | Atur Harga Jual (Batch) | Pembaruan harga satuan banyak barang sekaligus dengan pencarian dan filter kategori. | Khusus Owner |
| **R-12** | Faktur Barang Masuk | Pencatatan pasokan barang dari Supplier yang otomatis menambah stok dan membentuk relasi Supplier dengan Barang. | Owner & Petugas |
| **R-13** | Nota Kasir (Penjualan) | Pencatatan transaksi penjualan ke Pelanggan yang memotong stok secara atomik dan mengunci harga saat transaksi. | Owner & Petugas |
| **R-14** | Pemantauan Stok Menipis & Restok | Deteksi otomatis barang berstatus kritis dan pantauan dengan aksi cepat pembuatan Faktur Masuk. | Owner & Petugas |
| **R-15** | Rekap Omzet & Ekspor | Ringkasan pemasukan harian/mingguan/bulanan, tren 7 hari, rincian produk terlaris, serta ekspor laporan. | Khusus Owner |
| **R-16** | Sinkronisasi Offline-First | Antrean `PENDING`/`SYNCED` otomatis antara SQLite lokal dan Cloud Firestore beserta pemicu sinkronisasi manual. | Owner & Petugas |

## Batasan Validasi Input Utama

| Bidang Input | Batasan Validasi Sistem | Pesan Penolakan Utama |
| :--- | :--- | :--- |
| **Harga Satuan Barang** | `Rp 1` s.d. `Rp 1.000.000.000` (harus angka finite `> 0`) | `Harga satuan harus lebih dari Rp 0.` / `Harga satuan maksimal Rp 1.000.000.000.` |
| **Stok Barang** | `0` s.d. `9.999.999` (bilangan bulat non-negatif) | `Stok harus berupa angka >= 0.` / `Stok barang maksimal 9.999.999.` |
| **Nama Barang / Supplier / Pelanggan / Petugas** | `2` s.d. `80` karakter, unik (case-insensitive setelah normalisasi spasi), bebas karakter kontrol | Pesan validasi panjang karakter atau duplikasi nama |
| **Satuan Barang** | `1` s.d. `24` karakter, wajib diisi | `Satuan wajib diisi.` |
| **Nomor Telepon Supplier** | Format telepon Indonesia/internasional valid (`8` s.d. `15` digit numerik) | Pesan validasi format nomor telepon |
| **PIN Petugas** | Tepat `4` digit angka (`0000` s.d. `9999`) | Pesan validasi PIN 4 digit |
| **Kuantitas Transaksi (Faktur/Nota)** | Minimal `1` unit; khusus Nota tidak boleh melebihi stok tersedia | Pesan stok tidak mencukupi / kuantitas minimal 1 |

## Menjalankan Aplikasi (Android & iOS)

Repositori ini difokuskan pada berkas operasional yang dibutuhkan untuk menjalankan aplikasi pada perangkat **Android** dan **iOS** (`lib/`, `assets/`, `android/`, `ios/`, `pubspec.yaml`, dan `pubspec.lock`). Berkas non-runtime seperti pengujian otomatis (`test/`), konfigurasi linter (`analysis_options.yaml`), metadata CLI (`.metadata`), dan dokumen laporan lokal (`*.pdf`, `*.docx`) dikecualikan melalui `.gitignore`.

```bash
flutter pub get
flutter run
```
