# Wondr Merchant · ALP Database Group kelompok-5

Ide: `Wondr Merchant: Onboarding Merchant, QRIS, Katalog & POS` · Tema: `E-commerce` · Awalan tabel: `MRC_` · Anggota: `TODO <nama panggilan, peran>`

Repo ini berisi database ALP group dari sesi 21-23, dipresentasikan di akhir sesi 24, lalu diserahkan ke pengajar backend (Node.js/Express). Skema mengikuti PRD Wondr Merchant fase 1 (14 tabel), dengan konvensi lab yang tetap dipakai (lihat `docs/starter-changes.md`). Titik awalnya folder starter ide dari instruktur (`docs/product-brief.md`, `docs/erd.drawio.png`, `docs/data-dictionary.md`). Semua data simulasi: kode bertanda `SIM`, email `example.com`, tanpa data nasabah atau data internal bank.

## Alur project

Hasil tiap sesi masuk ke repo ini, lalu repo diserahkan ke sesi backend:

```mermaid
---
config:
  look: classic
  flowchart:
    wrappingWidth: 260
---
flowchart LR
  s21["Sesi 21<br/>Tahap 1<br/>ERD + data dictionary"]
  s22["Sesi 22<br/>Tahap 2<br/>tabel + data contoh"]
  s23["Sesi 23<br/>Tahap 3<br/>laporan + index"]
  s24["Sesi 24<br/>16.00<br/>presentasi group"]
  be["Sesi backend<br/>Node.js/Express"]
  s21 -->|data dictionary| s22
  s22 -->|tabel + data| s23
  s23 -->|README + bukti cek| s24
  s24 -->|repo group| be
  style s21 fill:#1C4587,color:#fff,stroke:#1C4587
  style s22 fill:#F06634,color:#fff,stroke:#F06634
  style s23 fill:#1C4587,color:#fff,stroke:#1C4587
  style s24 fill:#F06634,color:#fff,stroke:#F06634
  style be fill:#1C4587,color:#fff,stroke:#1C4587
```

## Masalah dan pengguna

**Ide:** pelaku usaha mengajukan diri menjadi merchant BNI secara online, langsung mendapat QRIS setelah disetujui, lalu berjualan lewat aplikasi kasir (POS) yang terhubung dengan katalog dan stok. Pendaftaran merchant saat ini masih melibatkan kunjungan cabang dan berkas fisik, dan setelah punya QRIS banyak UMKM tetap mencatat penjualan dan stok secara manual di alat terpisah.

| Posisi ide | Isi |
| --- | --- |
| Jenis ide | `Integrasi produk BNI yang sudah ada` |
| Produk BNI yang dikaitkan | wondr Merchant (QRIS) |
| Titik integrasi di database | `MRC_MERCHANTS.mid`/`nmid` dan `MRC_MERCHANT_QRIS.payload` (QRIS statis EMVCo), `MRC_PAYMENTS.method = 'QRIS'` dengan `qris_payload`, `reference_no`, `raw_callback` (QRIS dinamis dan webhook), `MRC_MERCHANT_APPLICATIONS.bank_account_enc` (rekening pencairan BNI) |

Integrasi disimulasikan di database group dengan data `SIM`, tanpa API atau data nasabah sungguhan. NMID simulasi; pembayaran QRIS dari sisi pembeli disimulasikan oleh simulator pembayaran yang mengirim webhook.

| Pengguna | Kebutuhan |
| --- | --- |
| Pemilik merchant (`OWNER`) | Mendaftar tanpa ke cabang, memantau status pengajuan, mengelola katalog dan stok, melihat penjualan |
| Kasir (`CASHIER`) | Input pesanan cepat, menerima pembayaran tunai atau QRIS, membagikan struk |
| Verifikator BNI (`VERIFIER`) | Antrian pengajuan, memeriksa berkas, memutuskan dengan alasan, jejak audit |
| Super admin (`SUPER_ADMIN`) | Mengelola akun admin, master data, monitoring |

## Fitur MVP

Diselaraskan dengan kebutuhan prioritas M dan S di PRD bagian 5. Setiap tabel di ERD dipakai minimal satu fitur.

