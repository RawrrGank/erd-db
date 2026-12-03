-- 03 Test invalid input (Lab sesi 22)
-- Minimal 3 perintah yang HARUS ditolak database. Tulis kode ORA dan nama constraint yang seharusnya muncul.
-- Tidak dipanggil 00-run-all.sql. Jalankan terpisah dengan F5 setelah 00-run-all.sql.
-- Setiap perintah memakai data dari 02-seed.sql dan sengaja melanggar tepat satu constraint,
-- sehingga constraint yang muncul di pesan error pasti yang dimaksud. ID kebutuhan merujuk ke PRD bagian 5.

WHENEVER SQLERROR CONTINUE

-- =========================================================
-- A. Akun dan pengajuan merchant
-- =========================================================

-- 1. Email akun tidak boleh dipakai dua kali (AUTH-01). Expected: ORA-00001 (uq_mrc_users_email)
INSERT INTO mrc_users (name, email, phone, password_hash, role)
  VALUES ('Admin Ganda SIM', 'superadmin.sim@example.com', '081299999999', 'HASH-SIMULASI-BUKAN-PASSWORD', 'SUPER_ADMIN');

-- 2. Role hanya OWNER, CASHIER, VERIFIER, SUPER_ADMIN; nama role lama ditolak. Expected: ORA-02290 (ck_mrc_users_role)
UPDATE mrc_users SET role = 'KASIR'
  WHERE email = 'kasir1.sim@example.com';

-- 3. Kasir wajib terikat ke satu merchant (AUTH-05). Expected: ORA-02290 (ck_mrc_users_merchant)
UPDATE mrc_users SET merchant_id = NULL
  WHERE email = 'kasir1.sim@example.com';

-- 4. Draft yang belum lengkap tidak boleh dikirim (ONB-04). Expected: ORA-02290 (ck_mrc_merchant_applications_complete)
UPDATE mrc_merchant_applications SET status = 'SUBMITTED', submitted_at = SYSTIMESTAMP
  WHERE application_no = 'REG-SIM-0008';

-- 5. Satu NIK hanya boleh punya satu pengajuan berjalan (ONB-07). Expected: ORA-00001 (uq_mrc_merchant_applications_nik_aktif)
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_hash)
  VALUES ('REG-SIM-9001', (SELECT user_id FROM mrc_users WHERE email = 'pemilik9.sim@example.com'), 'Maya Calon SIM',
    (SELECT nik_hash FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'));

-- 6. Pengajuan yang direview wajib terkunci ke satu verifikator (REV-02). Expected: ORA-02290 (ck_mrc_merchant_applications_lock)
UPDATE mrc_merchant_applications SET status = 'IN_REVIEW'
  WHERE application_no = 'REG-SIM-0004';

-- 7. Verifikator tidak boleh menolak tanpa alasan (REV-05). Expected: ORA-02290 (ck_mrc_merchant_applications_decision)
UPDATE mrc_merchant_applications
  SET status = 'REJECTED',
      reviewed_by = (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'),
      decided_at = SYSTIMESTAMP
  WHERE application_no = 'REG-SIM-0004';

-- 8. Berkas maksimal 5 MB (ONB-03). Expected: ORA-02290 (ck_mrc_application_documents_size)
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'),
    'PRODUCT_PHOTO', 'sim/applications/REG-SIM-0004/product-photo-v1.jpg', 'image/jpeg', 6000000);

-- 9. Satu jenis berkas tidak boleh punya dua baris dengan versi sama; revisi wajib menaikkan versi.
--    Expected: ORA-00001 (uq_mrc_application_documents_version)
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'),
    'KTP', 'sim/applications/REG-SIM-0001/ktp-ganda.jpg', 'image/jpeg', 800000, 1);

-- 10. Jejak audit hanya boleh mencatat transisi state machine (PRD bagian 6): DRAFT tidak bisa langsung APPROVED.
--     Expected: ORA-02290 (ck_mrc_application_status_logs_transition)
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'),
    'DRAFT', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'));

-- =========================================================
-- B. Merchant dan QRIS
-- =========================================================

-- 11. NMID berformat ID + 13 digit (QR-01). Expected: ORA-02290 (ck_mrc_merchants_nmid)
UPDATE mrc_merchants SET nmid = 'NMID-SALAH'
  WHERE mid = 'MRC-SIM-0003';

-- 12. Fase 1 hanya satu QRIS statis per merchant. Expected: ORA-00001 (uq_mrc_merchant_qris_type)
INSERT INTO mrc_merchant_qris (merchant_id, qris_type, payload)
  SELECT merchant_id, 'STATIC', payload FROM mrc_merchant_qris
  WHERE merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001');

-- =========================================================
-- C. Katalog dan stok
-- =========================================================

-- 13. Harga produk tidak boleh negatif (PRD-02). Expected: ORA-02290 (ck_mrc_products_price)
UPDATE mrc_products SET price = -1000
  WHERE sku = 'KOPI-SIM-01';

-- 14. Stok tidak boleh minus (PRD-04). Expected: ORA-02290 (ck_mrc_products_stock)
UPDATE mrc_products SET stock = stock - 100
  WHERE sku = 'MKN-SIM-01';

-- 15. Produk tanpa stok (jasa) tidak menyimpan angka stok (PRD-04). Expected: ORA-02290 (ck_mrc_products_untracked)
UPDATE mrc_products SET stock = 5
  WHERE sku = 'TMB-SIM-01';

-- 16. SKU unik dalam satu merchant (PRD-02). Expected: ORA-00001 (uq_mrc_products_sku)
INSERT INTO mrc_products (merchant_id, sku, name, price)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    'KOPI-SIM-01', 'Kopi Susu Duplikat', 10000);

