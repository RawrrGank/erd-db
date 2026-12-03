-- 04 Test data untuk optimasi (Lab sesi 23)
-- Tabel transaksi utama group minimal 5.000 baris (disarankan 50.000) dengan penanda UJI.
-- PENTING: sebar ke banyak parent test (±500 akun/pembeli/kurir untuk test). Hasil test contoh: 6.000 baris di 10 parent
-- membuat optimizer tetap memilih full scan sehingga index tidak terpakai; 50.000 baris di 500 parent -> INDEX RANGE SCAN.
-- Pakai parent test terpisah (kode UJI) supaya laporan data SIM tidak berubah. Semua constraint tetap berlaku.
--
-- Tabel transaksi utama: MRC_ORDERS (50.000 baris di 500 merchant UJI), lengkap dengan MRC_ORDER_ITEMS dan MRC_PAYMENTS.
-- Pengajuan UJI juga diberi berkas wajib dan jejak status supaya MRC_CEK_VALIDASI tetap 0 baris.
-- Penanda UJI: email *.uji@example.com, REG-UJI-, MRC-UJI-, ORD-UJI-, PAY-UJI-. Rentang waktu order UJI: 2025-01-01 s.d. 2026-03-31.
-- Produk UJI memakai stok besar tanpa riwayat stok (riwayat stok tidak diuji di sini).
-- Payload QRIS UJI hanya mengikuti bentuk EMVCo (diawali 000201, diakhiri 6304 + 4 heksadesimal); CRC-nya tidak dihitung.

-- 1. Parent test: 500 pemilik -> 500 pengajuan APPROVED -> 500 merchant + QRIS statis, masing-masing satu produk
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, created_at, updated_at)
SELECT 'Pemilik UJI ' || LPAD(LEVEL, 4, '0'),
       'pemilik' || LPAD(LEVEL, 4, '0') || '.uji@example.com',
       '0899' || LPAD(LEVEL, 8, '0'),
       'HASH-SIMULASI-BUKAN-PASSWORD',
       'OWNER',
       1,
       TIMESTAMP '2024-11-30 08:00:00',
       TIMESTAMP '2024-11-30 08:00:00'
FROM dual CONNECT BY LEVEL <= 500;

INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by,
    submitted_at, decided_at, created_at, updated_at)
SELECT 'REG-UJI-' || SUBSTR(u.email, 8, 4),
       u.user_id,
       u.name,
       'ENC-UJI-NIK-' || SUBSTR(u.email, 8, 4),
       LOWER(RAWTOHEX(STANDARD_HASH('9' || LPAD(SUBSTR(u.email, 8, 4), 15, '0'), 'SHA256'))),
       'Jl. Uji No. ' || TO_NUMBER(SUBSTR(u.email, 8, 4)),
       'Usaha UJI ' || SUBSTR(u.email, 8, 4),
       'Kafe dan Minuman',
       '5814',
       'Jl. Uji No. ' || TO_NUMBER(SUBSTR(u.email, 8, 4)) || 'A',
       CASE MOD(TO_NUMBER(SUBSTR(u.email, 8, 4)), 4)
         WHEN 0 THEN 'Jakarta' WHEN 1 THEN 'Bandung' WHEN 2 THEN 'Surabaya' ELSE 'Medan' END,
       10000000,
       'ENC-UJI-REK-' || SUBSTR(u.email, 8, 4),
       u.name,
       'APPROVED',
       v.user_id,
       v.user_id,
       TIMESTAMP '2024-12-01 09:00:00',
       TIMESTAMP '2024-12-02 09:00:00',
       TIMESTAMP '2024-12-01 08:00:00',
       TIMESTAMP '2024-12-02 09:00:00'
FROM mrc_users u
CROSS JOIN (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com') v
WHERE u.email LIKE 'pemilik%.uji@example.com';

-- Berkas wajib, semuanya sudah divalidasi verifikator
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, created_at)
SELECT a.application_id,
       d.doc_type,
       'uji/applications/' || a.application_no || '/' || LOWER(d.doc_type) || '-v1.' || d.ext,
       d.mime_type,
       500000,
       1,
       'VALID',
       TIMESTAMP '2024-12-01 08:30:00'