1. Registrasi, verifikasi OTP, dan login dengan role `OWNER`, `CASHIER`, `VERIFIER`, `SUPER_ADMIN`; akun dikunci setelah 5 kali gagal login (`MRC_USERS`).
2. Pengajuan merchant bertahap (draft), unggah berkas berversi, dan linimasa status; satu NIK satu pengajuan aktif (`MRC_MERCHANT_APPLICATIONS`, `MRC_APPLICATION_DOCUMENTS`, `MRC_APPLICATION_STATUS_LOGS`).
3. Review backoffice: klaim pengajuan, checklist per berkas, setujui / minta revisi / tolak dengan alasan dan jejak audit.
4. Aktivasi otomatis: merchant `ACTIVE`, MID, NMID simulasi, dan QRIS statis (`MRC_MERCHANTS`, `MRC_MERCHANT_QRIS`).
5. Katalog: kategori, produk, foto (maks. 3), stok atau tanpa stok, riwayat stok, peringatan stok menipis (`MRC_CATEGORIES`, `MRC_PRODUCTS`, `MRC_PRODUCT_IMAGES`, `MRC_STOCK_MOVEMENTS`).
6. POS: checkout tunai atau QRIS dinamis (stok dipesan, berlaku 15 menit), percobaan QRIS ulang, pembatalan, refund, pembayaran ke QRIS statis (`MRC_ORDERS`, `MRC_ORDER_ITEMS`, `MRC_PAYMENTS`).
7. Notifikasi in-app untuk status pengajuan, pembayaran diterima, dan stok menipis (`MRC_NOTIFICATIONS`).
8. Riwayat transaksi, ringkasan penjualan harian per metode bayar, dan penjualan per produk per bulan.

## Cara menjalankan

Database project memakai user sendiri, `WONDR_MERCHANT`, sebagai pemilik semua tabel, view, dan index `MRC_*`.

**Sekali saja: siapkan Oracle dan user project**

1. Jalankan Oracle Database Free di Docker (lewati kalau container sudah ada; ganti `ISI_PASSWORD_ADMIN` dengan password admin buatan sendiri, minimal 8 karakter, huruf besar, huruf kecil, dan angka):

   ```bash
   docker run -d --name oracle-alp -p 1521:1521 -e ORACLE_PWD=ISI_PASSWORD_ADMIN -v oracle-alp-data:/opt/oracle/oradata container-registry.oracle.com/database/free:23.26.4.0-lite
   ```

   Tunggu sampai `docker ps` menunjukkan `(healthy)`. Kalau container sudah ada tapi berhenti: `docker start oracle-alp`.
2. Buat user `WONDR_MERCHANT` dari folder utama repo:

   ```bash
   docker cp setup/01-wondr-merchant.sql oracle-alp:/tmp/01-wondr-merchant.sql
   docker exec -it oracle-alp sqlplus / as sysdba "@/tmp/01-wondr-merchant.sql"
   ```

   Saat muncul `Password baru untuk WONDR_MERCHANT:`, ketik password (tidak tampil di layar) lalu Enter, dan catat. Hasil yang harus terlihat: satu baris `WONDR_MERCHANT  USERS  OPEN` lalu `Setup WONDR_MERCHANT selesai.` Skrip aman dijalankan ulang, misalnya untuk mengganti password. Tanda kutip pada `"@/tmp/..."` wajib di Windows PowerShell.
3. Di SQL Developer for VS Code, buat koneksi baru: Connection Name `WONDR_MERCHANT @ FREEPDB1`, Hostname `localhost`, Port `1521`, Service Name `FREEPDB1`, Username `WONDR_MERCHANT`, Password dari langkah 2. Klik **Test**, lalu **Save**.
4. Buka `check/00-cek-koneksi.sql`, pasang koneksi `WONDR_MERCHANT @ FREEPDB1`, tekan **F5**. Harus terlihat `WONDR_MERCHANT`, `FREEPDB1`, `freepdb1`, dan role `DB_DEVELOPER_ROLE`.

**Membangun database project**

