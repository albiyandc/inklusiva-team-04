# Alur Pengujian Manual Inklusiva

Gunakan checklist ini untuk mencatat hasil pemeriksaan langsung di aplikasi. Tandai setiap langkah **Lulus**, **Gagal**, atau **Terhalang**. Ambil tangkapan layar bila ada hasil yang tidak sesuai.

## Batas pengujian

- **Tanpa API:** uji alur pesanan demo Pelanggan dan Mitra pada satu perangkat/browser. Pendaftaran akun server, login akun asli, profil yang disimpan ke server, dan sinkronisasi antarperangkat tidak bisa dinyatakan lulus tanpa API.
- **Backend lokal:** gunakan bagian opsional di bawah untuk menguji daftar akun, login, profil, lokasi, daftar Mitra, pesanan API, dan admin lokal.
- Data pesanan demo disimpan lokal. Gunakan browser, host, port, dan perangkat yang sama saat berganti role. Ganti browser/port/perangkat dapat membuat data tampak kosong.
- Gunakan nama, alamat, jadwal, email, dan nomor telepon fiktif. Jangan gunakan data pribadi.
- Pembayaran nyata, ulasan, chat, pendapatan, dan pelacakan bukan bagian dari cakupan fitur pesanan demo saat ini.

### Arti hasil

- **Lulus:** hasil aktual sesuai hasil yang diharapkan.
- **Gagal:** fitur tersedia tetapi tidak bekerja atau hasilnya berbeda.
- **Terhalang:** perlu API, izin/perangkat, atau akun uji yang belum tersedia. Catat alasannya, jangan dianggap lulus.

## A. Persiapan mode demo tanpa API

1. Jalankan aplikasi dengan `API_BASE_URL` kosong, misalnya:

   ```sh
   flutter run -d chrome --web-port=7358 --dart-define=API_BASE_URL=
   ```

2. Pastikan aplikasi terbuka tanpa layar error atau permintaan ke server.
3. Di layar awal, pastikan tersedia pilihan masuk sebagai Pelanggan dan Mitra.
4. Jika sebelumnya ada data demo, masuk ke Pengaturan Mitra dan gunakan **Reset pesanan demo**. Konfirmasi reset agar alur dimulai dari keadaan bersih.
5. Catat perangkat/browser dan ukuran layar yang dipakai.

**Hasil persiapan:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## B. Alur inti pesanan demo lintas role

### 1. Buat pesanan sebagai Pelanggan

1. Pilih **Masuk sebagai Pelanggan**.
2. Di Beranda, pastikan Mitra contoh tampil dan tombol **Pilih & pesan** bisa digunakan.
3. Buka form pesanan. Tekan **Tinjau pesanan** saat jadwal dan alamat kosong.
   - Harapan: validasi meminta jadwal dan alamat, form tidak berpindah ke tinjauan.
4. Isi jadwal dengan spasi saja dan alamat dengan spasi saja, lalu tekan **Tinjau pesanan**.
   - Harapan: spasi tidak dianggap isian yang valid.
5. Isi jadwal `Sabtu, pukul 10.00` dan alamat `Jalan Contoh No. 10`, lalu tekan **Tinjau pesanan**.
   - Harapan: tinjauan menampilkan Mitra, jadwal, alamat, layanan, dan jumlah yang sesuai.
6. Tekan **Kembali** untuk mengubah pesanan.
   - Harapan: jadwal dan alamat yang sudah diisi tetap ada.
7. Pastikan hanya **Tunai di tempat** dan **Transfer bank** yang tersedia; QRIS tidak ditampilkan. Pilih **Transfer bank**.
   - Harapan: rekening hanya dimuat setelah opsi dipilih. Pada Mitra demo yang belum memiliki detail rekening, muncul keterangan rekening belum tersedia dan pesanan tidak bisa dilanjutkan dengan transfer. Pilih **Tunai di tempat**, tinjau pesanan, lalu tekan **Kirim pesanan** satu kali.
   - Harapan: muncul konfirmasi pesanan terkirim dengan status **Menunggu** dan ID pesanan.
