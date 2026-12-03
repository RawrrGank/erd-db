-- 05 View laporan untuk dashboard dan backend (Lab sesi 23)
-- Nama view WAJIB persis: <awalan>_lap_ringkasan, <awalan>_lap_tanpa_pasangan, <awalan>_cek_validasi, <awalan>_query_utama.
-- Tambahan: mrc_lap_produk_bulanan untuk penjualan per produk per bulan (POS-08, laporan dashboard web).
-- Omzet hanya menghitung order PAID dengan pembayaran SUCCESS; EXPIRED, CANCELLED, REFUNDED, PENDING dikecualikan.
-- Laporan dashboard memfilter data UJI (merchant MRC-UJI-*) supaya hasil SIM tidak berubah.

-- 1. Laporan ringkasan untuk dashboard: omzet per merchant per tanggal per metode bayar (POS-08)
CREATE OR REPLACE VIEW mrc_lap_ringkasan AS
SELECT m.mid,
       m.name            AS merchant,
       TRUNC(o.paid_at)  AS tanggal,
       p.method          AS metode_bayar,
       COUNT(*)          AS jumlah_transaksi,
       SUM(o.subtotal)   AS penjualan_kotor,
       SUM(o.discount)   AS total_diskon,
       SUM(o.total)      AS omzet
FROM mrc_orders o
JOIN mrc_payments p  ON p.order_id = o.order_id AND p.status = 'SUCCESS'
JOIN mrc_merchants m ON m.merchant_id = o.merchant_id
WHERE o.status = 'PAID'
  AND m.mid NOT LIKE 'MRC-UJI-%'
GROUP BY m.mid, m.name, TRUNC(o.paid_at), p.method;

-- 1b. Penjualan per produk per bulan (nama dan harga dari snapshot order_items, sebelum diskon order)
CREATE OR REPLACE VIEW mrc_lap_produk_bulanan AS
SELECT m.mid,
       m.name                        AS merchant,
       TO_CHAR(o.paid_at, 'YYYY-MM') AS bulan,
       i.product_id,
       i.product_name,
       COUNT(DISTINCT o.order_id)    AS jumlah_order,
       SUM(i.qty)                    AS qty_terjual,
       SUM(i.line_total)             AS penjualan_kotor
FROM mrc_order_items i
JOIN mrc_orders o    ON o.order_id = i.order_id
JOIN mrc_merchants m ON m.merchant_id = o.merchant_id
WHERE o.status = 'PAID'
  AND m.mid NOT LIKE 'MRC-UJI-%'
GROUP BY m.mid, m.name, TO_CHAR(o.paid_at, 'YYYY-MM'), i.product_id, i.product_name;

-- 2. Data tanpa pasangan (data SIM saja)
CREATE OR REPLACE VIEW mrc_lap_tanpa_pasangan AS
SELECT 'MERCHANT_TANPA_ORDER' AS jenis, m.name AS nama, m.mid AS kode,
       'Merchant aktif belum punya transaksi' AS keterangan
FROM mrc_merchants m
LEFT JOIN mrc_orders o ON o.merchant_id = m.merchant_id
WHERE o.order_id IS NULL
  AND m.mid NOT LIKE 'MRC-UJI-%'
UNION ALL
SELECT 'MERCHANT_TANPA_KASIR', m.name, m.mid,
       'Merchant belum menambah akun kasir'
FROM mrc_merchants m
LEFT JOIN mrc_users u ON u.merchant_id = m.merchant_id AND u.role = 'CASHIER'
WHERE u.user_id IS NULL
  AND m.mid NOT LIKE 'MRC-UJI-%'
UNION ALL
SELECT 'KATEGORI_TANPA_PRODUK', m.name, c.name,
       'Kategori belum dipakai produk mana pun'
FROM mrc_categories c
JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
LEFT JOIN mrc_products p ON p.category_id = c.category_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'PRODUK_BELUM_TERJUAL', m.name, p.sku,
       'Produk belum pernah masuk order'
FROM mrc_products p
JOIN mrc_merchants m ON m.merchant_id = p.merchant_id
LEFT JOIN mrc_order_items i ON i.product_id = p.product_id
WHERE i.order_item_id IS NULL
  AND m.mid NOT LIKE 'MRC-UJI-%'