1. Pastikan container `oracle-alp` jalan (`docker ps` menunjukkan `(healthy)`).
2. Buka `db/00-run-all.sql` di VS Code, pasang koneksi `WONDR_MERCHANT @ FREEPDB1`, tekan **F5**.
3. Hasil akhir: `TODO` (salin tabel jumlah baris dari output 00-run-all.sql). Jumlah yang diharapkan dari skrip ini:

   | Tabel | Baris (SIM + UJI) |
   | --- | --- |
   | `MRC_USERS` | 515 (15 + 500) |
   | `MRC_MERCHANT_APPLICATIONS` | 508 (8 + 500) |
   | `MRC_APPLICATION_DOCUMENTS` | 2.035 (35 + 2.000) |
   | `MRC_APPLICATION_STATUS_LOGS` | 1.521 (21 + 1.500) |
   | `MRC_MERCHANTS` | 503 (3 + 500) |
   | `MRC_MERCHANT_QRIS` | 503 (3 + 500) |
   | `MRC_CATEGORIES` | 7 |
   | `MRC_PRODUCTS` | 509 (9 + 500) |
   | `MRC_PRODUCT_IMAGES` | 7 |
   | `MRC_STOCK_MOVEMENTS` | 24 |
   | `MRC_ORDERS` | 50.010 (10 + 50.000) |
   | `MRC_ORDER_ITEMS` | 50.012 (12 + 50.000) |
   | `MRC_PAYMENTS` | 50.011 (11 + 50.000) |
   | `MRC_NOTIFICATIONS` | 12 |

4. Test aturan data: `db/03-test-invalid.sql`, **F5**. Semua perintah harus ditolak.
5. Test transaksi: `db/06-transaksi.sql`, **F5**.

Isi folder `db/` dan urutan yang dipanggil `00-run-all.sql`:

```mermaid
---
config:
  look: classic
  flowchart:
    wrappingWidth: 260
---
flowchart TB
  run["00-run-all.sql · F5"]
  run -->|1| f01["01-ddl.sql<br/>14 tabel + constraint · sesi 22"]
  run -->|2| f02["02-seed.sql<br/>data contoh · sesi 22"]
  run -->|3| f04["04-test-data.sql<br/>test data · sesi 23"]
  run -->|4| f05["05-laporan.sql<br/>5 view · sesi 23"]
  run -->|5| f07["07-index.sql<br/>index · sesi 23"]
  subgraph sendiri["Dijalankan sendiri, tidak lewat 00-run-all.sql"]
    f03["03-test-invalid.sql<br/>harus ditolak · sesi 22"]
    f06["06-transaksi.sql<br/>COMMIT dan ROLLBACK · sesi 23"]
  end
  f04 ~~~ sendiri
  style sendiri fill:#EEF3FA,stroke:#1C4587,color:#1B3868
  style run fill:#1C4587,color:#fff,stroke:#1C4587
  style f01 fill:#1C4587,color:#fff,stroke:#1C4587
  style f02 fill:#1C4587,color:#fff,stroke:#1C4587
  style f04 fill:#F06634,color:#fff,stroke:#F06634
  style f05 fill:#F06634,color:#fff,stroke:#F06634
  style f07 fill:#F06634,color:#fff,stroke:#F06634
  style f03 fill:#1C4587,color:#fff,stroke:#1C4587
  style f06 fill:#F06634,color:#fff,stroke:#F06634
```

## ERD

Gambar di bawah adalah `docs/erd.drawio.png` (bisa dibuka dan diedit di VS Code dengan editor Draw.io). Perubahan dari starter dan dari versi sebelum PRD dicatat di `docs/starter-changes.md`.

![ERD](docs/erd.drawio.png)

`MRC_MERCHANTS` adalah pusat: kategori, produk, QRIS, dan order semuanya merujuk ke merchant. Semua FK memakai `ON DELETE` default (restrict), sehingga data transaksi dan audit tidak ikut terhapus.

