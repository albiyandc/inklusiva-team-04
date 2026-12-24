# Implementasi Pelanggan Inklusiva

**Target demo** — Pelanggan membuat pesanan, Mitra menanggapinya, lalu Pelanggan melihat hasil pada ID pesanan yang sama. Jalankan kedua peran bergantian di satu perangkat.

## Mulai di sini

Gunakan salinan proyek Flutter dari repo ini yang sudah memuat [PRD](PRD-Inklusiva.md), [sistem desain](DESIGN.md), [modul pesanan bersama](lib/features/demo_orders/), [modul Mitra](lib/features/mitra/) dan [tes lintas peran](test/mitra_demo_flow_test.dart). **FigCraft tidak diperlukan** — ikuti gaya visual dari modul Mitra yang sudah jadi dan rincian layar di bawah.

Sebelum mulai mengedit, buat branch baru dari `main` (misalnya `git checkout -b feat/pelanggan`) dan periksa perubahan lokal dengan `git status --short`. Setelah selesai dan semua tes lulus, kirim perubahan lewat Pull Request ke `main`.

Untuk menggunakan agen coding, buka folder proyek dan kirim instruksi berikut.

> Baca PANDUAN-PELANGGAN.md sampai selesai, lalu implementasikan bagian Pelanggan di proyek Flutter ini. Ikuti gaya visual dari modul Mitra (`lib/features/mitra/`) dan DESIGN.md. Pertahankan perubahan rekan, gunakan penyimpanan pesanan yang sudah ada, dan kerjakan sampai pengujian selesai. Laporkan file yang berubah, hasil tes, dan bagian yang belum bisa diverifikasi. Jangan commit atau push.

Jalankan dari folder yang berisi `pubspec.yaml`. Gunakan terminal kedua untuk tes saat aplikasi berjalan.

```sh
flutter pub get
flutter test test/mitra_demo_flow_test.dart
flutter run -d chrome --web-port=7358 --dart-define=API_BASE_URL=
```

Gunakan tab yang sama selama demo. Data tersimpan lokal di browser. Mengganti port, host, profil browser, atau perangkat dapat membuat daftar terlihat kosong. Gunakan alamat dan jadwal fiktif.

## Urutan pengerjaan

1. **Cek alur yang sudah ada.** Masuk sebagai Pelanggan, tekan **Pesan ke Mitra contoh**, lalu coba kirim pesanan. Baca [home shell](lib/features/home/home_shell_page.dart) dan [halaman demo](lib/features/demo_orders/demo_order_pages.dart). Gunakan kembali logika yang bekerja. Pertahankan akses ke demo saat mengganti tampilan sederhana dengan desain FigCraft.
2. **Profil, lokasi, dan pengaturan.** Periksa [modul Pelanggan](lib/features/customer/) untuk registrasi, profil pertama, lokasi dan API. Pertahankan isian saat kembali, email setelah registrasi, dan akses langsung ke beranda untuk profil lengkap. Sediakan juga halaman Pengaturan/Akun dengan tindakan yang sama seperti Mitra (**Edit profil**, **Perbarui lokasi**, dan **Keluar**). Uji izin lokasi ditolak dan kegagalan simpan. Demo lokal harus bisa dibuka tanpa akun server.
3. **Beranda.** Tampilkan pilihan mitra. Untuk akun API, gunakan nama, rating dan tarif dari respons yang tersedia. Untuk demo, beri label data contoh dan arahkan pesanan ke satu Mitra demo yang bisa masuk. Jangan membuat ID mitra acak.
4. **Form dan konfirmasi.** Wajibkan jadwal dan alamat setelah spasi tepi dibuang. Tampilkan mitra, jadwal dan alamat pada tinjauan. Kembali untuk mengedit harus mempertahankan isian. Simpan hanya ketika **Kirim pesanan** ditekan. Cegah ketukan ganda selama proses. Jika gagal, pertahankan data dan sediakan coba lagi.
5. **Status dan riwayat.** Setelah simpan berhasil, tampilkan **Menunggu**. Baca ulang daftar milik Pelanggan saat membuka halaman dan ikuti perubahan penyimpanan selama halaman aktif. Tampilkan status dengan teks, termasuk kondisi riwayat kosong. Pastikan keluar akun mempertahankan pesanan.
6. **Integrasi dan batas file.** Tempatkan widget khusus Pelanggan di `lib/features/customer/` (pisahkan animasi kustom, jika ada, ke `lib/features/customer/motion/` mengikuti pola [mitra_motion.dart](lib/features/mitra/motion/mitra_motion.dart)). Batasi perubahan pada home shell ke cabang Pelanggan. **Jangan mengubah** [login_page.dart](lib/features/auth/login_page.dart), `lib/features/mitra/`, atau kontrak `DemoOrderStore` tanpa koordinasi dengan pemilik Mitra. Pertahankan akses **Keluar** (termasuk `ValueKey('logout_button')` atau sesuaikan pencari widget di [mitra_demo_flow_test.dart](test/mitra_demo_flow_test.dart) tanpa menghapus pemeriksaan hasil transaksi). Jangan mengubah desain sumber atau alur Mitra untuk menyimulasikan hasil.

## Acuan visual dan rincian layar

Gunakan kode Mitra yang sudah ada sebagai patokan gaya visual agar tampilan Pelanggan dan Mitra seragam:

