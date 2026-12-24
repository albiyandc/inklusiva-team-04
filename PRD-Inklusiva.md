# PRD Inklusiva | Tugas Besar Flutter

**Status:** cakupan kerja tim sementara. Rubrik tugas besar dan kontrak API pesanan masih menunggu konfirmasi dosen.

## Tujuan dan batas rilis

Pelanggan dapat memilih mitra pijat, membuat pesanan, dan melihat hasilnya. Mitra dapat menanggapi serta menyelesaikan pesanan dengan alur yang terbaca oleh TalkBack. Target demo adalah satu pesanan yang utuh dari kedua akun, termasuk skenario pesanan ditolak.

Gunakan API Inklusiva untuk akun, sesi, profil, lokasi, dan daftar mitra. Untuk iterasi sekarang, gunakan **Mode demo** untuk pesanan. Kedua role memakai satu penyimpanan pesanan lokal ketika berganti akun pada perangkat demo yang sama. Gunakan jadwal dan alamat contoh, simpan status saat pengguna keluar atau berganti role, dan sediakan cara menyiapkan ulang data saat menyiapkan demo berikutnya.

Pembayaran, ulasan, pendapatan, pelacakan penjemputan, chat, dan aplikasi admin ditunda. Mitra tetap dapat melihat status verifikasi yang dikembalikan API.

## Fitur dan penanggung jawab

| Bagian | Pemilik | Selesai ketika |
|---|---|---|
| Masuk, daftar, dan sesi | Bersama | Pengguna terdaftar masuk ke role yang sesuai. Aplikasi memeriksa sesi saat dibuka, memperbaruinya jika perlu, dan menghapusnya saat keluar. |
| Profil dan lokasi Mitra | Pemilik role Mitra | Mitra dapat melengkapi profil yang belum ada, melihat status verifikasi, dan menyimpan lokasi. Pengaturan menyediakan Edit profil, Perbarui lokasi, dan Keluar. |
| Profil, lokasi, dan daftar mitra | Pemilik role Pelanggan | Pelanggan dapat melengkapi profil, menyimpan lokasi, serta melihat nama, rating, dan tarif mitra dari respons API. Pengaturan menyediakan tindakan akun yang sama dengan Mitra. |
| Buat dan lihat pesanan | Pemilik role Pelanggan | Pelanggan memilih mitra, mengisi jadwal dan alamat, meninjau data, mengirim pesanan, lalu melihat status dan riwayatnya. |
| Tanggapi dan selesaikan pesanan | Pemilik role Mitra | Mitra melihat detail pesanan yang ditujukan kepadanya, dapat menerima atau menolak, lalu dapat menandai pesanan yang diterima sebagai selesai. Riwayat menampilkan hasil akhirnya. |
| Penyimpanan pesanan demo | Bersama | Kedua layar membaca ID dan status pesanan yang sama. Aplikasi menampilkan label Mode demo pada layar pesanan. |

## Pertama kali membuka aplikasi

Layar Selamat datang menyediakan **Buat akun** dan **Masuk**. Pengguna yang sudah terdaftar bisa langsung masuk dari sini.

| Langkah daftar | Isian atau keputusan |
|---|---|
| Pilih jenis akun | Pilih Pelanggan untuk memesan pijat atau Mitra untuk menerima pesanan. |
| Nama lengkap | Isi nama lengkap. |
| Alamat email | Isi email yang dipakai untuk masuk. |
| Kata sandi | Buat kata sandi dan konfirmasi dalam satu layar, lalu kirim permintaan Buat akun. |

Tampilkan posisi langkah dan pertahankan isian saat pengguna memilih Kembali. Jika email sudah terdaftar, jelaskan masalahnya di langkah email. Setelah akun dibuat, arahkan ke Masuk dengan email terisi. Gunakan role yang dikembalikan server untuk menentukan tujuan setelah login.