| Relasi | Arti |
| --- | --- |
| `MRC_USERS 1:N MRC_MERCHANT_APPLICATIONS` (`user_id`) | Satu akun bisa punya beberapa pengajuan, tetapi hanya satu yang aktif per NIK |
| `MRC_USERS 1:N MRC_MERCHANT_APPLICATIONS` (`locked_by`, `reviewed_by`) | Verifikator yang mengklaim dan memutuskan pengajuan |
| `MRC_USERS 1:N MRC_APPLICATION_STATUS_LOGS` (`actor_id`) | Siapa yang mengubah status pengajuan |
| `MRC_USERS 1:1 MRC_MERCHANTS` (`owner_user_id`) | Pemilik merchant |
| `MRC_MERCHANTS 1:N MRC_USERS` (`merchant_id`) | Pemilik dan kasir milik satu merchant |
| `MRC_USERS 1:N MRC_ORDERS` (`cashier_id`) | Kasir atau pemilik yang membuat order |
| `MRC_USERS 1:N MRC_STOCK_MOVEMENTS` (`actor_id`) | Pelaku perubahan stok |
| `MRC_USERS 1:N MRC_NOTIFICATIONS` (`user_id`) | Penerima notifikasi |
| `MRC_MERCHANT_APPLICATIONS 1:N MRC_APPLICATION_DOCUMENTS` | Berkas per pengajuan, termasuk versi revisi |
| `MRC_MERCHANT_APPLICATIONS 1:N MRC_APPLICATION_STATUS_LOGS` | Jejak audit status pengajuan |
| `MRC_MERCHANT_APPLICATIONS 1:0..1 MRC_MERCHANTS` | Merchant hanya terbentuk dari pengajuan yang disetujui |
| `MRC_MERCHANTS 1:N MRC_MERCHANT_QRIS` | QRIS statis merchant (fase 1 satu baris per merchant) |
| `MRC_MERCHANTS 1:N MRC_CATEGORIES` | Kategori milik merchant |
| `MRC_MERCHANTS 1:N MRC_PRODUCTS` | Produk milik merchant |
| `MRC_CATEGORIES 1:N MRC_PRODUCTS` | Produk boleh tanpa kategori |
| `MRC_PRODUCTS 1:N MRC_PRODUCT_IMAGES` | Maksimal 3 foto per produk |
| `MRC_PRODUCTS 1:N MRC_STOCK_MOVEMENTS` | Riwayat stok, hanya insert |
| `MRC_PRODUCTS 1:N MRC_ORDER_ITEMS` | Nama dan harga di-snapshot di item |
| `MRC_MERCHANTS 1:N MRC_ORDERS` | Semua transaksi merchant |
| `MRC_ORDERS 1:N MRC_ORDER_ITEMS` | Item dalam satu order |
| `MRC_ORDERS 1:N MRC_PAYMENTS` | Biasanya satu pembayaran; N untuk percobaan QRIS ulang, maksimal satu `SUCCESS` |
| `MRC_ORDERS 1:N MRC_STOCK_MOVEMENTS` | Gerakan stok `SALE`, `RESERVE`, `RELEASE` milik satu order |

## Aturan data penting

| Aturan | Constraint | Alasan bisnis |
| --- | --- | --- |
| Satu NIK hanya punya satu pengajuan berjalan atau disetujui | `uq_mrc_merchant_applications_nik_aktif` (UNIQUE berbasis fungsi) | ONB-07: mencegah pengajuan ganda untuk orang yang sama |
| Draft boleh setengah terisi, tetapi pengajuan yang dikirim wajib lengkap | `ck_mrc_merchant_applications_complete` | ONB-01 dan ONB-04: form bertahap tanpa mengirim data kosong ke verifikator |
| Pengajuan yang direview terkunci ke satu verifikator; revisi dan penolakan wajib beralasan | `ck_mrc_merchant_applications_lock`, `ck_mrc_merchant_applications_decision` | REV-02 dan REV-05: dua verifikator tidak memeriksa berkas yang sama, keputusan bisa diaudit |
| Jejak audit hanya mencatat transisi state machine | `ck_mrc_application_status_logs_transition` | PRD bagian 6: status tidak bisa melompat, mis. `DRAFT` langsung `APPROVED` |
| Satu order paling banyak punya satu pembayaran `SUCCESS` | `uq_mrc_payments_success` (UNIQUE berbasis fungsi) | QRIS boleh dicoba ulang, tetapi uang tidak boleh tercatat dua kali |
| Tunai selalu lunas dan uang diterima cukup | `ck_mrc_payments_cash` | POS-03: kembalian tidak boleh negatif |
| Riwayat stok berantai dan berarah benar | `ck_mrc_stock_movements_balance`, `ck_mrc_stock_movements_dir` | PRD-05: `stock_after = stock_before + qty`; `SALE`/`RESERVE` mengurangi, `RELEASE` mengembalikan |
| Stok tidak boleh negatif | `ck_mrc_products_stock` | PRD-04: tidak bisa menjual melebihi stok |
| Total order = subtotal - diskon, diskon tidak melebihi subtotal | `ck_mrc_orders_total`, `ck_mrc_orders_discount` | Omzet di laporan selalu konsisten |

Aturan lintas baris yang tidak bisa dijaga `CHECK` (status order vs pembayaran, stok vs riwayat, berkas wajib, status pengajuan vs log, dan lainnya) diperiksa view `mrc_cek_validasi`.

## Peta fitur → tabel → query

Endpoint mengikuti kontrak awal di PRD bagian 8 (prefix `/api/v1`, respons `{ success, data, message, errors }`) dan dibangun di sesi backend.

