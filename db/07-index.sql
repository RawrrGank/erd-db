-- 07 Index untuk query utama + bukti plan (Lab sesi 23)
-- Index composite: kolom filter "=" dulu, kolom rentang (waktu) sesudahnya.
-- Query utama (mrc_query_utama): mrc_orders WHERE merchant_id = :merchant AND created_at dalam satu bulan,
-- ditambah pembayaran per order. Tanpa index, Oracle membaca seluruh 50.000+ baris MRC_ORDERS (TABLE ACCESS FULL)
-- karena FK merchant_id tidak otomatis di-index.
-- Dua index UNIQUE berbasis fungsi (uq_mrc_payments_success, uq_mrc_merchant_applications_nik_aktif) ada di 01-ddl.sql
-- karena berperan sebagai aturan data.

DROP INDEX IF EXISTS mrc_idx_orders_merchant_created;
DROP INDEX IF EXISTS mrc_idx_payments_order;
DROP INDEX IF EXISTS mrc_idx_order_items_order;
DROP INDEX IF EXISTS mrc_idx_stock_product_created;
DROP INDEX IF EXISTS mrc_idx_app_status_submitted;
DROP INDEX IF EXISTS mrc_idx_logs_app_created;
DROP INDEX IF EXISTS mrc_idx_notifications_user_read;

-- FK pembayaran -> order (sekarang 1:N, tidak lagi UNIQUE): dipakai query utama untuk mengambil pembayaran tiap order
CREATE INDEX mrc_idx_payments_order ON mrc_payments (order_id);

-- Sebelum index utama
EXPLAIN PLAN SET STATEMENT_ID = 'MRC_SEBELUM' FOR SELECT * FROM mrc_query_utama;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'MRC_SEBELUM', 'BASIC +COST +ROWS'));

CREATE INDEX mrc_idx_orders_merchant_created ON mrc_orders (merchant_id, created_at);

-- Sesudah index: harapannya INDEX RANGE SCAN pada mrc_idx_orders_merchant_created
EXPLAIN PLAN SET STATEMENT_ID = 'MRC_SESUDAH' FOR SELECT * FROM mrc_query_utama;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'MRC_SESUDAH', 'BASIC +COST +ROWS'));

-- Index pendukung fitur lain
-- Detail transaksi: item per order (POS-07)
CREATE INDEX mrc_idx_order_items_order ON mrc_order_items (order_id);
-- Riwayat stok per produk, urut waktu (PRD-05)
CREATE INDEX mrc_idx_stock_product_created ON mrc_stock_movements (product_id, created_at);
-- Antrian verifikasi backoffice: pengajuan SUBMITTED yang paling lama menunggu dulu (REV-01)
CREATE INDEX mrc_idx_app_status_submitted ON mrc_merchant_applications (status, submitted_at);
-- Linimasa status pengajuan (ONB-05)
CREATE INDEX mrc_idx_logs_app_created ON mrc_application_status_logs (application_id, created_at);
-- Pusat notifikasi: notifikasi per pengguna, belum dibaca dulu (NOTIF-04)
CREATE INDEX mrc_idx_notifications_user_read ON mrc_notifications (user_id, read_at);

DELETE FROM plan_table WHERE statement_id IN ('MRC_SEBELUM', 'MRC_SESUDAH');
COMMIT;