FROM mrc_merchant_applications a
CROSS JOIN (
  SELECT 'KTP' AS doc_type, 'image/jpeg' AS mime_type, 'jpg' AS ext FROM dual
  UNION ALL SELECT 'SELFIE_KTP', 'image/jpeg', 'jpg' FROM dual
  UNION ALL SELECT 'NIB', 'application/pdf', 'pdf' FROM dual
  UNION ALL SELECT 'STORE_FRONT', 'image/jpeg', 'jpg' FROM dual
) d
WHERE a.application_no LIKE 'REG-UJI-%';

-- Jejak status DRAFT -> SUBMITTED -> IN_REVIEW -> APPROVED
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
SELECT a.application_id, t.from_status, t.to_status,
       CASE WHEN t.urutan = 1 THEN a.user_id ELSE a.reviewed_by END,
       'Data uji', t.created_at
FROM mrc_merchant_applications a
CROSS JOIN (
  SELECT 1 AS urutan, 'DRAFT' AS from_status, 'SUBMITTED' AS to_status, TIMESTAMP '2024-12-01 09:00:00' AS created_at FROM dual
  UNION ALL SELECT 2, 'SUBMITTED', 'IN_REVIEW', TIMESTAMP '2024-12-02 08:30:00' FROM dual
  UNION ALL SELECT 3, 'IN_REVIEW', 'APPROVED', TIMESTAMP '2024-12-02 09:00:00' FROM dual
) t
WHERE a.application_no LIKE 'REG-UJI-%';

INSERT INTO mrc_merchants (application_id, owner_user_id, mid, nmid, name, slug, city, mcc, activated_at)
SELECT a.application_id,
       a.user_id,
       'MRC-UJI-' || SUBSTR(a.application_no, 9),
       'ID9' || LPAD(SUBSTR(a.application_no, 9), 12, '0'),
       a.business_name,
       'usaha-uji-' || SUBSTR(a.application_no, 9),
       a.city,
       a.mcc,
       a.decided_at
FROM mrc_merchant_applications a
WHERE a.application_no LIKE 'REG-UJI-%';

INSERT INTO mrc_merchant_qris (merchant_id, qris_type, payload, created_at)
SELECT m.merchant_id, 'STATIC', '000201010211' || 'SIM-UJI-' || m.mid || '6304' || '0000', m.activated_at
FROM mrc_merchants m
WHERE m.mid LIKE 'MRC-UJI-%';

UPDATE mrc_users u
  SET merchant_id = (SELECT m.merchant_id FROM mrc_merchants m WHERE m.owner_user_id = u.user_id)
  WHERE u.email LIKE 'pemilik%.uji@example.com';

INSERT INTO mrc_products (merchant_id, sku, name, price, stock, low_stock_threshold, created_at, updated_at)
SELECT m.merchant_id,
       'UJI-PRD-01',
       'Produk UJI ' || SUBSTR(m.mid, 9),
       10000 + MOD(TO_NUMBER(SUBSTR(m.mid, 9)), 10) * 5000,
       1000000,
       10,
       m.activated_at,
       m.activated_at
FROM mrc_merchants m
WHERE m.mid LIKE 'MRC-UJI-%';

-- 2. Baris test di tabel transaksi utama
-- Status dan diskon diambil dari TRUNC(lvl / 500) agar bervariasi di dalam satu merchant
-- (MOD(lvl, 500) menentukan merchant, jadi MOD(lvl, 20) akan selalu sama untuk merchant yang sama).
-- Metode bayar: EXPIRED dan CANCELLED selalu QRIS; selain itu MOD(lvl, 3) = 0 tunai, sisanya QRIS.
-- Order QRIS punya expired_at = created_at + 15 menit; order tunai expired_at kosong.
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total,
    cancel_reason, paid_at, expired_at, created_at)