Jika profil belum ada, gunakan nama dan email dari akun. Minta nomor HP dan jenis kelamin, lalu tawarkan **Atur lokasi**. Alamat bisa diisi di sana dan bio bisa ditambahkan dari Pengaturan. Pengguna dengan profil lengkap langsung masuk ke beranda sesuai role. TalkBack membaca judul, posisi langkah, pesan validasi, dan tombol yang tersedia.

## Kontrak pesanan

- Satu pesanan berisi ID, ID pelanggan, ID mitra, jadwal, alamat layanan, dan status. Saat mode demo, data transaksi menggunakan contoh yang diberi label.
- Status awal **Menunggu**. Mitra tujuan dapat mengubahnya ke **Diterima** atau **Ditolak**. Hanya pesanan **Diterima** yang bisa ditandai **Selesai**. Dua status akhir muncul di riwayat.
- Pelanggan hanya melihat pesanan miliknya. Mitra hanya melihat pesanan yang ditujukan kepadanya. Tombol kirim dan perubahan status mencegah pengiriman ganda ketika proses berlangsung.
- Layar kedua role mengakses pesanan melalui satu antarmuka penyimpanan. Saat kontrak API tersedia, ganti implementasi penyimpanannya dan uji kembali status dari kedua sisi. Demo lokal memakai satu perangkat. Sinkronisasi lintas perangkat membutuhkan penyimpanan bersama dan persetujuan dosen jika tim perlu membangunnya.

## Kriteria demo

1. Pelanggan masuk dan menyelesaikan profil serta lokasi bila diperlukan. Pelanggan memilih mitra, meninjau pesanan, lalu mengirim. Layar status menampilkan **Menunggu**.
2. Pada perangkat yang sama, masuk sebagai mitra tujuan. Pesanan yang sama muncul di kotak masuk. Setelah Mitra memilih **Terima pesanan** dan **Tandai selesai**, riwayat Mitra menampilkan **Selesai**.
3. Masuk lagi sebagai Pelanggan. ID pesanan tetap sama dan riwayat menampilkan **Selesai**.
4. Ulangi dengan pesanan lain dan pilih **Tolak pesanan**. Akun pelanggan melihat **Ditolak** pada riwayatnya.
5. Daftar sebagai salah satu role. Gunakan Kembali untuk memastikan isian masih ada, lalu selesaikan pendaftaran. Email terisi di layar Masuk dan profil yang belum ada diminta saat login pertama.
6. Periksa keadaan kosong, input wajib, kegagalan simpan, dan izin lokasi ditolak. Di Android, uji pembacaan judul, posisi langkah, label, urutan fokus, perubahan status, serta tombol menerima, menolak, dan menyelesaikan dengan TalkBack.

## Acuan desain

Gunakan [Inklusiva Design System](DESIGN.md) dari Stitch sebagai acuan visual Android. Prototipe menargetkan lebar 390 px dengan margin 20 px. Pakai Plus Jakarta Sans untuk judul dan label, Roboto untuk teks isi, serta palet teal dan mint untuk tindakan dan status. Nyatakan status dengan kata. Pakai satu tindakan utama per langkah dan tampilkan navigasi yang tersedia pada prototipe. Perpindahan langsung antar layar pada prototipe memudahkan pemeriksaan perubahan status.

## Konfirmasi dosen

- Apakah penilaian menerima simulasi pesanan pada satu perangkat atau mewajibkan sinkronisasi antarperangkat?
- Apakah ada API pesanan lanjutan dan berapa ID role Mitra yang resmi? Modul registrasi menetapkan ID `20` untuk Pelanggan, sedangkan kode registrasi Mitra saat ini mengirim nilai yang sama.

Acuan teknis: [Swagger Inklusiva](https://inklusiva.id/api/go/swagger/doc.json). Swagger yang diperiksa menyediakan akun, profil, dan lokasi, tanpa mencantumkan endpoint pesanan.