UNION ALL
SELECT 'PRODUK_TANPA_FOTO', m.name, p.sku,
       'Produk aktif belum punya foto'
FROM mrc_products p
JOIN mrc_merchants m ON m.merchant_id = p.merchant_id
LEFT JOIN mrc_product_images img ON img.product_id = p.product_id
WHERE img.image_id IS NULL
  AND p.is_active = 1
  AND m.mid NOT LIKE 'MRC-UJI-%'
UNION ALL
SELECT 'PENGAJUAN_TANPA_BERKAS', a.owner_name, a.application_no,
       'Pengajuan ' || a.status || ' belum mengunggah berkas'
FROM mrc_merchant_applications a
LEFT JOIN mrc_application_documents d ON d.application_id = a.application_id
WHERE d.document_id IS NULL
  AND a.application_no NOT LIKE 'REG-UJI-%';

-- 3. Validasi aturan bisnis lintas baris dan lintas tabel yang tidak bisa dijaga CHECK.
--    Data sehat = 0 baris (termasuk data UJI).
CREATE OR REPLACE VIEW mrc_cek_validasi AS
-- Order PAID/REFUNDED wajib punya satu pembayaran SUCCESS; order lain tidak boleh punya
SELECT 'STATUS_ORDER_VS_PEMBAYARAN' AS aturan, o.order_no AS kode,
       'Order ' || o.status || ', pembayaran SUCCESS ' || COUNT(p.payment_id) AS keterangan
FROM mrc_orders o
LEFT JOIN mrc_payments p ON p.order_id = o.order_id AND p.status = 'SUCCESS'
GROUP BY o.order_no, o.status
HAVING (o.status IN ('PAID', 'REFUNDED') AND COUNT(p.payment_id) <> 1)
    OR (o.status IN ('PENDING', 'EXPIRED', 'CANCELLED') AND COUNT(p.payment_id) > 0)
UNION ALL
-- Order dengan item: subtotal = jumlah line_total
SELECT 'SUBTOTAL_VS_ITEM', o.order_no,
       'Subtotal ' || o.subtotal || ' <> jumlah item ' || i.jumlah
FROM mrc_orders o
JOIN (SELECT order_id, SUM(line_total) AS jumlah FROM mrc_order_items GROUP BY order_id) i
  ON i.order_id = o.order_id
WHERE o.subtotal <> i.jumlah
UNION ALL
-- Order tanpa item hanya boleh berasal dari pembayaran ke QRIS statis merchant (QR-07)
SELECT 'ORDER_TANPA_ITEM_BUKAN_QRIS_STATIS', o.order_no,
       'Order tanpa item tetapi bukan pembayaran QRIS statis yang berhasil'
FROM mrc_orders o
WHERE NOT EXISTS (SELECT 1 FROM mrc_order_items i WHERE i.order_id = o.order_id)
  AND NOT EXISTS (
    SELECT 1
    FROM mrc_payments p
    JOIN mrc_merchant_qris q ON q.merchant_id = o.merchant_id AND q.payload = p.qris_payload
    WHERE p.order_id = o.order_id AND p.status = 'SUCCESS')
UNION ALL
SELECT 'NOMINAL_BAYAR_VS_TOTAL', o.order_no,
       'Pembayaran ' || p.reference_no || ' sebesar ' || p.amount || ' <> total ' || o.total
FROM mrc_orders o
JOIN mrc_payments p ON p.order_id = o.order_id
WHERE p.amount <> o.total
UNION ALL
-- QRIS dinamis (order dengan item) berlaku tepat 15 menit; order tunai dan QRIS statis tanpa batas waktu
SELECT 'BATAS_WAKTU_QRIS', o.order_no,
       'expired_at tidak sesuai metode bayar'