8. Catat ID pesanan A: ____________________
9. Buka **Riwayat** Pelanggan.
   - Harapan: pesanan A terlihat dengan ID yang sama dan status **Menunggu**.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

### 2. Terima dan selesaikan pesanan A sebagai Mitra

1. Buka **Pengaturan** Pelanggan, lalu tekan **Keluar**.
2. Pilih **Masuk sebagai Mitra** pada perangkat/browser yang sama.
3. Buka **Buka pesanan masuk**.
   - Harapan: pesanan A muncul hanya pada daftar Mitra tujuan.
4. Buka pesanan A.
   - Harapan: ID, jadwal, alamat, layanan, dan informasi pesanan cocok dengan data yang dikirim Pelanggan.
5. Tekan **Terima pesanan**.
   - Harapan: status berubah menjadi **Diterima** dan tidak ada error.
6. Tekan **Tandai selesai**.
   - Harapan: status berubah menjadi **Selesai**; pesanan tidak lagi ada di daftar pesanan masuk.
7. Buka **Riwayat** Mitra.
   - Harapan: pesanan A tampil dengan status **Selesai**.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

### 3. Tolak pesanan B dan pastikan riwayat terpisah

1. Keluar sebagai Mitra, lalu masuk kembali sebagai Pelanggan.
2. Buat pesanan B dengan jadwal `Minggu, pukul 14.00` dan alamat `Jalan Contoh No. 11`.
3. Kirim pesanan dan catat ID B: ____________________
4. Keluar sebagai Pelanggan, lalu masuk sebagai Mitra.
5. Dari pesanan masuk, buka pesanan B dan tekan **Tolak pesanan**.
   - Harapan: status berubah menjadi **Ditolak** dan pesanan hilang dari daftar masuk.
6. Buka **Riwayat** Mitra.
   - Harapan: A tetap **Selesai** dan B berstatus **Ditolak**.
7. Keluar sebagai Mitra, lalu masuk sebagai Pelanggan dan buka **Riwayat**.
   - Harapan: Pelanggan melihat A **Selesai** dan B **Ditolak**, masing-masing dengan ID yang sama seperti sebelumnya.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

### 4. Reset dan keluar

1. Masuk sebagai Mitra dan buka **Pengaturan → Reset pesanan demo**.
2. Pilih **Batal**.
   - Harapan: A dan B tetap ada.
3. Buka reset lagi dan konfirmasi **Reset pesanan**.
   - Harapan: daftar demo dikosongkan.
4. Keluar.
   - Harapan: aplikasi kembali ke layar awal, bukan tetap menampilkan halaman role sebelumnya.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## C. Beranda, navigasi, dan keadaan kosong

Lakukan sebagai Pelanggan dan Mitra bila kontrolnya tersedia:

- [ ] Beranda, Riwayat, dan Pengaturan bisa dibuka melalui navigasi bawah.
- [ ] Penanda tab aktif berpindah sesuai tab yang dipilih.
- [ ] Tombol kembali tidak menutup aplikasi secara tak terduga dan kembali ke layar sebelumnya.
- [ ] Riwayat kosong memberi pesan yang jelas dan tidak menampilkan kartu pesanan palsu.
- [ ] Daftar pesanan masuk kosong memberi pesan yang jelas setelah semua pesanan diproses.
- [ ] Tombol tindakan yang tampak aktif benar-benar melakukan tindakan; tidak ada tombol yang diam tanpa umpan balik.
- [ ] Data pesanan tetap ada setelah keluar dan masuk lagi pada browser/perangkat yang sama.

Catatan: __________________________________________________________________

## D. Profil dan lokasi

### Tanpa API

