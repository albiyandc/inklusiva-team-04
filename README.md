# pijat_netra

Layar registrasi menggunakan `inklusiva2611_Soal1.json` sebagai acuan kontrak API. Secara default, aplikasi menggunakan `https://inklusiva.id/api/go` sebagai base URL.

Untuk memakai alamat server lain, isi `API_BASE_URL` saat menjalankan Flutter. Atur nilainya menjadi kosong untuk mode draf lokal.

```powershell
flutter run -d chrome '--dart-define=API_BASE_URL=https://<host-inklusiva>'
```

Ganti `<host-inklusiva>` sebelum menjalankan. Gunakan HTTPS untuk server yang diakses melalui jaringan. Jika halaman web dan API berbeda origin, server harus mengizinkan origin aplikasi dan request JSON lewat CORS.

### Mitra dan pesanan demo

Gunakan ID role Mitra resmi yang diberikan pengelola API. Angka `20` tercatat sebagai role Pelanggan di PRD. Pendaftaran Mitra menunggu konfigurasi tersebut.

```powershell
flutter run --dart-define=MITRA_ROLE_ID=<ID_MITRA_RESMI>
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