| Fitur MVP | Tabel | Query / pola | Endpoint usulan |
| --- | --- | --- | --- |
| Registrasi + OTP | `MRC_USERS` | `INSERT` dengan `is_verified = 0`; `UPDATE ... SET is_verified = 1` setelah OTP valid | `POST /auth/register`, `POST /auth/otp/verify` |
| Login + role, kunci akun | `MRC_USERS` | `SELECT ... WHERE email = :e AND is_active = 1`; gagal: `UPDATE failed_login`, `locked_until` | `POST /auth/login` |
| Pengajuan bertahap | `MRC_MERCHANT_APPLICATIONS` | `INSERT` status `DRAFT`; `UPDATE ... WHERE status IN ('DRAFT','NEED_REVISION')` | `POST /applications`, `PATCH /applications/{id}` |
| Unggah berkas | `MRC_APPLICATION_DOCUMENTS` | `INSERT` dengan `version = MAX(version) + 1` per jenis | `POST /applications/{id}/documents` |
| Kirim + linimasa | `MRC_MERCHANT_APPLICATIONS`, `MRC_APPLICATION_STATUS_LOGS`, `MRC_NOTIFICATIONS` | `UPDATE status` + `INSERT` log + notifikasi dalam satu transaksi; linimasa `ORDER BY created_at` | `POST /applications/{id}/submit`, `GET /applications/me` |
| Antrian review | `MRC_MERCHANT_APPLICATIONS` | `WHERE status = 'SUBMITTED' ORDER BY submitted_at` (`mrc_idx_app_status_submitted`) | `GET /admin/applications` |
| Klaim pengajuan | `MRC_MERCHANT_APPLICATIONS`, `MRC_APPLICATION_STATUS_LOGS` | `UPDATE ... SET status = 'IN_REVIEW', locked_by = :v WHERE status = 'SUBMITTED'` | `POST /admin/applications/{id}/claim` |
| Checklist berkas | `MRC_APPLICATION_DOCUMENTS` | `UPDATE review_status, review_note` versi terakhir | `PATCH /admin/applications/{id}/documents/{docId}` |
| Keputusan + aktivasi | `MRC_MERCHANT_APPLICATIONS`, `MRC_APPLICATION_STATUS_LOGS`, `MRC_MERCHANTS`, `MRC_MERCHANT_QRIS`, `MRC_USERS`, `MRC_NOTIFICATIONS` | Satu transaksi: status, log, merchant, QRIS statis, tautkan pemilik, notifikasi | `POST /admin/applications/{id}/decision` |
| Profil + QRIS statis | `MRC_MERCHANTS`, `MRC_MERCHANT_QRIS` | `SELECT ... WHERE merchant_id = :m` | `GET /merchant`, `GET /merchant/qris` |
| Kategori + produk | `MRC_CATEGORIES`, `MRC_PRODUCTS`, `MRC_PRODUCT_IMAGES` | CRUD per `merchant_id`; produk `WHERE is_active = 1 AND deleted_at IS NULL` | `/categories`, `/products` |
| Stok + riwayat | `MRC_PRODUCTS`, `MRC_STOCK_MOVEMENTS` | `UPDATE stock` + `INSERT ADJUSTMENT`; riwayat `WHERE product_id = :p ORDER BY created_at` | `POST /products/{id}/stock-adjustments`, `GET /products/{id}/stock-movements` |
| Checkout tunai / QRIS | `MRC_ORDERS`, `MRC_ORDER_ITEMS`, `MRC_PAYMENTS`, `MRC_PRODUCTS`, `MRC_STOCK_MOVEMENTS` | Satu transaksi, lihat `db/06-transaksi.sql` | `POST /orders` |
| Webhook QRIS | `MRC_PAYMENTS`, `MRC_ORDERS`, `MRC_NOTIFICATIONS` | `UPDATE ... WHERE reference_no = :ref AND status = 'PENDING'` (idempoten) | `POST /webhooks/qris/payment` |
| Batal / kedaluwarsa | `MRC_ORDERS`, `MRC_PAYMENTS`, `MRC_PRODUCTS`, `MRC_STOCK_MOVEMENTS` | `UPDATE status` + `RELEASE` stok; job tiap menit `WHERE status = 'PENDING' AND expired_at < SYSTIMESTAMP` | `POST /orders/{id}/cancel` |
| Riwayat transaksi | `MRC_ORDERS`, `MRC_PAYMENTS` | `mrc_query_utama` (`mrc_idx_orders_merchant_created`) | `GET /orders`, `GET /orders/{id}` |
| Ringkasan harian | `MRC_ORDERS`, `MRC_PAYMENTS`, `MRC_ORDER_ITEMS` | `mrc_lap_ringkasan`, `mrc_lap_produk_bulanan` | `GET /reports/daily-summary?date=` |
| Pusat notifikasi | `MRC_NOTIFICATIONS` | `WHERE user_id = :u ORDER BY read_at NULLS FIRST, created_at DESC` | `GET /notifications`, `PATCH /notifications/{id}/read` |

