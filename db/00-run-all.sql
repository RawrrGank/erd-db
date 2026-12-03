-- 00 Bangun ulang database group dari nol
-- Buka file ini di VS Code, pasang koneksi WONDR_MERCHANT @ FREEPDB1, tekan F5 (Run Script).
-- User WONDR_MERCHANT dibuat sekali dengan setup/01-wondr-merchant.sql (lihat README bagian "Cara menjalankan").
-- Harus aman dijalankan berkali-kali: 01-ddl.sql menghapus objek lama dulu (termasuk nama tabel versi sebelum PRD).
-- 03-test-invalid.sql dan 06-transaksi.sql tidak dipanggil di sini (sengaja memicu error); jalankan terpisah.
-- File yang belum diisi (hanya komentar) tetap aman dipanggil.

@@01-ddl.sql
@@02-seed.sql
@@04-test-data.sql
@@05-laporan.sql
@@07-index.sql

-- Ringkasan jumlah baris tiap tabel ALP group (termasuk data UJI dari 04-test-data.sql)
SELECT 'MRC_USERS' AS tabel, COUNT(*) AS jumlah FROM mrc_users
UNION ALL SELECT 'MRC_MERCHANT_APPLICATIONS', COUNT(*) FROM mrc_merchant_applications
UNION ALL SELECT 'MRC_APPLICATION_DOCUMENTS', COUNT(*) FROM mrc_application_documents
UNION ALL SELECT 'MRC_APPLICATION_STATUS_LOGS', COUNT(*) FROM mrc_application_status_logs
UNION ALL SELECT 'MRC_MERCHANTS', COUNT(*) FROM mrc_merchants
UNION ALL SELECT 'MRC_MERCHANT_QRIS', COUNT(*) FROM mrc_merchant_qris
UNION ALL SELECT 'MRC_CATEGORIES', COUNT(*) FROM mrc_categories
UNION ALL SELECT 'MRC_PRODUCTS', COUNT(*) FROM mrc_products
UNION ALL SELECT 'MRC_PRODUCT_IMAGES', COUNT(*) FROM mrc_product_images
UNION ALL SELECT 'MRC_STOCK_MOVEMENTS', COUNT(*) FROM mrc_stock_movements
UNION ALL SELECT 'MRC_ORDERS', COUNT(*) FROM mrc_orders
UNION ALL SELECT 'MRC_ORDER_ITEMS', COUNT(*) FROM mrc_order_items
UNION ALL SELECT 'MRC_PAYMENTS', COUNT(*) FROM mrc_payments
UNION ALL SELECT 'MRC_NOTIFICATIONS', COUNT(*) FROM mrc_notifications;
