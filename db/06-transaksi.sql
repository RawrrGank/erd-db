-- 06 Proses bisnis sebagai transaksi (Lab sesi 23)
-- Satu proses bisnis aplikasi group berisi minimal 2 perintah DML.
-- Tidak dipanggil 00-run-all.sql. Jalankan dengan F5 setelah 00-run-all.sql.
--
-- Proses bisnis: checkout di POS (PRD 5.7) dengan aturan stok PRD bagian 6.
-- Setiap skenario adalah satu transaksi database: order, item, pembayaran, update stok, dan riwayat stok
-- disimpan bersama, atau dibatalkan bersama sehingga stok, order, dan pembayaran tidak pernah selisih.
-- Update stok memakai bentuk atomik dari PRD bagian 9: SET stock = stock - :qty WHERE stock >= :qty.

WHENEVER SQLERROR CONTINUE

-- =========================================================
-- Skenario A: checkout tunai berhasil -> COMMIT (POS-03)
-- Kasir Andi (Warung Kopi SIM) menjual 2 Americano @15.000 tunai, uang diterima 50.000.
-- =========================================================

-- Sebelum
SELECT sku, name, stock FROM mrc_products WHERE sku = 'KOPI-SIM-02';
SELECT COUNT(*) AS jumlah_order FROM mrc_orders WHERE order_no = 'ORD-SIM-0101';

INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, paid_at)
  VALUES ('ORD-SIM-0101', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PAID', 30000, 0, 30000, 'Es, tanpa gula', SYSTIMESTAMP);

INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  SELECT o.order_id, p.product_id, p.name, p.price, 2, p.price * 2
  FROM mrc_orders o
  JOIN mrc_products p ON p.merchant_id = o.merchant_id AND p.sku = 'KOPI-SIM-02'
  WHERE o.order_no = 'ORD-SIM-0101';

INSERT INTO mrc_payments (order_id, method, amount, reference_no, status, cash_received, change_amount, paid_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0101'),
    'CASH', 30000, 'PAY-SIM-0101', 'SUCCESS', 50000, 20000, SYSTIMESTAMP);

-- Catat riwayat dari stok saat ini, lalu kurangi stok secara atomik
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after)
  SELECT p.product_id,
         (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0101'),
         (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
         'SALE', -2, p.stock, p.stock - 2
  FROM mrc_products p
  WHERE p.sku = 'KOPI-SIM-02';

UPDATE mrc_products SET stock = stock - 2, updated_at = SYSTIMESTAMP
  WHERE sku = 'KOPI-SIM-02' AND stock >= 2;

COMMIT;

-- Sesudah: stok Americano 41 -> 39, order dan pembayaran tersimpan
SELECT sku, name, stock FROM mrc_products WHERE sku = 'KOPI-SIM-02';
SELECT o.order_no, o.status, o.total, p.method, p.status AS status_bayar, p.cash_received, p.change_amount
FROM mrc_orders o JOIN mrc_payments p ON p.order_id = o.order_id
WHERE o.order_no = 'ORD-SIM-0101';
SELECT movement_type, qty, stock_before, stock_after FROM mrc_stock_movements
WHERE order_id = (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0101');

-- =========================================================
-- Skenario B: checkout QRIS dinamis -> stok dipesan -> callback sukses -> lunas (POS-04, QR-03, QR-05)
-- Dua transaksi terpisah, sama seperti di aplikasi: checkout di POS, lalu webhook dari simulator pembayaran.
-- =========================================================

-- B1. Checkout: order PENDING berlaku 15 menit, QR dinamis dibuat, stok dipesan (RESERVE)
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, expired_at)
  VALUES ('ORD-SIM-0102', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'POS', 'PENDING', 85000, 0, 85000, SYSTIMESTAMP + INTERVAL '15' MINUTE);

INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  SELECT o.order_id, p.product_id, p.name, p.price, 1, p.price
  FROM mrc_orders o
  JOIN mrc_products p ON p.merchant_id = o.merchant_id AND p.sku = 'KUE-SIM-01'
  WHERE o.order_no = 'ORD-SIM-0102';

-- Payload disederhanakan untuk demo; backend membangun TLV lengkap dan menghitung CRC16
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0102'),
    'QRIS', 85000, 'PAY-SIM-0102', '000201010212' || 'SIM-DEMO-ORD-SIM-0102-85000' || '6304' || 'ABCD', 'PENDING');

INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after)
  SELECT p.product_id,
         (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0102'),
         (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
         'RESERVE', -1, p.stock, p.stock - 1
  FROM mrc_products p
  WHERE p.sku = 'KUE-SIM-01';

UPDATE mrc_products SET stock = stock - 1, updated_at = SYSTIMESTAMP
  WHERE sku = 'KUE-SIM-01' AND stock >= 1;

COMMIT;

-- B2. Webhook valid: pembayaran SUCCESS dan order PAID; stok yang dipesan menjadi final tanpa gerakan baru.
--     Filter status = 'PENDING' membuat callback ganda tidak memproses ulang (idempoten).
UPDATE mrc_payments
  SET status = 'SUCCESS', paid_at = SYSTIMESTAMP,
      raw_callback = '{"reference_no":"PAY-SIM-0102","status":"SUCCESS","amount":85000,"issuer":"SIM-WALLET"}'
  WHERE reference_no = 'PAY-SIM-0102' AND status = 'PENDING';

UPDATE mrc_orders SET status = 'PAID', paid_at = SYSTIMESTAMP
  WHERE order_no = 'ORD-SIM-0102' AND status = 'PENDING';

COMMIT;

-- Sesudah: stok Nastar 13 -> 12, order PAID, satu pembayaran SUCCESS
SELECT sku, name, stock FROM mrc_products WHERE sku = 'KUE-SIM-01';
SELECT o.order_no, o.status, p.reference_no, p.status AS status_bayar
FROM mrc_orders o JOIN mrc_payments p ON p.order_id = o.order_id
WHERE o.order_no = 'ORD-SIM-0102';

-- =========================================================
-- Skenario C: perintah UPDATE stok sengaja ditolak constraint -> ROLLBACK -> data kembali
-- Pembeli minta 5 Roti Bakar Cokelat padahal stok tinggal 3. Tanpa filter "stock >= 5"
-- agar CHECK ck_mrc_products_stock yang menolak dan perintah sebelumnya ikut dibatalkan.
-- =========================================================

INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, paid_at)
  VALUES ('ORD-SIM-0103', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PAID', 100000, 0, 100000, SYSTIMESTAMP);

INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  SELECT o.order_id, p.product_id, p.name, p.price, 5, p.price * 5
  FROM mrc_orders o
  JOIN mrc_products p ON p.merchant_id = o.merchant_id AND p.sku = 'MKN-SIM-01'
  WHERE o.order_no = 'ORD-SIM-0103';

INSERT INTO mrc_payments (order_id, method, amount, reference_no, status, cash_received, change_amount, paid_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0103'),
    'CASH', 100000, 'PAY-SIM-0103', 'SUCCESS', 100000, 0, SYSTIMESTAMP);

UPDATE mrc_products SET stock = stock - 5
  WHERE sku = 'MKN-SIM-01';   -- expected ORA-02290 (ck_mrc_products_stock): stok 3 - 5 = -2

ROLLBACK;

-- Bukti data kembali: order ORD-SIM-0103 dan pembayarannya tidak ada, stok Roti Bakar tetap 3
SELECT COUNT(*) AS jumlah_order FROM mrc_orders WHERE order_no = 'ORD-SIM-0103';
SELECT COUNT(*) AS jumlah_pembayaran FROM mrc_payments WHERE reference_no = 'PAY-SIM-0103';
SELECT sku, name, stock FROM mrc_products WHERE sku = 'MKN-SIM-01';
SELECT COUNT(*) AS baris_bermasalah FROM mrc_cek_validasi;