- **Tema & tipografi:** [mitra_theme.dart](lib/features/mitra/mitra_theme.dart) (`mitraTeal #006A60`, `mitraSurface #F3F7F6`, `mitraPanel #E9F2F0`, `Plus Jakarta Sans` untuk judul/label/tombol, `Roboto` untuk isi/detail/input/validasi).
- **Struktur layar & kartu:** [mitra_surface_page.dart](lib/features/mitra/mitra_surface_page.dart), [mitra_page.dart](lib/features/mitra/mitra_page.dart), dan [mitra_profile_page.dart](lib/features/mitra/mitra_profile_page.dart) (lebar acuan 390 px, margin 20 px, gaya Pengaturan/Profil/Lokasi).
- **Aturan desain:** [DESIGN.md](DESIGN.md). *(Jangan jadikan folder ekspor HTML lama sebagai patokan.)*

Rincian isi tiap layar Pelanggan:

| Layar | Judul & ringkasan | Elemen & tindakan utama |
| --- | --- | --- |
| **Beranda** | `Pilih mitra pijat` — *Lihat informasi mitra sebelum memesan.* | Kartu mitra (mode demo: label `Mitra contoh` / `Mitra Demo`, layanan `Pijat di alamat pelanggan`, tombol `Pesan`; mode API: nama, rating, tarif), tombol `Riwayat pesanan` dan `Pengaturan`. |
| **Form pesanan** | `Isi detail pesanan` (label `Pesanan · Mode demo`) | Input `Jadwal` (wajib) dan `Alamat layanan` (wajib), tombol `Tinjau pesanan` dan `Kembali`. |
| **Tinjau pesanan** | `Tinjau pesanan` (label `Pesanan · Mode demo`) | Ringkasan `Mitra`, `Jadwal`, dan `Alamat`, tombol `Kirim pesanan` (cegah ketukan ganda) dan `Kembali` (pertahankan isian). |
| **Status Menunggu** | `Pesanan terkirim` — *Mitra belum menanggapi pesananmu.* | Label status `Menunggu`, ID pesanan, `Jadwal`, `Alamat`. |
| **Status Diterima** | `Pesanan diterima` — *Mitra sudah menerima jadwalmu.* | Label status `Diterima`, ID pesanan, `Jadwal`, `Alamat`. |
| **Riwayat selesai / ditolak** | `Riwayat pesanan` | Status `Selesai` (*Pesanan ini sudah selesai.*) atau `Ditolak` (*Mitra menolak pesanan ini. Kamu bisa memilih mitra lagi.*) beserta ID pesanan, `Jadwal`, dan `Alamat`. |
| **Riwayat kosong** | `Belum ada pesanan` — *Pesanan yang selesai atau ditolak akan muncul di sini.* | Tombol `Kembali` / arahkan untuk memilih mitra. |
| **Gagal kirim** | `Pesanan belum terkirim` — *Data pesanan masih tersimpan. Coba kirim lagi.* | Tombol coba kirim lagi tanpa menghapus isian dan `Kembali`. |
| **Akses lokasi ditolak** | `Lokasi belum tersedia` — *Aktifkan izin lokasi di Android, lalu coba lagi.* | Tombol coba lagi dan `Kembali`. |

Uji juga layar sempit, keyboard terbuka, teks besar, dan alamat panjang. Hormati pengaturan pengurangan animasi. Perubahan status pesanan harus berasal dari tindakan Mitra, bukan tombol pintas di sisi Pelanggan.

## Kontrak yang menghubungkan kedua peran

Gunakan [DemoOrderStore](lib/features/demo_orders/demo_order_store.dart) melalui `DemoOrderStore.shared`. Jika memakai `DemoOrderForm` dan `DemoOrderList`, periksa dulu operasi yang sudah dilakukan widget agar pesanan tidak dibuat dua kali.

- Tunggu `load()` sebelum membaca atau menulis. Gunakan `DemoOrderStore.demoCustomer` dan `DemoOrderStore.demoMitra` untuk dua akun demo.
- `create(customer:, mitra:, mitraName:, schedule:, address:)` membuat ID dan status awal. Metode ini mengembalikan `Future<void>`. Baca hasil dari `forCustomer(customer)`. Jangan membuat salinan status di penyimpanan lain.
- Mitra membaca `forMitra(mitra)` dan menjalankan `transition`. Pelanggan hanya membaca status. Jalur yang sah adalah **Menunggu → Diterima → Selesai** atau **Menunggu → Ditolak**.
- Jangan menambahkan pembayaran, ulasan, chat, pendapatan, pelacakan atau backend baru untuk demo ini. Sinkronisasi antarperangkat memerlukan penyimpanan bersama dan keputusan tim sesuai PRD.

## Pemeriksaan sebelum diserahkan

- [ ] Buat pesanan A dan catat ID. Keluar melalui Akun. Masuk sebagai Mitra, buka pesanan masuk, cocokkan jadwal dan alamat, lalu terima. Masuk kembali sebagai Pelanggan dan pastikan status **Diterima**.
- [ ] Kembali sebagai Mitra dan tekan **Tandai selesai**. Kedua riwayat menampilkan **Selesai** untuk ID A.
- [ ] Buat pesanan B dan tolak sebagai Mitra. Pelanggan melihat **Ditolak** untuk B dan A tetap **Selesai**.
- [ ] Uji daftar kosong, isian kosong, kembali dari tinjauan, ketuk kirim dua kali, kegagalan simpan dan pemuatan ulang. Tambahkan tes untuk perilaku baru. Gunakan penyimpanan uji untuk simulasi kegagalan.
- [ ] Periksa label, urutan fokus, validasi dan perubahan status dengan TalkBack di Android. Catat bila perangkat belum tersedia.
- [ ] Jalankan perintah berikut. Jika label UI berubah, sesuaikan pencari widget pada tes tanpa menghapus pemeriksaan hasil transaksi.

```sh
flutter analyze
flutter test
git diff --check
```

Serahkan daftar file yang diubah, hasil pemeriksaan, tangkapan layar beranda dan status, serta kendala yang masih tersisa. Bedakan hasil tes otomatis dari pemeriksaan manual.