FROM mrc_orders o
WHERE (EXISTS (SELECT 1 FROM mrc_payments p WHERE p.order_id = o.order_id AND p.method = 'QRIS')
       AND EXISTS (SELECT 1 FROM mrc_order_items i WHERE i.order_id = o.order_id)
       AND (o.expired_at IS NULL OR o.expired_at <> o.created_at + INTERVAL '15' MINUTE))
   OR (EXISTS (SELECT 1 FROM mrc_payments p WHERE p.order_id = o.order_id AND p.method = 'CASH')
       AND o.expired_at IS NOT NULL)
UNION ALL
SELECT 'PRODUK_BEDA_MERCHANT', o.order_no,
       'Produk ' || pr.sku || ' bukan milik merchant order'
FROM mrc_order_items i
JOIN mrc_orders o    ON o.order_id = i.order_id
JOIN mrc_products pr ON pr.product_id = i.product_id
WHERE pr.merchant_id <> o.merchant_id
UNION ALL
SELECT 'KASIR_BEDA_MERCHANT', o.order_no,
       'Pencatat ' || u.email || ' bukan pemilik/kasir merchant order'
FROM mrc_orders o
JOIN mrc_users u ON u.user_id = o.cashier_id
WHERE u.role NOT IN ('OWNER', 'CASHIER') OR u.merchant_id IS NULL OR u.merchant_id <> o.merchant_id
UNION ALL
-- Stok produk = stock_after terakhir di riwayat stok (PRD-05)
SELECT 'STOK_VS_RIWAYAT', pr.sku,
       'Stok ' || pr.stock || ' <> stock_after terakhir ' || s.stock_after
FROM mrc_products pr
JOIN (SELECT product_id, stock_after,
             ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY created_at DESC, movement_id DESC) AS urutan
      FROM mrc_stock_movements) s
  ON s.product_id = pr.product_id AND s.urutan = 1
WHERE pr.stock <> s.stock_after
UNION ALL
-- Setiap gerakan stok dimulai dari stok akhir gerakan sebelumnya
SELECT 'RIWAYAT_STOK_TIDAK_BERANTAI', pr.sku,
       'stock_before ' || s.stock_before || ' <> stock_after sebelumnya ' || s.sebelumnya
FROM (SELECT product_id, stock_before,
             LAG(stock_after) OVER (PARTITION BY product_id ORDER BY created_at, movement_id) AS sebelumnya
      FROM mrc_stock_movements) s
JOIN mrc_products pr ON pr.product_id = s.product_id
WHERE s.sebelumnya IS NOT NULL AND s.stock_before <> s.sebelumnya
UNION ALL
-- Produk tanpa stok (jasa) tidak boleh punya riwayat stok
SELECT 'RIWAYAT_STOK_PRODUK_TANPA_STOK', pr.sku,
       'Produk track_stock = 0 punya riwayat stok'
FROM mrc_products pr
WHERE pr.track_stock = 0
  AND EXISTS (SELECT 1 FROM mrc_stock_movements s WHERE s.product_id = pr.product_id)
UNION ALL
SELECT 'MERCHANT_TANPA_PERSETUJUAN', m.mid,
       'Pengajuan ' || a.application_no || ' berstatus ' || a.status
FROM mrc_merchants m
JOIN mrc_merchant_applications a ON a.application_id = m.application_id
WHERE a.status <> 'APPROVED' OR a.user_id <> m.owner_user_id
UNION ALL
-- Aktivasi atomik: merchant aktif selalu punya QRIS statis (REV-06)
SELECT 'MERCHANT_TANPA_QRIS', m.mid,
       'Merchant belum punya QRIS statis'
FROM mrc_merchants m
WHERE NOT EXISTS (SELECT 1 FROM mrc_merchant_qris q WHERE q.merchant_id = m.merchant_id AND q.qris_type = 'STATIC')
UNION ALL
SELECT 'PEMILIK_BEDA_MERCHANT', m.mid,
       'Akun pemilik ' || u.email || ' tidak tertaut ke merchant ini'
FROM mrc_merchants m
JOIN mrc_users u ON u.user_id = m.owner_user_id
WHERE u.role <> 'OWNER' OR u.merchant_id IS NULL OR u.merchant_id <> m.merchant_id
UNION ALL
-- Status pengajuan = status tujuan pada jejak audit terakhir
SELECT 'STATUS_PENGAJUAN_VS_LOG', a.application_no,
       'Status ' || a.status || ', log terakhir ' || NVL(l.to_status, 'TIDAK ADA')
