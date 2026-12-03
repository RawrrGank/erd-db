# Perubahan dari Starter

Lab 21 · catatan perubahan ERD group terhadap ERD starter ide dari instruktur. Satu baris per perubahan: tabel atau kolom yang ditambah, diubah, atau dihapus, dan alasannya (fitur MVP yang membutuhkan). ERD dan data dictionary harus sudah mengikuti setiap perubahan di sini.

## Revisi 1 · dari starter ke Merchant Kasir & Katalog (sesi 21-23)

| Perubahan | Alasan (fitur MVP) |
| --- | --- |
| Menggabungkan konsep Merchant POS (Starter Ide 1) dan Merchant Store (Starter Ide 2) menjadi satu sistem Merchant Kasir & Katalog dengan prefix tabel `MRC_`. | Mengintegrasikan pengelolaan merchant, katalog produk, kasir, pembayaran, dan stok dalam satu MVP yang berfokus pada operasional merchant. |
| Menghapus konsep multi-outlet (`POS_OUTLETS`) dan pengelolaan stok per outlet (`POS_OUTLET_STOCKS`). | MVP berfokus pada operasional satu merchant tanpa pengelolaan cabang dan stok per outlet. |
| Menghapus konsep shift kasir (`POS_SHIFTS`). | MVP tidak memerlukan pencatatan pembukaan, penutupan, dan saldo kas berdasarkan shift. |
| Menghapus konsep settlement QRIS (`POS_SETTLEMENTS`). | MVP hanya mencatat transaksi dan status pembayaran, tanpa pengelolaan batch settlement ke rekening merchant. |
| Menghapus konsep marketplace multi-seller, buyer, dan pesanan marketplace (`MKT_SELLERS`, `MKT_BUYERS`, `MKT_ORDERS`, `MKT_ORDER_ITEMS`). | MVP bukan marketplace yang mempertemukan banyak penjual dan pembeli, melainkan sistem kasir dan katalog untuk merchant. |
| Mengubah tabel pengguna menjadi `MRC_APP_USERS` dengan role `ADMIN`, `VERIFIKATOR`, `PEMILIK`, dan `KASIR`. | Mendukung akses admin, verifikasi pengajuan merchant, pemilik merchant, dan kasir dalam satu sistem. |
| Menambahkan `MRC_MERCHANT_APPLICATIONS`. | Mendukung pendaftaran merchant, pengumpulan data usaha, serta proses verifikasi dan persetujuan merchant. |
| Menambahkan `MRC_APPLICATION_DOCUMENTS`. | Mendukung unggah dan pengelolaan dokumen persyaratan merchant, termasuk dokumen yang perlu diperbaiki saat revisi. |
| Menambahkan `MRC_APPLICATION_LOGS`. | Mendukung histori perubahan status pengajuan dan audit aktivitas verifikator. |
| Mengubah entitas merchant menjadi `MRC_MERCHANTS` yang hanya terbentuk dari pengajuan yang disetujui, serta menyimpan MID, NMID, dan QRIS statis. | Mendukung aktivasi merchant setelah verifikasi serta identitas merchant dan QRIS statis. |
| Menambahkan `MRC_CATEGORIES`. | Mendukung pengelompokan katalog produk berdasarkan kategori milik merchant. |
| Mengubah pengelolaan produk menjadi `MRC_PRODUCTS`, dengan SKU, kategori, harga, stok, dan batas stok minimum. | Mendukung katalog produk, pengelolaan stok, serta peringatan stok menipis. |
| Mengubah transaksi menjadi `MRC_ORDERS` dan `MRC_ORDER_ITEMS`. | Mendukung transaksi kasir dengan pencatatan item, harga saat transaksi, diskon, total, catatan, serta status transaksi. |
| Mengubah pembayaran menjadi `MRC_PAYMENTS` dengan metode `CASH`, `QRIS_STATIS`, dan `QRIS_DINAMIS`. | Mendukung pembayaran tunai dan QRIS, termasuk QRIS dinamis dengan status pending dan expired. |
| Menambahkan `MRC_STOCK_MOVEMENTS`. | Mendukung histori perubahan stok akibat stok masuk, penjualan, pengembalian karena void/refund, dan penyesuaian stok. |

## Revisi 2 · diselaraskan dengan PRD Wondr Merchant fase 1 (2026-12-03)

ERD sekarang mengikuti 14 tabel di PRD (tab ERD). Konvensi lab tetap dipakai: PK bernama `<entitas>_id`, uang `NUMBER(15,2)`, waktu `TIMESTAMP`, dan skrip DDL aman dijalankan ulang.