- [ ] Buka **Pengaturan → Edit profil** jika tersedia. Periksa apakah tombol kembali dan simpan bekerja serta perubahan tampil kembali pada profil.
- [ ] Buka **Pengaturan → Perbarui lokasi** jika tersedia. Periksa input alamat, izin GPS, tombol simpan, dan pesan sukses/gagal.
- [ ] Tolak izin lokasi. Harapan: aplikasi menampilkan petunjuk yang jelas dan tetap bisa kembali tanpa macet.
- [ ] Jika halaman memberi pesan bahwa fitur memerlukan API, tandai **Terhalang: API tidak tersedia**. Jangan menganggap pesan itu sebagai kegagalan alur demo pesanan.

### Backend lokal (opsional)

Untuk menguji pendaftaran, profil, lokasi, dan daftar Mitra yang disimpan ke server, siapkan backend sesuai bagian **Pengujian lokal** di `README.md`. Backend lokal menggunakan role Mitra `30`; saat build Flutter, teruskan `--dart-define=MITRA_ROLE_ID=30`. Setelah backend berjalan, buka aplikasi dari `http://localhost:8083`.

**Pelanggan**

1. Daftarkan email uji baru sebagai Pelanggan.
2. Coba validasi: nama kosong, email tidak valid, kata sandi kurang dari 8 karakter, konfirmasi tidak cocok, lalu seluruh isian valid.
   - Harapan: pesan validasi muncul di langkah yang tepat; tombol kembali mempertahankan isian; akun valid bisa dibuat.
3. Coba daftar lagi dengan email yang sama.
   - Harapan: aplikasi menjelaskan email sudah terdaftar dan tidak membuat akun kedua.
4. Login dengan kata sandi salah, lalu yang benar.
   - Harapan: login salah menampilkan pesan; login benar masuk ke role Pelanggan.
5. Untuk akun yang belum punya profil, isi nomor HP dan jenis kelamin. Coba simpan dengan isian wajib kosong dan nomor HP berhuruf.
   - Harapan: profil tidak terkirim sampai valid; setelah valid, profil tersimpan dan Beranda terbuka.
6. Dari Pengaturan, edit profil dan perbarui lokasi. Coba GPS ditolak, coba lagi setelah izin diberikan, lalu simpan.
   - Harapan: alamat/koordinat tampil sebagai lokasi terbaru; kegagalan server tidak menghapus isian.
7. Buka Beranda dan Muat ulang daftar Mitra.
   - Harapan: informasi Mitra sesuai data server. Bila daftar kosong, tampilkan keadaan kosong dan tombol muat ulang.

**Mitra**

1. Daftarkan email uji baru sebagai Mitra.
2. Lengkapi profil. Coba simpan dengan nomor HP, jenis kelamin, nama bank, atau nomor rekening kosong. Isi contoh `BCA` dan nomor rekening 13 digit, lalu simpan.
   - Harapan: semua field wajib tervalidasi, nomor rekening hanya menerima digit, dan profil valid tersimpan.
3. Buka lagi Edit profil dan pastikan nama bank serta nomor rekening tetap terisi. Buka daftar Mitra dari akun Pelanggan.
   - Harapan: data rekening ada di profil Mitra sendiri, tetapi tidak ditampilkan pada daftar publik Mitra.
4. Uji izin GPS ditolak, lalu coba lagi setelah izin diaktifkan. Simpan alamat/koordinat.
   - Harapan: pengambilan GPS dan penyimpanan lokasi merupakan langkah terpisah; aplikasi memberi umpan balik yang jelas.
5. Edit profil dan simpan perubahan.
   - Harapan: perubahan tersimpan setelah halaman dibuka ulang.
6. Periksa status verifikasi yang dikembalikan server.
   - Harapan: status ditampilkan sebagai teks, tidak berubah sendiri akibat membuka halaman.

**Pesanan backend lokal**

