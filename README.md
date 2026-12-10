# pijat_netra

Layar registrasi menggunakan `inklusiva2611_Soal1.json` sebagai acuan kontrak API. Secara default, aplikasi menggunakan `https://inklusiva.id/api/go` sebagai base URL.

Untuk memakai alamat server lain, isi `API_BASE_URL` saat menjalankan Flutter. Atur nilainya menjadi kosong untuk mode draf lokal.

```powershell
flutter run -d chrome '--dart-define=API_BASE_URL=https://<host-inklusiva>'
```

Ganti `<host-inklusiva>` sebelum menjalankan. Gunakan HTTPS untuk server yang diakses melalui jaringan. Jika halaman web dan API berbeda origin, server harus mengizinkan origin aplikasi dan request JSON lewat CORS.

Tombol **Buat akun mitra** mengirim `full_name`, `email`, `master_password`, dan `id_user_role` bernilai `20` ke `POST https://inklusiva.id/api/go/api/v1/auth/signup`. Aplikasi menunggu HTTP `201` sebelum menyatakan akun berhasil dibuat. Profil masih berupa draf karena spesifikasi belum memuat endpoint pembuatan profil atau cara memperoleh `id_user` untuk request tersebut.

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