| Perubahan | Alasan (fitur MVP / ID PRD) |
| --- | --- |
| `MRC_APP_USERS` diganti nama menjadi `MRC_USERS`; `full_name` menjadi `name`. | Mengikuti nama tabel dan kolom di PRD bagian 7. |
| Role diganti dari `ADMIN`, `VERIFIKATOR`, `PEMILIK`, `KASIR` menjadi `SUPER_ADMIN`, `VERIFIER`, `OWNER`, `CASHIER`. | Mengikuti PRD bagian 3 dan kontrak API (`@PreAuthorize`). |
| `MRC_USERS` menambah `is_verified`, `failed_login`, `locked_until`, `last_login_at`, `updated_at`. | Verifikasi OTP (AUTH-02) dan kunci akun setelah 5 kali gagal login (AUTH-06). |
| `MRC_MERCHANT_APPLICATIONS`: `nik` dan `bank_account_no` diganti `nik_enc` dan `bank_account_enc` (terenkripsi); menambah `nik_hash`, `owner_address`, `mcc`, `lat`, `lng`, `monthly_revenue`, `bank_account_name`, `locked_by`, `updated_at`. | Data pribadi dienkripsi (PRD bagian 9), data usaha lengkap (alur A), klaim review terkunci ke satu verifikator (REV-02). `nik_hash` (SHA-256) adalah tambahan group agar aturan satu pengajuan aktif per NIK (ONB-07) bisa dijaga database, karena NIK terenkripsi tidak bisa dibandingkan. |
| Kolom inti pengajuan boleh kosong saat `DRAFT`, wajib lengkap setelah dikirim. | Form bertahap yang disimpan per langkah (ONB-01) dan pengajuan lengkap saat dikirim (ONB-04). |
| `MRC_APPLICATION_DOCUMENTS`: `file_url` menjadi `file_key`; menambah `mime_type`, `file_size`, `version`, `review_status`, `review_note`; jenis `FOTO_USAHA` diganti `STORE_FRONT` dan `PRODUCT_PHOTO`. | Batas tipe dan ukuran berkas (ONB-03), revisi menambah versi baru (ONB-06), checklist valid/tidak valid per berkas (REV-04). Berkas wajib ditetapkan group: `KTP`, `SELFIE_KTP`, `NIB`, `STORE_FRONT`. |
| `MRC_APPLICATION_LOGS` diganti nama menjadi `MRC_APPLICATION_STATUS_LOGS`, dengan `CHECK` transisi state machine. | Nama mengikuti PRD; hanya transisi PRD bagian 6 yang boleh tercatat. |
| Menambahkan `MRC_MERCHANT_QRIS`; kolom `qris_static` dihapus dari `MRC_MERCHANTS`. | QRIS statis dipisah seperti di PRD (QR-01..02), satu baris per merchant di fase 1. |
| `MRC_MERCHANTS`: `merchant_name` menjadi `name`; menambah `slug` dan `mcc`. | `slug` untuk halaman toko `/toko/{slug}` fase 2; `mcc` untuk tag 52 payload QRIS. |
| `MRC_CATEGORIES`: `category_name` menjadi `name`; menambah `sort_order`. | Mengikuti PRD; urutan tab kategori di POS (POS-01). |
| `MRC_PRODUCTS`: `product_name` menjadi `name`; menambah `description`, `cost_price`, `unit`, `track_stock`, `is_published`, `deleted_at`, `updated_at`. | CRUD produk lengkap (PRD-02), produk jasa tanpa stok (PRD-04), flag katalog publik (PRD-08), soft delete. |
| Menambahkan `MRC_PRODUCT_IMAGES`. | Foto produk maksimal 3 (PRD-02). |
| `MRC_ORDERS`: menambah `channel` dan `expired_at`; `cashier_id` boleh kosong; status `VOID` dihapus. | Fondasi pemesanan online (`channel = ONLINE`, fase 3), batas waktu QRIS dinamis 15 menit (QR-06), pembayaran ke QRIS statis tanpa kasir (QR-07). Void digabung ke `REFUNDED` (POS-10). `cancel_reason` tetap dipakai sebagai tambahan group untuk alasan batal dan refund. |
| `MRC_PAYMENTS`: metode menjadi `CASH`/`QRIS`; status menjadi `PENDING`/`SUCCESS`/`FAILED`/`EXPIRED`; menambah `raw_callback`; `expired_at` dipindah ke order; relasi order-pembayaran menjadi 1:N. | Mengikuti PRD; percobaan QRIS ulang disimpan sebagai baris baru, dengan index unik berbasis fungsi agar tetap hanya satu `SUCCESS` per order. Callback disimpan sebagai JSON (QR-05). |
| `MRC_STOCK_MOVEMENTS`: `qty_change` menjadi `qty`; menambah `stock_before`; jenis `RETURN` diganti `RESERVE` dan `RELEASE`. | Riwayat stok sebelum/sesudah (PRD-05); QRIS memesan stok saat checkout dan melepasnya saat kedaluwarsa, batal, atau refund (POS-04, POS-05, QR-06). Kolom `order_id` (FK) dipertahankan sebagai pengganti `reference_type`/`reference_id` di PRD karena satu-satunya referensi adalah order. |
| Menambahkan `MRC_NOTIFICATIONS`. | Pusat notifikasi in-app untuk status pengajuan, pembayaran, dan stok menipis (NOTIF-01, 03, 04, PRD-06). |