1. Login sebagai Pelanggan dan buat pesanan ke Mitra yang profilnya lengkap. Sebelum memilih **Transfer bank**, pastikan nomor rekening belum tampil. Setelah dipilih, pastikan rekening Mitra tampil tepat di bawah pilihan pembayaran dengan format seperti `BCA - 29183901348`. Ubah ke **Tunai di tempat** dan pastikan detail rekening tidak lagi tampil.
2. Kirim pesanan, lalu login sebagai Mitra tujuan, buka pesanan masuk, dan terima lalu selesaikan. Ulangi pesanan lain dan tolak.
3. Muat ulang daftar/status di sisi Pelanggan.
   - Harapan: ID dan status sama pada kedua role; pesanan milik akun lain tidak terlihat; status yang tidak sah ditolak.

**Hasil backend lokal:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## E. Admin lokal (opsional)

Bagian ini hanya untuk backend lokal, bukan halaman admin di API eksternal.

1. Buka `http://localhost:8083/admin`.
2. Login menggunakan `admin@inklusiva.test` dan kata sandi lokal yang dibuat backend. Baca kata sandi hanya di mesin sendiri dari `backend/.admin-password`; jangan kirim atau unggah berkas itu.
3. Cari akun uji Pelanggan/Mitra.
4. Uji **nonaktifkan**, lalu coba login dengan akun tersebut.
   - Harapan: akun nonaktif tidak bisa login.
5. Aktifkan lagi akun dan pastikan login kembali bisa dilakukan.
6. Uji reset kata sandi hanya pada akun uji. Gunakan kata sandi pengganti yang ditampilkan sekali dan pastikan sesi lama dicabut.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## F. Tampilan, aksesibilitas, dan ketahanan input

Ulangi pada layar ponsel kecil, sekitar 320–390 px, dan satu layar lebih lebar bila tersedia:

- [ ] Tidak ada teks, kartu, tombol, atau navigasi yang terpotong atau memaksa scroll horizontal.
- [ ] Buka keyboard saat mengisi form; tombol aksi tetap bisa dijangkau dengan scroll.
- [ ] Coba alamat panjang dan jadwal panjang; tinjauan dan kartu tidak overflow.
- [ ] Perbesar ukuran teks perangkat sampai sekitar 200%; label dan tombol tetap terbaca dan tidak bertumpuk.
- [ ] Coba scroll naik/turun dan kembali dari halaman detail; posisi dan tombol tetap berfungsi.
- [ ] Dengan TalkBack, periksa judul halaman, label tombol, urutan fokus, pesan validasi, dan status pesanan.
- [ ] Jika menggunakan web, navigasikan dengan Tab/Shift+Tab dan aktifkan tombol dengan Enter/Space.
- [ ] Aktifkan pengurangan animasi di perangkat. Status tetap terbaca dan transisi tidak menghalangi tindakan.
- [ ] Perhatikan log aplikasi/browser untuk exception saat berpindah tab, mengirim pesanan, atau berganti role.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## G. Prototipe Pengelola (opsional)

Jika akun role Pengelola tersedia dari server eksternal, buka tab **Pesanan**, **Penugasan**, **Verifikasi**, dan **Keuangan**. Periksa perpindahan tab, scroll, tombol kembali, dan keluar. Beberapa konten pada layar ini adalah data contoh/prototipe; jangan anggap angka atau status contoh sebagai data server nyata.

**Hasil:** ☐ Lulus ☐ Gagal ☐ Terhalang  Catatan: ____________________

## Catatan bug

Salin bagian ini setiap kali menemukan masalah:

```text
ID laporan:
Tanggal/perangkat/browser:
Mode (demo tanpa API / backend lokal / API eksternal):
Role dan akun uji:
Langkah untuk mengulang:
Hasil yang diharapkan:
Hasil aktual:
Frekuensi (selalu / kadang-kadang):
Tangkapan layar atau pesan error:
Severity (menghalangi demo / mayor / minor):
```