SELECT 'ORD-UJI-' || LPAD(s.lvl, 6, '0'),
       s.merchant_id,
       s.owner_user_id,
       'POS',
       s.status,
       s.subtotal,
       s.discount,
       s.subtotal - s.discount,
       CASE WHEN s.status IN ('CANCELLED', 'REFUNDED') THEN 'Data uji pembatalan' END,
       CASE WHEN s.status IN ('PAID', 'REFUNDED') THEN s.created_at + INTERVAL '2' MINUTE END,
       CASE WHEN s.status IN ('EXPIRED', 'CANCELLED') OR MOD(s.lvl, 3) <> 0
            THEN s.created_at + INTERVAL '15' MINUTE END,
       s.created_at
FROM (
  SELECT n.lvl,
         m.merchant_id,
         m.owner_user_id,
         p.price * (MOD(n.lvl, 3) + 1) AS subtotal,
         CASE WHEN MOD(TRUNC(n.lvl / 500), 10) = 0 THEN p.price * (MOD(n.lvl, 3) + 1) / 10 ELSE 0 END AS discount,
         CASE MOD(TRUNC(n.lvl / 500), 20)
           WHEN 0 THEN 'EXPIRED' WHEN 1 THEN 'CANCELLED' WHEN 2 THEN 'REFUNDED' WHEN 3 THEN 'REFUNDED'
           ELSE 'PAID' END AS status,
         TIMESTAMP '2025-01-01 08:00:00'
           + NUMTODSINTERVAL(MOD(n.lvl * 37, 455), 'DAY')
           + NUMTODSINTERVAL(MOD(n.lvl, 600), 'MINUTE') AS created_at
  FROM (SELECT LEVEL AS lvl FROM dual CONNECT BY LEVEL <= 50000) n
  JOIN mrc_merchants m ON m.mid = 'MRC-UJI-' || LPAD(MOD(n.lvl, 500) + 1, 4, '0')
  JOIN mrc_products p ON p.merchant_id = m.merchant_id
) s;

INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
SELECT o.order_id, p.product_id, p.name, p.price, o.subtotal / p.price, o.subtotal
FROM mrc_orders o
JOIN mrc_products p ON p.merchant_id = o.merchant_id
WHERE o.order_no LIKE 'ORD-UJI-%';

-- Satu pembayaran per order: PAID dan REFUNDED -> SUCCESS; EXPIRED dan CANCELLED -> QRIS yang EXPIRED
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status,
    cash_received, change_amount, paid_at, created_at)
SELECT o.order_id,
       x.method,
       o.total,
       'PAY-UJI-' || SUBSTR(o.order_no, 9),
       CASE WHEN x.method = 'QRIS' THEN '000201010212' || 'SIM-UJI-' || o.order_no || '6304' || '0000' END,
       CASE WHEN o.status IN ('PAID', 'REFUNDED') THEN 'SUCCESS' ELSE 'EXPIRED' END,
       CASE WHEN x.method = 'CASH' THEN CEIL(o.total / 50000) * 50000 END,
       CASE WHEN x.method = 'CASH' THEN CEIL(o.total / 50000) * 50000 - o.total END,
       o.paid_at,
       o.created_at
FROM mrc_orders o
CROSS APPLY (
  SELECT CASE WHEN o.expired_at IS NULL THEN 'CASH' ELSE 'QRIS' END AS method FROM dual
) x
WHERE o.order_no LIKE 'ORD-UJI-%';

COMMIT;

-- 3. Statistik
BEGIN
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_USERS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_MERCHANT_APPLICATIONS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_MERCHANTS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_PRODUCTS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_ORDERS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_ORDER_ITEMS');
  DBMS_STATS.GATHER_TABLE_STATS(USER, 'MRC_PAYMENTS');
END;
/

SELECT 'MRC_ORDERS' AS tabel, COUNT(*) AS baris_uji FROM mrc_orders WHERE order_no LIKE 'ORD-UJI-%'
UNION ALL SELECT 'MRC_ORDER_ITEMS', COUNT(*) FROM mrc_order_items i
  JOIN mrc_orders o ON o.order_id = i.order_id WHERE o.order_no LIKE 'ORD-UJI-%'
UNION ALL SELECT 'MRC_PAYMENTS', COUNT(*) FROM mrc_payments WHERE reference_no LIKE 'PAY-UJI-%';