FROM mrc_merchant_applications a
LEFT JOIN (SELECT application_id, to_status,
                  ROW_NUMBER() OVER (PARTITION BY application_id ORDER BY created_at DESC, log_id DESC) AS urutan
           FROM mrc_application_status_logs) l
  ON l.application_id = a.application_id AND l.urutan = 1
WHERE (l.to_status IS NULL AND a.status <> 'DRAFT')
   OR (l.to_status IS NOT NULL AND l.to_status <> a.status)
UNION ALL
-- Pengajuan yang sudah dikirim wajib punya berkas KTP, SELFIE_KTP, NIB, STORE_FRONT (ONB-03)
SELECT 'BERKAS_WAJIB_KURANG', a.application_no,
       'Berkas ' || w.doc_type || ' belum diunggah'
FROM mrc_merchant_applications a
CROSS JOIN (
  SELECT 'KTP' AS doc_type FROM dual
  UNION ALL SELECT 'SELFIE_KTP' FROM dual
  UNION ALL SELECT 'NIB' FROM dual
  UNION ALL SELECT 'STORE_FRONT' FROM dual
) w
WHERE a.status <> 'DRAFT'
  AND NOT EXISTS (SELECT 1 FROM mrc_application_documents d
                  WHERE d.application_id = a.application_id AND d.doc_type = w.doc_type)
UNION ALL
-- Keputusan akhir hanya setelah setiap berkas versi terakhir diperiksa (REV-04);
-- pengajuan yang disetujui tidak boleh menyisakan berkas INVALID
SELECT 'KEPUTUSAN_DENGAN_BERKAS_BELUM_SAH', a.application_no,
       'Berkas ' || d.doc_type || ' v' || d.version || ' berstatus ' || d.review_status
FROM mrc_merchant_applications a
JOIN (SELECT application_id, doc_type, version, review_status,
             ROW_NUMBER() OVER (PARTITION BY application_id, doc_type ORDER BY version DESC) AS urutan
      FROM mrc_application_documents) d
  ON d.application_id = a.application_id AND d.urutan = 1
WHERE (a.status IN ('APPROVED', 'REJECTED') AND d.review_status = 'PENDING')
   OR (a.status = 'APPROVED' AND d.review_status = 'INVALID');

-- 4. Query utama aplikasi: riwayat transaksi satu merchant dalam satu bulan (POS-07, layar kasir dan dashboard pemilik).
-- merchant_id = 1 adalah MRC-SIM-0001 (Warung Kopi SIM); di backend menjadi :merchant_id, :dari, :sampai.
-- Pembayaran yang ditampilkan: yang SUCCESS bila ada, selain itu percobaan terakhir.
CREATE OR REPLACE VIEW mrc_query_utama AS
SELECT o.order_id,
       o.order_no,
       o.created_at,
       o.status,
       o.total,
       p.method AS metode_bayar,
       p.status AS status_bayar
FROM mrc_orders o
OUTER APPLY (
  SELECT pp.method, pp.status
  FROM mrc_payments pp
  WHERE pp.order_id = o.order_id
  ORDER BY CASE WHEN pp.status = 'SUCCESS' THEN 0 ELSE 1 END, pp.created_at DESC, pp.payment_id DESC
  FETCH FIRST 1 ROW ONLY
) p
WHERE o.merchant_id = 1
  AND o.created_at >= TIMESTAMP '2026-11-01 00:00:00'
  AND o.created_at <  TIMESTAMP '2026-12-01 00:00:00';

-- Tampilkan hasilnya
SELECT * FROM mrc_lap_ringkasan ORDER BY mid, tanggal, metode_bayar;
SELECT * FROM mrc_lap_produk_bulanan ORDER BY mid, bulan, qty_terjual DESC;
SELECT * FROM mrc_lap_tanpa_pasangan ORDER BY jenis, kode;
SELECT COUNT(*) AS baris_bermasalah FROM mrc_cek_validasi;
SELECT * FROM mrc_query_utama ORDER BY created_at;
