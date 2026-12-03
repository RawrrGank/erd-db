# Product Brief · Wondr Merchant: Onboarding Merchant, QRIS, Katalog & POS

Ringkasan ide produk kelompok untuk ALP Database Sprint, diselaraskan dengan PRD fase 1 (final project). Nama ide adalah konsep fitur fiktif untuk latihan, bukan produk resmi BNI. Semua data simulasi. Salin yang dipakai ke README repo bagian **Masalah dan pengguna**.

| Ringkasan | Isi |
| --- | --- |
| Tema | E-commerce: Sistem Manajemen & Analisis Transaksi Merchant |
| Produk BNI yang dikembangkan | wondr Merchant (QRIS) |
| Jenis ide | Fitur baru di produk BNI yang sudah ada |
| Awalan tabel | `MRC_` |
| Role | `OWNER`, `CASHIER`, `VERIFIER`, `SUPER_ADMIN` |
| Cakupan fase 1 | Onboarding merchant, QRIS (simulasi), katalog produk, POS. Semua yang menyentuh customer akhir ditunda |

## Fitur usulan

| Aspek | Isi |
| --- | --- |
| Produk induk | wondr Merchant, layanan BNI untuk pemilik usaha |
| Yang sudah ada | Diluncurkan 21 Agu 2026: registrasi merchant, buka rekening, buat QRIS, pantau transaksi real time, notifikasi, settlement otomatis sampai 5 kali sehari ([BNI](https://www.bni.co.id/id-id/beranda/kabar-bni/berita/articleid/28563/bni-perkuat-layanan-digital-bisnis-lewat-bnidirect-bisnis-dan-wondr-merchant), [TopBusiness](https://www.topbusiness.id/134863/bni-integrasikan-transaksi-dan-pembiayaan-pelaku-usaha-lewat-bnidirect-dan-wondr-merchant.html)) |
| Celah | Pendaftaran merchant masih melibatkan kunjungan cabang dan berkas fisik dengan status yang tidak transparan. Setelah punya QRIS, banyak UMKM tetap mencatat penjualan dan stok secara manual karena QRIS dan pencatatan transaksi berada di alat terpisah. Tanpa katalog digital, merchant sulit dibawa ke kanal online |
| Fitur usulan | Pengajuan merchant online dengan verifikasi di backoffice, QRIS statis otomatis saat disetujui, QRIS dinamis per transaksi, katalog produk dan stok, serta POS tunai dan QRIS yang langsung memotong stok |
| Nilai untuk BNI | Transaksi QRIS dan jumlah merchant aktif berpotensi naik, dana penjualan QRIS masuk ke rekening BNI merchant, data penjualan bisa menjadi bahan penilaian pembiayaan, dan katalog menjadi fondasi pemesanan online di fase berikutnya |

**Kenapa BNI perlu ini:** bank lain sudah melengkapi aplikasi merchant dengan pencatatan penjualan, katalog, dan stok ([Katadata, 26 Sep 2026](https://katadata.co.id/finansial/keuangan/6ab728399f95b/livin-merchant-kemudahan-jalankan-usaha-dalam-satu-aplikasi)). Tanpa fitur ini, merchant BNI perlu aplikasi lain untuk mengelola usahanya dan wondr Merchant hanya dipakai untuk menerima pembayaran.

## Masalah dan pengguna

Pemilik UMKM dengan satu outlet harus ke cabang untuk mendaftar sebagai merchant, lalu mencatat penjualan, stok, dan pembayaran secara terpisah. Stok sering selisih dengan catatan, pembayaran QRIS yang belum selesai terlewat, penjualan tunai dan QRIS sulit direkap, dan pemilik tidak tahu produk mana yang paling laku.

| Role | Contoh persona | Kebutuhan | Aplikasi |
| --- | --- | --- | --- |
| `OWNER` | Bu Ani, pemilik warung makan dengan 1 kasir | Daftar tanpa ke cabang, tahu status pengajuan, mengelola katalog dan stok, melihat penjualan | Mobile (utama) + Web |
| `CASHIER` | Dimas, karyawan warung Bu Ani | Input pesanan cepat, terima pembayaran tunai atau QRIS, bagikan struk | Mobile |
| `VERIFIER` | Petugas tim merchant acquiring BNI | Antrian pengajuan yang rapi, lihat berkas, keputusan dengan alasan, jejak audit | Web (backoffice) |
| `SUPER_ADMIN` | Pengelola sistem | Kelola akun admin, master data, monitoring | Web (backoffice) |

Kasir hanya bisa mengakses POS dan riwayat transaksinya sendiri; ia tidak bisa mengubah harga, stok manual, atau data merchant. Pembeli tidak login di fase 1. Pembayaran QRIS dari sisi pembeli disimulasikan lewat simulator pembayaran terpisah yang mengirim webhook.

## Fitur MVP

ID di kurung merujuk ke kebutuhan prioritas M dan S di PRD bagian 5.

1. Registrasi dengan email, nomor HP, password, verifikasi OTP, login, dan kunci akun setelah gagal login berulang; role `OWNER`, `CASHIER`, `VERIFIER`, `SUPER_ADMIN` (AUTH-01..06).
2. Pengajuan merchant bertahap yang bisa disimpan sebagai draft: data pemilik, usaha, rekening pencairan, unggah berkas, dan linimasa status. Satu NIK hanya satu pengajuan aktif (ONB-01..07).
3. Review di backoffice: antrian, klaim pengajuan (terkunci ke satu verifikator), checklist per berkas, lalu setujui, minta revisi, atau tolak dengan alasan dan jejak audit (REV-01..05).
4. Aktivasi otomatis saat disetujui: merchant `ACTIVE`, MID, NMID simulasi, dan QRIS statis dalam satu transaksi (REV-06, QR-01..02).
5. Notifikasi in-app untuk setiap perubahan status pengajuan, pembayaran QRIS diterima, dan stok menipis (NOTIF-01, 03, 04).
6. Katalog produk: kategori, produk dengan SKU, harga, foto (maks. 3), stok atau tanpa stok, aktif/nonaktif, flag publikasi, riwayat stok, dan peringatan stok menipis (PRD-01..08).
7. POS: keranjang, checkout tunai (langsung lunas) atau QRIS dinamis (stok dipesan, berlaku 15 menit), percobaan QRIS ulang, pembatalan, dan pembayaran ke QRIS statis tanpa item (POS-01..06, QR-03..07).
8. Refund transaksi lunas oleh pemilik, stok dikembalikan dan dikecualikan dari omzet (POS-10).
9. Riwayat transaksi dan ringkasan penjualan harian per metode bayar serta penjualan per produk per bulan (POS-07..08).