-- 17. Maksimal 3 foto per produk (PRD-02). Expected: ORA-02290 (ck_mrc_product_images_sort)
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'sim/products/KUE-SIM-01/4.jpg', 4);

-- 18. Stok sesudah = stok sebelum + qty (PRD-05). Expected: ORA-02290 (ck_mrc_stock_movements_balance)
INSERT INTO mrc_stock_movements (product_id, actor_id, movement_type, qty, stock_before, stock_after, note)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'),
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'IN', 5, 8, 20, 'Stok masuk');

-- 19. Riwayat SALE harus mengurangi stok, bukan menambah. Expected: ORA-02290 (ck_mrc_stock_movements_dir)
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'),
    (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'SALE', 2, 8, 10);

-- 20. Penyesuaian stok manual wajib diberi catatan. Expected: ORA-02290 (ck_mrc_stock_movements_dir)
INSERT INTO mrc_stock_movements (product_id, actor_id, movement_type, qty, stock_before, stock_after)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'),
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'ADJUSTMENT', -1, 8, 7);

-- 21. Kategori yang masih berisi produk tidak boleh dihapus (PRD-01). Expected: ORA-02292 (fk_mrc_products_category)
DELETE FROM mrc_categories
  WHERE name = 'Kue Basah'
    AND merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002');

-- =========================================================
-- D. Transaksi dan pembayaran
-- =========================================================

-- 22. Order harus milik merchant yang ada. Expected: ORA-02291 (fk_mrc_orders_merchant)
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, subtotal, total)
  VALUES ('ORD-SIM-9001', 999999,
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'), 10000, 10000);

-- 23. Diskon tidak boleh melebihi subtotal (total ikut disesuaikan agar hanya aturan diskon yang dilanggar).
--     Expected: ORA-02290 (ck_mrc_orders_discount)
UPDATE mrc_orders SET discount = 60000, total = -4000
  WHERE order_no = 'ORD-SIM-0001';

-- 24. Total harus sama dengan subtotal - diskon. Expected: ORA-02290 (ck_mrc_orders_total)
UPDATE mrc_orders SET total = 40000
  WHERE order_no = 'ORD-SIM-0002';

-- 25. Order lunas wajib punya waktu bayar. Expected: ORA-02290 (ck_mrc_orders_paid)
UPDATE mrc_orders SET status = 'PAID'
  WHERE order_no = 'ORD-SIM-0010';

-- 26. Refund wajib mencantumkan alasan (POS-10). Expected: ORA-02290 (ck_mrc_orders_cancel)
UPDATE mrc_orders SET status = 'REFUNDED'
  WHERE order_no = 'ORD-SIM-0002';

-- 27. Total baris = harga satuan x qty. Expected: ORA-02290 (ck_mrc_order_items_line)
UPDATE mrc_order_items SET line_total = 1
  WHERE order_id = (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001');

-- 28. Metode bayar hanya CASH atau QRIS. Expected: ORA-02290 (ck_mrc_payments_method)
INSERT INTO mrc_payments (order_id, method, amount, reference_no, status)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0010'),
    'DEBIT', 15000, 'PAY-SIM-9001', 'PENDING');

-- 29. Uang tunai yang diterima tidak boleh kurang dari tagihan (POS-03). Expected: ORA-02290 (ck_mrc_payments_cash)
UPDATE mrc_payments SET cash_received = 40000, change_amount = -10000
  WHERE reference_no = 'PAY-SIM-0001';

-- 30. Pembayaran QRIS wajib membawa payload QR. Expected: ORA-02290 (ck_mrc_payments_qris)
INSERT INTO mrc_payments (order_id, method, amount, reference_no, status)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0010'),
    'QRIS', 15000, 'PAY-SIM-9002', 'PENDING');

-- 31. Satu order hanya punya satu pembayaran SUCCESS, walaupun percobaan QRIS boleh lebih dari satu.
--     Expected: ORA-00001 (uq_mrc_payments_success)
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, paid_at)
  SELECT (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'),
         'QRIS', 50000, 'PAY-SIM-9003', q.payload, 'SUCCESS', SYSTIMESTAMP
  FROM mrc_merchant_qris q
  WHERE q.merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001');

-- 32. Callback yang disimpan harus JSON valid. Expected: ORA-02290 (ck_mrc_payments_json)
UPDATE mrc_payments SET raw_callback = 'bukan json'
  WHERE reference_no = 'PAY-SIM-0002';

-- 33. Callback dengan reference_no yang sama tidak boleh tercatat dua kali (QR-05 idempoten).
--     Expected: ORA-00001 (uq_mrc_payments_ref)
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status)
  SELECT order_id, method, amount, reference_no, qris_payload, 'PENDING'
  FROM mrc_payments
  WHERE reference_no = 'PAY-SIM-0010';

-- =========================================================
-- E. Notifikasi
-- =========================================================

-- 34. Jenis notifikasi dibatasi. Expected: ORA-02290 (ck_mrc_notifications_type)
INSERT INTO mrc_notifications (user_id, notif_type, title)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'PROMO', 'Promo SIM');

ROLLBACK;
