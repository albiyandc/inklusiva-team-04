# pijat_netra

## Menjalankan aplikasi lokal

Aplikasi lokal memakai Flutter Web dan Express di http://localhost:8083. Flutter mengirim permintaan ke backend lokal melalui `/local/api/v1`. Jika backend mati, aplikasi tidak beralih ke server Inklusiva.

Gunakan Flutter dan Node.js 24. Buka PowerShell di direktori utama proyek.

### Pertama kali

```powershell
flutter pub get
flutter build web --no-web-resources-cdn --no-wasm-dry-run
npm --prefix backend ci
npm --prefix backend run setup
npm --prefix backend start
```

`npm --prefix backend run setup` membuat klien Prisma dan menerapkan migrasi, termasuk kolom nama bank dan nomor rekening Mitra. Jalankan lagi setelah skema database berubah, bukan setiap kali membuka aplikasi. Perintah terakhir menjalankan server. Biarkan terminal itu tetap terbuka, lalu buka http://localhost:8083 di browser. Di T3 Code, gunakan **Open on this device** untuk membuka alamat tersebut.

### Menjalankan lagi

Setelah persiapan pertama, jalankan dari direktori utama proyek:

```powershell
npm --prefix backend start
```

Jika mengubah kode Flutter, buat ulang aplikasi web sebelum menjalankan server:

```powershell
flutter build web --no-web-resources-cdn --no-wasm-dry-run
```

Pastikan port 8083 tidak sedang dipakai. Express hanya menerima koneksi dari perangkat yang sama. `flutter run` tanpa Express tidak menyediakan backend lokal.

1. Daftar sebagai Mitra dan lengkapi profil agar muncul di daftar. Gunakan data uji.
2. Di perangkat atau tab lain, daftar sebagai Pelanggan, lengkapi profil, pilih Mitra, lalu kirim pesanan. Gunakan email berbeda untuk tiap akun.
3. Buka pesanan masuk di akun Mitra dan pilih tindakan. Di Pelanggan, gunakan **Perbarui status** atau **Muat ulang pesanan**. Tombol data contoh tetap memakai penyimpanan demo terpisah.
4. Buka http://localhost:8083/admin dengan email `admin@inklusiva.test`. Kata sandi acak dibuat sekali saat server pertama kali berjalan. Baca secara lokal dengan `Get-Content -LiteralPath backend/.admin-password`. Jangan bagikan berkas ini atau database `backend/prisma/local.db`.

Admin bisa mencari akun, melihat peran, kelengkapan profil serta jumlah pesanan, mengganti kata sandi dan menonaktifkan atau mengaktifkan akun. Reset menampilkan kata sandi pengganti sekali dan mencabut sesi pengguna. Kata sandi pengganti berlaku sampai reset berikutnya. Login memakai email pendaftaran, terpisah dari email kontak di profil. Sesi tersimpan di memori halaman dan perlu login lagi setelah refresh. Token pengguna berlaku maksimal 12 jam, admin 1 jam.

Jalankan `flutter test`, `npm --prefix backend run check`, dan `npm --prefix backend test`. Tes backend menggunakan basis data sementara. ID lokal Admin, Pelanggan, dan Mitra masing-masing 1, 20, dan 30.

## Server eksternal opsional

Untuk memakai alamat server lain, isi `API_BASE_URL` saat menjalankan Flutter. Atur nilainya menjadi kosong untuk mode draf lokal.

```powershell
flutter run -d chrome '--dart-define=API_BASE_URL=https://<host-inklusiva>'
```

Ganti `<host-inklusiva>` sebelum menjalankan. Gunakan HTTPS untuk server yang diakses melalui jaringan. Jika halaman web dan API berbeda origin, server harus mengizinkan origin aplikasi dan request JSON lewat CORS.

### Mitra dan pesanan demo

Untuk server eksternal, gunakan ID role Mitra resmi yang diberikan pengelola API. Angka `20` tercatat sebagai role Pelanggan di PRD. Endpoint pesanan dan edit profil lokal belum dipetakan ke API eksternal.

```powershell
flutter run '--dart-define=API_BASE_URL=https://<host-inklusiva>' '--dart-define=MITRA_ROLE_ID=<ID_MITRA_RESMI>'
```

Untuk simulasi tanpa akun API, pilih **Masuk sebagai Pelanggan**. Pilih **Pesan ke Mitra contoh** dan kirim pesanan dengan jadwal serta alamat contoh. Keluar, lalu pilih **Masuk sebagai Mitra** pada perangkat yang sama. Pilih **Buka pesanan masuk** untuk menerima, menolak, atau menyelesaikan pesanan. Setelah kembali ke akun Pelanggan, buka **Pesanan** untuk melihat hasilnya. **Pengaturan → Reset pesanan demo** menghapus pesanan contoh yang ditujukan ke akun Mitra aktif.

Antarmuka Mitra mengikuti tema teal dan permukaan mint pada mockup. Plus Jakarta Sans menandai judul, label, serta aksi, sedangkan Roboto dipakai untuk isi dan input. Fade 150 ms membantu menandai perubahan status. Gerakan kustom ini berada di `lib/features/mitra/motion/` dan mengikuti preferensi sistem untuk mengurangi animasi.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