## Laporan untuk dashboard

> TODO sesi 23: setelah 00-run-all.sql, cocokkan dengan hasil asli dan tempel hasil `SELECT * FROM mrc_lap_ringkasan`. Nilai di bawah adalah hasil yang diharapkan dari `db/02-seed.sql`.

| View | Hasil |
| --- | --- |
| `MRC_LAP_RINGKASAN` | 5 baris: MRC-SIM-0001 10 Nov CASH 1 transaksi omzet 50.000; 10 Nov QRIS 1 transaksi 50.000; 25 Nov QRIS 1 transaksi 36.000. MRC-SIM-0002 15 Nov QRIS 1 transaksi 157.500; 22 Nov QRIS (statis) 1 transaksi 25.000. Order refund, kedaluwarsa, batal, dan menunggu tidak dihitung |
| `MRC_LAP_PRODUK_BULANAN` | 6 baris untuk 2026-11, mis. Kopi Susu Gula Aren 4 terjual, Americano 3, Bolu Pandan 2 |
| `MRC_LAP_TANPA_PASANGAN` | 11 baris: merchant tanpa order dan tanpa kasir (MRC-SIM-0003), kategori Bumbu Dapur, 3 produk belum terjual, 4 produk aktif tanpa foto, pengajuan REG-SIM-0008 tanpa berkas |
| `MRC_CEK_VALIDASI` | 0 baris |
| `MRC_QUERY_UTAMA` | 6 order Warung Kopi SIM bulan November 2026 |

## Pertanyaan bisnis

| Pertanyaan | Dijawab oleh |
| --- | --- |
| Berapa omzet bersih merchant per hari, dipisah tunai dan QRIS? | `mrc_lap_ringkasan` |
| Produk apa yang paling laku tiap bulan? | `mrc_lap_produk_bulanan` |
| Merchant, kategori, produk, atau pengajuan mana yang belum dipakai atau belum lengkap? | `mrc_lap_tanpa_pasangan` |

## Bukti cek

> TODO sebelum presentasi: jalankan ketiga cek, tempel baris "Subtotal otomatis" dan hasil plan.

| Cek | Skor |
| --- | --- |
| `cek-erd.mjs` (sesi 21) | TODO / 80 |
| `cek-lab.sql` sesi 22 | TODO / 80 |
| `cek-lab.sql` sesi 23 | TODO / 80 |
| `00-run-all.sql` dua kali berturut-turut | TODO |
| Plan query utama | cost TODO → TODO (`INDEX RANGE SCAN` pada `mrc_idx_orders_merchant_created`) |

## Alur presentasi (5 menit)

1. Masalah, ide dan produk BNI yang dikaitkan, fitur MVP (30 detik).
2. ERD: entity pusat `MRC_MERCHANTS`, relasi, tabel user + role, perubahan dari starter dan penyelarasan dengan PRD beserta alasannya, satu aturan data penting (mis. satu pembayaran `SUCCESS` per order).
3. Demo: `00-run-all.sql`, satu perintah dari `03-test-invalid.sql`, view `mrc_lap_ringkasan`.
4. Peta fitur: 2-3 endpoint pertama (`POST /auth/register`, `POST /applications`, `POST /orders`).

## Checklist sebelum presentasi

- [ ] `00-run-all.sql` jalan dua kali berturut-turut tanpa error, di laptop yang dipakai presentasi.
- [x] ERD punya tabel user + role; ERD dan data dictionary sama dengan tabel di database.
- [x] Bagian "Perubahan dari starter" di `docs/starter-changes.md` terisi.
- [x] `03-test-invalid.sql` minimal 3 perintah ditolak, kode ORA dicatat di komentar.
- [ ] Empat view Lab 23 ada; `mrc_cek_validasi` 0 baris (cocokkan dengan hasil run).
- [ ] Bagian "Bukti cek" terisi.
- [x] Posisi ide terhadap produk BNI terisi dan titik integrasinya ada di ERD.
- [ ] Semua bagian `TODO` di README terisi.
