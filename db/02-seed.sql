-- 02 Data contoh (Lab sesi 22) · mengikuti PRD Wondr Merchant
-- Data simulasi saja: kode bertanda SIM, email example.com, password_hash berisi teks placeholder,
-- nik_enc dan bank_account_enc berisi teks placeholder (enkripsi AES-GCM dikerjakan backend), nik_hash = SHA-256 NIK.
-- Payload QRIS statis dan dinamis mengikuti struktur EMVCo (TLV) dengan NMID simulasi dan CRC16-CCITT yang valid.
--
-- Data yang sengaja belum punya pasangan (dipakai laporan sesi 23):
--   * MRC-SIM-0003 (Toko Sembako SIM) punya produk tetapi belum punya order dan belum punya kasir.
--   * Kategori 'Bumbu Dapur' di MRC-SIM-0003 belum punya produk.
--   * REG-SIM-0008 masih DRAFT dan belum mengunggah berkas.
--   * Pengajuan REG-SIM-0004..0007 belum/tidak menjadi merchant.
--
-- Aturan stok yang diikuti data ini (PRD bagian 6):
--   * Tunai: order langsung PAID, stok berkurang lewat SALE.
--   * QRIS dinamis: order PENDING dan stok dipesan lewat RESERVE; saat callback valid order menjadi PAID
--     tanpa gerakan stok baru. Bila kedaluwarsa (15 menit) atau dibatalkan, stok kembali lewat RELEASE.
--   * Refund: order PAID menjadi REFUNDED dan stok kembali lewat RELEASE.
--   * Stok di MRC_PRODUCTS sama dengan stock_after terakhir di MRC_STOCK_MOVEMENTS.

-- =========================================================
-- 1. Pengguna backoffice dan pemilik (merchant_id diisi setelah merchant terbentuk)
-- =========================================================
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Super Admin SIM', 'superadmin.sim@example.com', '081200000001', 'HASH-SIMULASI-BUKAN-PASSWORD', 'SUPER_ADMIN', 1, 0, NULL, TIMESTAMP '2026-12-02 08:00:00', TIMESTAMP '2026-10-01 08:00:00', TIMESTAMP '2026-10-01 08:00:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Verifikator Satu SIM', 'verifikator1.sim@example.com', '081200000002', 'HASH-SIMULASI-BUKAN-PASSWORD', 'VERIFIER', 1, 0, NULL, TIMESTAMP '2026-12-02 08:00:00', TIMESTAMP '2026-10-01 08:05:00', TIMESTAMP '2026-10-01 08:05:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Verifikator Dua SIM', 'verifikator2.sim@example.com', '081200000003', 'HASH-SIMULASI-BUKAN-PASSWORD', 'VERIFIER', 1, 0, NULL, TIMESTAMP '2026-11-21 12:30:00', TIMESTAMP '2026-10-01 08:10:00', TIMESTAMP '2026-10-01 08:10:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Budi Pemilik SIM', 'pemilik1.sim@example.com', '081200000011', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-11-25 21:00:00', TIMESTAMP '2026-11-01 19:30:00', TIMESTAMP '2026-11-01 19:30:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Sari Pemilik SIM', 'pemilik2.sim@example.com', '081200000012', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-11-17 09:00:00', TIMESTAMP '2026-11-03 07:50:00', TIMESTAMP '2026-11-03 07:50:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Joko Pemilik SIM', 'pemilik3.sim@example.com', '081200000013', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-11-06 10:05:00', TIMESTAMP '2026-11-05 09:20:00', TIMESTAMP '2026-11-05 09:20:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Rina Pemilik SIM', 'pemilik4.sim@example.com', '081200000014', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-11-28 14:00:00', TIMESTAMP '2026-11-28 12:50:00', TIMESTAMP '2026-11-28 12:50:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Dewi Pemilik SIM', 'pemilik5.sim@example.com', '081200000015', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-11-21 13:10:00', TIMESTAMP '2026-11-20 07:50:00', TIMESTAMP '2026-11-20 07:50:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Agus Pemilik SIM', 'pemilik6.sim@example.com', '081200000016', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 5, TIMESTAMP '2026-11-30 10:15:00', TIMESTAMP '2026-11-16 15:10:00', TIMESTAMP '2026-11-15 08:50:00', TIMESTAMP '2026-11-15 08:50:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Lina Pemilik SIM', 'pemilik7.sim@example.com', '081200000017', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-12-01 09:00:00', TIMESTAMP '2026-12-01 08:00:00', TIMESTAMP '2026-12-01 08:00:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Tono Pemilik SIM', 'pemilik8.sim@example.com', '081200000018', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 1, 0, NULL, TIMESTAMP '2026-12-02 19:05:00', TIMESTAMP '2026-12-02 19:00:00', TIMESTAMP '2026-12-02 19:00:00');
INSERT INTO mrc_users (name, email, phone, password_hash, role, is_verified, failed_login, locked_until, last_login_at, created_at, updated_at)
  VALUES ('Maya Calon SIM', 'pemilik9.sim@example.com', '081200000019', 'HASH-SIMULASI-BUKAN-PASSWORD', 'OWNER', 0, 0, NULL, NULL, TIMESTAMP '2026-12-02 20:00:00', TIMESTAMP '2026-12-02 20:00:00');

-- =========================================================
-- 2. Pengajuan merchant: 3 disetujui (satu lewat revisi), 1 menunggu, 1 sedang direview,
--    1 diminta revisi, 1 ditolak, 1 masih draft
-- =========================================================
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0001', (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'Budi Pemilik SIM', 'ENC-SIM-NIK-0001', LOWER(RAWTOHEX(STANDARD_HASH('3171000000000001', 'SHA256'))), 'Jl. Simulasi No. 1, Jakarta',
    'Warung Kopi SIM', 'Kafe dan Minuman', '5814', 'Jl. Simulasi No. 1A, Jakarta', 'Jakarta', -6.2, 106.816666, 15000000,
    'ENC-SIM-REK-0001', 'Budi Pemilik SIM', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), NULL,
    TIMESTAMP '2026-11-02 09:00:00', TIMESTAMP '2026-11-03 10:00:00', TIMESTAMP '2026-11-01 20:00:00', TIMESTAMP '2026-11-03 10:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0002', (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'Sari Pemilik SIM', 'ENC-SIM-NIK-0002', LOWER(RAWTOHEX(STANDARD_HASH('3273000000000002', 'SHA256'))), 'Jl. Simulasi No. 2, Bandung',
    'Toko Kue SIM', 'Makanan Ringan', '5462', 'Jl. Simulasi No. 2A, Bandung', 'Bandung', -6.914744, 107.60981, 25000000,
    'ENC-SIM-REK-0002', 'Sari Pemilik SIM', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), NULL,
    TIMESTAMP '2026-11-03 19:00:00', TIMESTAMP '2026-11-04 11:00:00', TIMESTAMP '2026-11-03 08:00:00', TIMESTAMP '2026-11-04 11:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0003', (SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'), 'Joko Pemilik SIM', 'ENC-SIM-NIK-0003', LOWER(RAWTOHEX(STANDARD_HASH('3578000000000003', 'SHA256'))), 'Jl. Simulasi No. 3, Surabaya',
    'Toko Sembako SIM', 'Kebutuhan Pokok', '5411', 'Jl. Simulasi No. 3A, Surabaya', 'Surabaya', -7.257472, 112.75209, 40000000,
    'ENC-SIM-REK-0003', 'Joko Pemilik SIM', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), NULL,
    TIMESTAMP '2026-11-05 10:00:00', TIMESTAMP '2026-11-06 09:00:00', TIMESTAMP '2026-11-05 09:30:00', TIMESTAMP '2026-11-06 09:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0004', (SELECT user_id FROM mrc_users WHERE email = 'pemilik4.sim@example.com'), 'Rina Pemilik SIM', 'ENC-SIM-NIK-0004', LOWER(RAWTOHEX(STANDARD_HASH('3171000000000004', 'SHA256'))), 'Jl. Simulasi No. 4, Jakarta',
    'Jus Buah SIM', 'Kafe dan Minuman', '5814', 'Jl. Simulasi No. 4A, Jakarta', 'Jakarta', -6.17511, 106.865036, 8000000,
    'ENC-SIM-REK-0004', 'Rina Pemilik SIM', 'SUBMITTED', NULL, NULL, NULL,
    TIMESTAMP '2026-11-28 14:00:00', NULL, TIMESTAMP '2026-11-28 13:00:00', TIMESTAMP '2026-11-28 14:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0005', (SELECT user_id FROM mrc_users WHERE email = 'pemilik5.sim@example.com'), 'Dewi Pemilik SIM', 'ENC-SIM-NIK-0005', LOWER(RAWTOHEX(STANDARD_HASH('3404000000000005', 'SHA256'))), 'Jl. Simulasi No. 5, Yogyakarta',
    'Batik Tulis SIM', 'Fashion', '5651', 'Jl. Simulasi No. 5A, Yogyakarta', 'Yogyakarta', -7.79558, 110.36949, 12000000,
    'ENC-SIM-REK-0005', 'Dewi Pemilik SIM', 'NEED_REVISION', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Foto KTP buram, mohon unggah ulang',
    TIMESTAMP '2026-11-20 09:00:00', TIMESTAMP '2026-11-21 13:00:00', TIMESTAMP '2026-11-20 08:00:00', TIMESTAMP '2026-11-21 13:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0006', (SELECT user_id FROM mrc_users WHERE email = 'pemilik6.sim@example.com'), 'Agus Pemilik SIM', 'ENC-SIM-NIK-0006', LOWER(RAWTOHEX(STANDARD_HASH('3171000000000006', 'SHA256'))), 'Jl. Simulasi No. 6, Jakarta',
    'Pulsa Agus SIM', 'Jasa Digital', '4814', 'Jl. Simulasi No. 6A, Jakarta', 'Jakarta', -6.23827, 106.975573, 5000000,
    'ENC-SIM-REK-0006', 'Agus Pulsa SIM', 'REJECTED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Nama rekening tidak sesuai dengan KTP',
    TIMESTAMP '2026-11-15 10:00:00', TIMESTAMP '2026-11-16 15:00:00', TIMESTAMP '2026-11-15 09:00:00', TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0007', (SELECT user_id FROM mrc_users WHERE email = 'pemilik7.sim@example.com'), 'Lina Pemilik SIM', 'ENC-SIM-NIK-0007', LOWER(RAWTOHEX(STANDARD_HASH('1271000000000007', 'SHA256'))), 'Jl. Simulasi No. 7, Medan',
    'Laundry Kilat SIM', 'Jasa Laundry', '7211', 'Jl. Simulasi No. 7A, Medan', 'Medan', 3.595196, 98.672226, 9000000,
    'ENC-SIM-REK-0007', 'Lina Pemilik SIM', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), NULL, NULL,
    TIMESTAMP '2026-12-01 09:00:00', NULL, TIMESTAMP '2026-12-01 08:10:00', TIMESTAMP '2026-12-02 08:00:00');
INSERT INTO mrc_merchant_applications (application_no, user_id, owner_name, nik_enc, nik_hash, owner_address,
    business_name, business_category, mcc, business_address, city, lat, lng, monthly_revenue,
    bank_account_enc, bank_account_name, status, locked_by, reviewed_by, decision_reason,
    submitted_at, decided_at, created_at, updated_at)
  VALUES ('REG-SIM-0008', (SELECT user_id FROM mrc_users WHERE email = 'pemilik8.sim@example.com'), 'Tono Pemilik SIM', NULL, NULL, NULL,
    'Bengkel Motor SIM', NULL, NULL, NULL, NULL, NULL, NULL, NULL,
    NULL, NULL, 'DRAFT', NULL, NULL, NULL,
    NULL, NULL, TIMESTAMP '2026-12-02 19:10:00', TIMESTAMP '2026-12-02 19:10:00');

-- =========================================================
-- 3. Berkas pengajuan (berkas wajib: KTP, SELFIE_KTP, NIB, STORE_FRONT; revisi menambah versi)
-- =========================================================
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'KTP', 'sim/applications/REG-SIM-0001/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:10:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0001/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:12:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'NIB', 'sim/applications/REG-SIM-0001/nib-v1.pdf', 'application/pdf', 980000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:14:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'STORE_FRONT', 'sim/applications/REG-SIM-0001/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:16:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'NPWP', 'sim/applications/REG-SIM-0001/npwp-v1.jpg', 'image/jpeg', 640000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:18:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'PRODUCT_PHOTO', 'sim/applications/REG-SIM-0001/product-photo-v1.jpg', 'image/jpeg', 1870000, 1, 'VALID', NULL, TIMESTAMP '2026-11-01 20:20:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'KTP', 'sim/applications/REG-SIM-0002/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'VALID', NULL, TIMESTAMP '2026-11-03 08:10:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0002/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-11-03 08:12:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'STORE_FRONT', 'sim/applications/REG-SIM-0002/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'VALID', NULL, TIMESTAMP '2026-11-03 08:16:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'PRODUCT_PHOTO', 'sim/applications/REG-SIM-0002/product-photo-v1.jpg', 'image/jpeg', 1870000, 1, 'VALID', NULL, TIMESTAMP '2026-11-03 08:18:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'NIB', 'sim/applications/REG-SIM-0002/nib-v1.pdf', 'application/pdf', 410000, 1, 'INVALID', 'Halaman NIB terpotong', TIMESTAMP '2026-11-03 08:20:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'NIB', 'sim/applications/REG-SIM-0002/nib-v2.pdf', 'application/pdf', 990000, 2, 'VALID', NULL, TIMESTAMP '2026-11-03 18:50:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'KTP', 'sim/applications/REG-SIM-0003/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'VALID', NULL, TIMESTAMP '2026-11-05 09:40:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0003/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-11-05 09:42:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'NIB', 'sim/applications/REG-SIM-0003/nib-v1.pdf', 'application/pdf', 980000, 1, 'VALID', NULL, TIMESTAMP '2026-11-05 09:44:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'STORE_FRONT', 'sim/applications/REG-SIM-0003/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'VALID', NULL, TIMESTAMP '2026-11-05 09:46:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'KTP', 'sim/applications/REG-SIM-0004/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'PENDING', NULL, TIMESTAMP '2026-11-28 13:20:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0004/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'PENDING', NULL, TIMESTAMP '2026-11-28 13:22:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'NIB', 'sim/applications/REG-SIM-0004/nib-v1.pdf', 'application/pdf', 980000, 1, 'PENDING', NULL, TIMESTAMP '2026-11-28 13:24:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'STORE_FRONT', 'sim/applications/REG-SIM-0004/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'PENDING', NULL, TIMESTAMP '2026-11-28 13:26:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'NPWP', 'sim/applications/REG-SIM-0004/npwp-v1.jpg', 'image/jpeg', 640000, 1, 'PENDING', NULL, TIMESTAMP '2026-11-28 13:28:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'KTP', 'sim/applications/REG-SIM-0005/ktp-v1.jpg', 'image/jpeg', 350000, 1, 'INVALID', 'Foto KTP buram', TIMESTAMP '2026-11-20 08:15:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0005/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-11-20 08:22:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'NIB', 'sim/applications/REG-SIM-0005/nib-v1.pdf', 'application/pdf', 980000, 1, 'VALID', NULL, TIMESTAMP '2026-11-20 08:24:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'STORE_FRONT', 'sim/applications/REG-SIM-0005/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'VALID', NULL, TIMESTAMP '2026-11-20 08:26:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'PRODUCT_PHOTO', 'sim/applications/REG-SIM-0005/product-photo-v1.jpg', 'image/jpeg', 1870000, 1, 'VALID', NULL, TIMESTAMP '2026-11-20 08:28:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'KTP', 'sim/applications/REG-SIM-0006/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'VALID', NULL, TIMESTAMP '2026-11-15 09:10:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0006/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-11-15 09:12:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'NIB', 'sim/applications/REG-SIM-0006/nib-v1.pdf', 'application/pdf', 980000, 1, 'VALID', NULL, TIMESTAMP '2026-11-15 09:14:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'STORE_FRONT', 'sim/applications/REG-SIM-0006/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'VALID', NULL, TIMESTAMP '2026-11-15 09:16:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'KTP', 'sim/applications/REG-SIM-0007/ktp-v1.jpg', 'image/jpeg', 812000, 1, 'VALID', NULL, TIMESTAMP '2026-12-01 08:20:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'SELFIE_KTP', 'sim/applications/REG-SIM-0007/selfie-ktp-v1.png', 'image/png', 1450000, 1, 'VALID', NULL, TIMESTAMP '2026-12-01 08:22:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'NIB', 'sim/applications/REG-SIM-0007/nib-v1.pdf', 'application/pdf', 980000, 1, 'PENDING', NULL, TIMESTAMP '2026-12-01 08:24:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'STORE_FRONT', 'sim/applications/REG-SIM-0007/store-front-v1.jpg', 'image/jpeg', 2310000, 1, 'PENDING', NULL, TIMESTAMP '2026-12-01 08:26:00');
INSERT INTO mrc_application_documents (application_id, doc_type, file_key, mime_type, file_size, version, review_status, review_note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'NPWP', 'sim/applications/REG-SIM-0007/npwp-v1.jpg', 'image/jpeg', 640000, 1, 'PENDING', NULL, TIMESTAMP '2026-12-01 08:28:00');

-- =========================================================
-- 4. Jejak audit status pengajuan
-- =========================================================
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-02 09:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-11-03 09:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), 'IN_REVIEW', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Berkas lengkap, QRIS diaktifkan', TIMESTAMP '2026-11-03 10:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-03 08:30:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-11-03 13:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'IN_REVIEW', 'NEED_REVISION', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Foto NIB terpotong, mohon unggah ulang', TIMESTAMP '2026-11-03 14:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'NEED_REVISION', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'NIB diunggah ulang', TIMESTAMP '2026-11-03 19:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Periksa revisi', TIMESTAMP '2026-11-04 10:30:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), 'IN_REVIEW', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Berkas lengkap, QRIS diaktifkan', TIMESTAMP '2026-11-04 11:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-05 10:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-11-06 08:30:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), 'IN_REVIEW', 'APPROVED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Berkas lengkap, QRIS diaktifkan', TIMESTAMP '2026-11-06 09:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0004'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik4.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-28 14:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik5.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-20 09:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-11-21 12:30:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0005'), 'IN_REVIEW', 'NEED_REVISION', (SELECT user_id FROM mrc_users WHERE email = 'verifikator2.sim@example.com'), 'Foto KTP buram, mohon unggah ulang', TIMESTAMP '2026-11-21 13:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik6.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-11-15 10:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-11-16 14:30:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0006'), 'IN_REVIEW', 'REJECTED', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Nama rekening tidak sesuai dengan KTP', TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'DRAFT', 'SUBMITTED', (SELECT user_id FROM mrc_users WHERE email = 'pemilik7.sim@example.com'), 'Pengajuan dikirim', TIMESTAMP '2026-12-01 09:00:00');
INSERT INTO mrc_application_status_logs (application_id, from_status, to_status, actor_id, note, created_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0007'), 'SUBMITTED', 'IN_REVIEW', (SELECT user_id FROM mrc_users WHERE email = 'verifikator1.sim@example.com'), 'Mulai diperiksa', TIMESTAMP '2026-12-02 08:00:00');

-- =========================================================
-- 5. Merchant aktif dan QRIS statis dari pengajuan yang disetujui (REV-06), lalu tautkan pemilik dan tambah kasir
-- =========================================================
INSERT INTO mrc_merchants (application_id, owner_user_id, mid, nmid, name, slug, city, mcc, activated_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0001'), (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'MRC-SIM-0001', 'ID1026110000001', 'Warung Kopi SIM', 'warung-kopi-sim', 'Jakarta', '5814', TIMESTAMP '2026-11-03 10:00:00');
INSERT INTO mrc_merchant_qris (merchant_id, qris_type, payload, image_key, created_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'STATIC',
    '00020101021126400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605802ID5915WARUNG KOPI SIM6007JAKARTA6304D390',
    'sim/qris/MRC-SIM-0001/static.png', TIMESTAMP '2026-11-03 10:00:00');
INSERT INTO mrc_merchants (application_id, owner_user_id, mid, nmid, name, slug, city, mcc, activated_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0002'), (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'MRC-SIM-0002', 'ID1026110000002', 'Toko Kue SIM', 'toko-kue-sim', 'Bandung', '5462', TIMESTAMP '2026-11-04 11:00:00');
INSERT INTO mrc_merchant_qris (merchant_id, qris_type, payload, image_key, created_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'), 'STATIC',
    '00020101021126400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000251440014ID.CO.QRIS.WWW0215ID10261100000020303UMI5204546253033605802ID5912TOKO KUE SIM6007BANDUNG6304ACB4',
    'sim/qris/MRC-SIM-0002/static.png', TIMESTAMP '2026-11-04 11:00:00');
INSERT INTO mrc_merchants (application_id, owner_user_id, mid, nmid, name, slug, city, mcc, activated_at)
  VALUES ((SELECT application_id FROM mrc_merchant_applications WHERE application_no = 'REG-SIM-0003'), (SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'), 'MRC-SIM-0003', 'ID1026110000003', 'Toko Sembako SIM', 'toko-sembako-sim', 'Surabaya', '5411', TIMESTAMP '2026-11-06 09:00:00');
INSERT INTO mrc_merchant_qris (merchant_id, qris_type, payload, image_key, created_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003'), 'STATIC',
    '00020101021126400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000351440014ID.CO.QRIS.WWW0215ID10261100000030303UMI5204541153033605802ID5916TOKO SEMBAKO SIM6008SURABAYA63042CEF',
    'sim/qris/MRC-SIM-0003/static.png', TIMESTAMP '2026-11-06 09:00:00');

UPDATE mrc_users SET merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001')
  WHERE email = 'pemilik1.sim@example.com';
UPDATE mrc_users SET merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002')
  WHERE email = 'pemilik2.sim@example.com';
UPDATE mrc_users SET merchant_id = (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003')
  WHERE email = 'pemilik3.sim@example.com';

INSERT INTO mrc_users (merchant_id, name, email, phone, password_hash, role, is_verified, is_active, last_login_at, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'Andi Kasir SIM', 'kasir1.sim@example.com', '081200000021', 'HASH-SIMULASI-BUKAN-PASSWORD', 'CASHIER', 1, 1, TIMESTAMP '2026-11-30 09:00:00', TIMESTAMP '2026-11-03 11:00:00', TIMESTAMP '2026-11-03 11:00:00');
INSERT INTO mrc_users (merchant_id, name, email, phone, password_hash, role, is_verified, is_active, last_login_at, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'), 'Citra Kasir SIM', 'kasir2.sim@example.com', '081200000022', 'HASH-SIMULASI-BUKAN-PASSWORD', 'CASHIER', 1, 1, TIMESTAMP '2026-11-20 16:05:00', TIMESTAMP '2026-11-04 12:00:00', TIMESTAMP '2026-11-04 12:00:00');
INSERT INTO mrc_users (merchant_id, name, email, phone, password_hash, role, is_verified, is_active, last_login_at, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'Eko Kasir SIM', 'kasir3.sim@example.com', '081200000023', 'HASH-SIMULASI-BUKAN-PASSWORD', 'CASHIER', 1, 0, NULL, TIMESTAMP '2026-11-03 11:10:00', TIMESTAMP '2026-11-03 11:10:00');

-- =========================================================
-- 6. Kategori, produk, dan foto produk
-- =========================================================
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'Minuman', 1);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'Makanan', 2);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'), 'Tambahan', 3);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'), 'Kue Kering', 1);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'), 'Kue Basah', 2);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003'), 'Bahan Pokok', 1);
INSERT INTO mrc_categories (merchant_id, name, sort_order)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003'), 'Bumbu Dapur', 2);

INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0001' AND c.name = 'Minuman'),
    'KOPI-SIM-01', 'Kopi Susu Gula Aren', 'Espresso, susu segar, gula aren', 18000, 7000, 'cup', 48, 1, 10, 1, 1, TIMESTAMP '2026-11-03 12:00:00', TIMESTAMP '2026-11-03 12:00:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0001' AND c.name = 'Minuman'),
    'KOPI-SIM-02', 'Americano', 'Espresso dan air panas', 15000, 5000, 'cup', 41, 1, 10, 1, 1, TIMESTAMP '2026-11-03 12:05:00', TIMESTAMP '2026-11-03 12:05:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0001' AND c.name = 'Makanan'),
    'MKN-SIM-01', 'Roti Bakar Cokelat', NULL, 20000, 8000, 'porsi', 3, 1, 5, 1, 0, TIMESTAMP '2026-11-03 12:10:00', TIMESTAMP '2026-11-03 12:10:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0001' AND c.name = 'Tambahan'),
    'TMB-SIM-01', 'Tambah Shot Espresso', 'Jasa tambahan, tanpa stok', 5000, NULL, 'shot', 0, 0, 0, 1, 0, TIMESTAMP '2026-11-03 12:15:00', TIMESTAMP '2026-11-03 12:15:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0001' AND c.name = 'Minuman'),
    'KOPI-SIM-03', 'Kopi Tubruk', 'Tidak dijual lagi', 10000, 3000, 'cup', 0, 1, 0, 0, 0, TIMESTAMP '2026-11-03 12:20:00', TIMESTAMP '2026-11-03 12:20:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0002' AND c.name = 'Kue Kering'),
    'KUE-SIM-01', 'Nastar Toples 500 g', NULL, 85000, 50000, 'toples', 13, 1, 5, 1, 1, TIMESTAMP '2026-11-04 13:00:00', TIMESTAMP '2026-11-04 13:00:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0002' AND c.name = 'Kue Basah'),
    'KUE-SIM-02', 'Bolu Pandan', NULL, 45000, 25000, 'loyang', 8, 1, 3, 1, 0, TIMESTAMP '2026-11-04 13:05:00', TIMESTAMP '2026-11-04 13:05:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0003' AND c.name = 'Bahan Pokok'),
    'SBK-SIM-01', 'Beras Premium 5 kg', NULL, 75000, 65000, 'karung', 20, 1, 5, 1, 0, TIMESTAMP '2026-11-06 10:00:00', TIMESTAMP '2026-11-06 10:00:00');
INSERT INTO mrc_products (merchant_id, category_id, sku, name, description, price, cost_price, unit, stock,
    track_stock, low_stock_threshold, is_active, is_published, created_at, updated_at)
  VALUES ((SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0003'),
    (SELECT c.category_id FROM mrc_categories c JOIN mrc_merchants m ON m.merchant_id = c.merchant_id
      WHERE m.mid = 'MRC-SIM-0003' AND c.name = 'Bahan Pokok'),
    'SBK-SIM-02', 'Minyak Goreng 1 L', NULL, 18000, 15500, 'botol', 30, 1, 10, 1, 0, TIMESTAMP '2026-11-06 10:05:00', TIMESTAMP '2026-11-06 10:05:00');

INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'sim/products/KOPI-SIM-01/1.jpg', 1);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'sim/products/KOPI-SIM-01/2.jpg', 2);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), 'sim/products/KOPI-SIM-02/1.jpg', 1);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'sim/products/KUE-SIM-01/1.jpg', 1);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'sim/products/KUE-SIM-01/2.jpg', 2);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'sim/products/KUE-SIM-01/3.jpg', 3);
INSERT INTO mrc_product_images (product_id, file_key, sort_order)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), 'sim/products/KUE-SIM-02/1.jpg', 1);

-- =========================================================
-- 7. Transaksi: tunai, QRIS dinamis, QRIS kedaluwarsa, refund, batal, QRIS statis tanpa item,
--    QRIS dengan percobaan ulang, dan QRIS yang masih menunggu
-- =========================================================
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0001', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PAID', 56000, 6000, 50000, 'Gula sedikit', NULL, TIMESTAMP '2026-11-10 08:15:00', NULL, TIMESTAMP '2026-11-10 08:14:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0002', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PAID', 50000, 0, 50000, NULL, NULL, TIMESTAMP '2026-11-10 09:03:00', TIMESTAMP '2026-11-10 09:15:00', TIMESTAMP '2026-11-10 09:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0003', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'EXPIRED', 18000, 0, 18000, NULL, NULL, NULL, TIMESTAMP '2026-11-12 10:15:00', TIMESTAMP '2026-11-12 10:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0004', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'REFUNDED', 18000, 0, 18000, NULL, 'Salah input produk', TIMESTAMP '2026-11-12 11:00:00', NULL, TIMESTAMP '2026-11-12 10:59:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0005', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'POS', 'PAID', 175000, 17500, 157500, 'Diskon pelanggan tetap 10%', NULL, TIMESTAMP '2026-11-15 14:02:00', TIMESTAMP '2026-11-15 14:15:00', TIMESTAMP '2026-11-15 14:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0006', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'POS', 'REFUNDED', 85000, 0, 85000, NULL, 'Toples pecah, dana dikembalikan', TIMESTAMP '2026-11-16 15:05:00', TIMESTAMP '2026-11-16 15:15:00', TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0007', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'POS', 'CANCELLED', 45000, 0, 45000, NULL, 'Pembeli batal sebelum bayar', NULL, TIMESTAMP '2026-11-20 16:15:00', TIMESTAMP '2026-11-20 16:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0008', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0002'),
    NULL,
    'POS', 'PAID', 25000, 0, 25000, 'Pembayaran ke QRIS statis', NULL, TIMESTAMP '2026-11-22 12:00:00', NULL, TIMESTAMP '2026-11-22 12:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0009', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PAID', 36000, 0, 36000, NULL, NULL, TIMESTAMP '2026-11-25 10:04:00', TIMESTAMP '2026-11-25 10:15:00', TIMESTAMP '2026-11-25 10:00:00');
INSERT INTO mrc_orders (order_no, merchant_id, cashier_id, channel, status, subtotal, discount, total, note, cancel_reason, paid_at, expired_at, created_at)
  VALUES ('ORD-SIM-0010', (SELECT merchant_id FROM mrc_merchants WHERE mid = 'MRC-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'POS', 'PENDING', 15000, 0, 15000, 'Bungkus', NULL, NULL, TIMESTAMP '2026-11-30 09:15:00', TIMESTAMP '2026-11-30 09:00:00');

INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'Kopi Susu Gula Aren', 18000, 2, 36000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'), (SELECT product_id FROM mrc_products WHERE sku = 'MKN-SIM-01'), 'Roti Bakar Cokelat', 20000, 1, 20000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0002'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), 'Americano', 15000, 3, 45000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0002'), (SELECT product_id FROM mrc_products WHERE sku = 'TMB-SIM-01'), 'Tambah Shot Espresso', 5000, 1, 5000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0003'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'Kopi Susu Gula Aren', 18000, 1, 18000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0004'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'Kopi Susu Gula Aren', 18000, 1, 18000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'), (SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'Nastar Toples 500 g', 85000, 1, 85000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'), (SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), 'Bolu Pandan', 45000, 2, 90000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0006'), (SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), 'Nastar Toples 500 g', 85000, 1, 85000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0007'), (SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), 'Bolu Pandan', 45000, 1, 45000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0009'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), 'Kopi Susu Gula Aren', 18000, 2, 36000);
INSERT INTO mrc_order_items (order_id, product_id, product_name, unit_price, qty, line_total)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0010'), (SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), 'Americano', 15000, 1, 15000);

-- Pembayaran: satu SUCCESS untuk order PAID/REFUNDED; ORD-SIM-0009 punya satu percobaan FAILED sebelum SUCCESS
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'), 'CASH', 50000, 'PAY-SIM-0001',
    NULL,
    'SUCCESS', 100000, 50000, NULL, TIMESTAMP '2026-11-10 08:15:00', TIMESTAMP '2026-11-10 08:15:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0002'), 'QRIS', 50000, 'PAY-SIM-0002',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605405500005802ID5915WARUNG KOPI SIM6007JAKARTA62160512PAY-SIM-00026304F590',
    'SUCCESS', NULL, NULL, '{"reference_no":"PAY-SIM-0002","status":"SUCCESS","amount":50000,"issuer":"SIM-WALLET","paid_at":"2026-11-10T09:03:00+07:00"}', TIMESTAMP '2026-11-10 09:03:00', TIMESTAMP '2026-11-10 09:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0003'), 'QRIS', 18000, 'PAY-SIM-0003',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605405180005802ID5915WARUNG KOPI SIM6007JAKARTA62160512PAY-SIM-000363043F7A',
    'EXPIRED', NULL, NULL, NULL, NULL, TIMESTAMP '2026-11-12 10:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0004'), 'CASH', 18000, 'PAY-SIM-0004',
    NULL,
    'SUCCESS', 20000, 2000, NULL, TIMESTAMP '2026-11-12 11:00:00', TIMESTAMP '2026-11-12 11:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'), 'QRIS', 157500, 'PAY-SIM-0005',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000251440014ID.CO.QRIS.WWW0215ID10261100000020303UMI52045462530336054061575005802ID5912TOKO KUE SIM6007BANDUNG62160512PAY-SIM-00056304888E',
    'SUCCESS', NULL, NULL, '{"reference_no":"PAY-SIM-0005","status":"SUCCESS","amount":157500,"issuer":"SIM-WALLET","paid_at":"2026-11-15T14:02:00+07:00"}', TIMESTAMP '2026-11-15 14:02:00', TIMESTAMP '2026-11-15 14:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0006'), 'QRIS', 85000, 'PAY-SIM-0006',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000251440014ID.CO.QRIS.WWW0215ID10261100000020303UMI5204546253033605405850005802ID5912TOKO KUE SIM6007BANDUNG62160512PAY-SIM-00066304E175',
    'SUCCESS', NULL, NULL, '{"reference_no":"PAY-SIM-0006","status":"SUCCESS","amount":85000,"issuer":"SIM-WALLET","paid_at":"2026-11-16T15:05:00+07:00"}', TIMESTAMP '2026-11-16 15:05:00', TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0007'), 'QRIS', 45000, 'PAY-SIM-0007',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000251440014ID.CO.QRIS.WWW0215ID10261100000020303UMI5204546253033605405450005802ID5912TOKO KUE SIM6007BANDUNG62160512PAY-SIM-000763045AF6',
    'EXPIRED', NULL, NULL, NULL, NULL, TIMESTAMP '2026-11-20 16:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0008'), 'QRIS', 25000, 'PAY-SIM-0008',
    '00020101021126400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000251440014ID.CO.QRIS.WWW0215ID10261100000020303UMI5204546253033605802ID5912TOKO KUE SIM6007BANDUNG6304ACB4',
    'SUCCESS', NULL, NULL, '{"reference_no":"PAY-SIM-0008","status":"SUCCESS","amount":25000,"issuer":"SIM-WALLET","paid_at":"2026-11-22T12:00:00+07:00"}', TIMESTAMP '2026-11-22 12:00:00', TIMESTAMP '2026-11-22 12:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0009'), 'QRIS', 36000, 'PAY-SIM-0009A',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605405360005802ID5915WARUNG KOPI SIM6007JAKARTA62170513PAY-SIM-0009A6304EC4D',
    'FAILED', NULL, NULL, '{"reference_no":"PAY-SIM-0009A","status":"FAILED","amount":36000,"issuer":"SIM-WALLET","reason":"Saldo tidak cukup"}', NULL, TIMESTAMP '2026-11-25 10:00:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0009'), 'QRIS', 36000, 'PAY-SIM-0009B',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605405360005802ID5915WARUNG KOPI SIM6007JAKARTA62170513PAY-SIM-0009B6304029F',
    'SUCCESS', NULL, NULL, '{"reference_no":"PAY-SIM-0009B","status":"SUCCESS","amount":36000,"issuer":"SIM-WALLET","paid_at":"2026-11-25T10:04:00+07:00"}', TIMESTAMP '2026-11-25 10:04:00', TIMESTAMP '2026-11-25 10:02:00');
INSERT INTO mrc_payments (order_id, method, amount, reference_no, qris_payload, status, cash_received, change_amount, raw_callback, paid_at, created_at)
  VALUES ((SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0010'), 'QRIS', 15000, 'PAY-SIM-0010',
    '00020101021226400020ID.SIM.WONDRMERCHANT0112MRC-SIM-000151440014ID.CO.QRIS.WWW0215ID10261100000010303UMI5204581453033605405150005802ID5915WARUNG KOPI SIM6007JAKARTA62160512PAY-SIM-001063049127',
    'PENDING', NULL, NULL, NULL, NULL, TIMESTAMP '2026-11-30 09:00:00');

-- =========================================================
-- 8. Riwayat stok (urut waktu per produk, stock_before/stock_after berantai)
-- =========================================================
-- KOPI-SIM-01: 0 -> 60 -> 58 -> 57 -> 58 -> 57 -> 58 -> 56 -> 48
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'),
    'IN', 60, 0, 60, 'Stok awal', TIMESTAMP '2026-11-03 12:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'SALE', -2, 60, 58, NULL, TIMESTAMP '2026-11-10 08:15:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0003'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'RESERVE', -1, 58, 57, NULL, TIMESTAMP '2026-11-12 10:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0003'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'RELEASE', 1, 57, 58, 'Dilepas otomatis: QRIS kedaluwarsa', TIMESTAMP '2026-11-12 10:16:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0004'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'SALE', -1, 58, 57, NULL, TIMESTAMP '2026-11-12 11:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0004'),
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'),
    'RELEASE', 1, 57, 58, 'Refund: salah input produk', TIMESTAMP '2026-11-12 11:05:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0009'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'RESERVE', -2, 58, 56, NULL, TIMESTAMP '2026-11-25 10:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'),
    'ADJUSTMENT', -8, 56, 48, 'Stock opname: susu kedaluwarsa', TIMESTAMP '2026-11-25 21:00:00');
-- KOPI-SIM-02: 0 -> 45 -> 42 -> 41
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'),
    'IN', 45, 0, 45, 'Stok awal', TIMESTAMP '2026-11-03 12:05:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0002'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'RESERVE', -3, 45, 42, NULL, TIMESTAMP '2026-11-10 09:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KOPI-SIM-02'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0010'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'RESERVE', -1, 42, 41, NULL, TIMESTAMP '2026-11-30 09:00:00');
-- MKN-SIM-01: 0 -> 4 -> 3
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'MKN-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'),
    'IN', 4, 0, 4, 'Stok awal', TIMESTAMP '2026-11-03 12:10:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'MKN-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0001'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'),
    'SALE', -1, 4, 3, NULL, TIMESTAMP '2026-11-10 08:15:00');
-- KUE-SIM-01: 0 -> 15 -> 14 -> 13 -> 14 -> 13
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'IN', 15, 0, 15, 'Stok awal', TIMESTAMP '2026-11-04 13:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'RESERVE', -1, 15, 14, NULL, TIMESTAMP '2026-11-15 14:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0006'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'RESERVE', -1, 14, 13, NULL, TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0006'),
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'RELEASE', 1, 13, 14, 'Refund: toples pecah', TIMESTAMP '2026-11-16 17:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'ADJUSTMENT', -1, 14, 13, 'Toples retur pecah dibuang', TIMESTAMP '2026-11-17 09:00:00');
-- KUE-SIM-02: 0 -> 10 -> 8 -> 7 -> 8
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'),
    'IN', 10, 0, 10, 'Stok awal', TIMESTAMP '2026-11-04 13:05:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0005'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'RESERVE', -2, 10, 8, NULL, TIMESTAMP '2026-11-15 14:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0007'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'RESERVE', -1, 8, 7, NULL, TIMESTAMP '2026-11-20 16:00:00');
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'KUE-SIM-02'), (SELECT order_id FROM mrc_orders WHERE order_no = 'ORD-SIM-0007'),
    (SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'),
    'RELEASE', 1, 7, 8, 'Dilepas: transaksi dibatalkan', TIMESTAMP '2026-11-20 16:05:00');
-- SBK-SIM-01: 0 -> 20
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'SBK-SIM-01'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'),
    'IN', 20, 0, 20, 'Stok awal', TIMESTAMP '2026-11-06 10:00:00');
-- SBK-SIM-02: 0 -> 30
INSERT INTO mrc_stock_movements (product_id, order_id, actor_id, movement_type, qty, stock_before, stock_after, note, created_at)
  VALUES ((SELECT product_id FROM mrc_products WHERE sku = 'SBK-SIM-02'), NULL,
    (SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'),
    'IN', 30, 0, 30, 'Stok awal', TIMESTAMP '2026-11-06 10:05:00');
-- TMB-SIM-01 (jasa, track_stock = 0) dan KOPI-SIM-03 (nonaktif) tidak punya riwayat stok

-- =========================================================
-- 9. Notifikasi in-app
-- =========================================================
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan disetujui', 'Selamat, merchant Anda aktif dan QRIS statis siap dipakai.',
    '{"application_no":"REG-SIM-0001","status":"APPROVED"}', TIMESTAMP '2026-11-03 10:30:00', TIMESTAMP '2026-11-03 10:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan perlu revisi', 'Foto NIB terpotong, mohon unggah ulang.',
    '{"application_no":"REG-SIM-0002","status":"NEED_REVISION"}', TIMESTAMP '2026-11-03 18:40:00', TIMESTAMP '2026-11-03 14:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan disetujui', 'Selamat, merchant Anda aktif dan QRIS statis siap dipakai.',
    '{"application_no":"REG-SIM-0002","status":"APPROVED"}', TIMESTAMP '2026-11-04 12:00:00', TIMESTAMP '2026-11-04 11:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik3.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan disetujui', 'Selamat, merchant Anda aktif dan QRIS statis siap dipakai.',
    '{"application_no":"REG-SIM-0003","status":"APPROVED"}', NULL, TIMESTAMP '2026-11-06 09:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik4.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan terkirim', 'Pengajuan Anda masuk antrian verifikasi.',
    '{"application_no":"REG-SIM-0004","status":"SUBMITTED"}', TIMESTAMP '2026-11-28 14:01:00', TIMESTAMP '2026-11-28 14:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik5.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan perlu revisi', 'Foto KTP buram, mohon unggah ulang.',
    '{"application_no":"REG-SIM-0005","status":"NEED_REVISION"}', NULL, TIMESTAMP '2026-11-21 13:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik6.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan ditolak', 'Nama rekening tidak sesuai dengan KTP.',
    '{"application_no":"REG-SIM-0006","status":"REJECTED"}', TIMESTAMP '2026-11-16 15:10:00', TIMESTAMP '2026-11-16 15:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik7.sim@example.com'), 'APPLICATION_STATUS', 'Pengajuan sedang direview', 'Verifikator sedang memeriksa berkas Anda.',
    '{"application_no":"REG-SIM-0007","status":"IN_REVIEW"}', NULL, TIMESTAMP '2026-12-02 08:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'kasir1.sim@example.com'), 'PAYMENT_RECEIVED', 'Pembayaran QRIS diterima', 'ORD-SIM-0002 lunas Rp50.000.',
    '{"order_no":"ORD-SIM-0002","reference_no":"PAY-SIM-0002","amount":50000}', TIMESTAMP '2026-11-10 09:03:00', TIMESTAMP '2026-11-10 09:03:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'kasir2.sim@example.com'), 'PAYMENT_RECEIVED', 'Pembayaran QRIS diterima', 'ORD-SIM-0005 lunas Rp157.500.',
    '{"order_no":"ORD-SIM-0005","reference_no":"PAY-SIM-0005","amount":157500}', TIMESTAMP '2026-11-15 14:02:00', TIMESTAMP '2026-11-15 14:02:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik2.sim@example.com'), 'PAYMENT_RECEIVED', 'Pembayaran QRIS statis diterima', 'Rp25.000 masuk lewat QRIS statis.',
    '{"order_no":"ORD-SIM-0008","reference_no":"PAY-SIM-0008","amount":25000}', NULL, TIMESTAMP '2026-11-22 12:00:00');
INSERT INTO mrc_notifications (user_id, notif_type, title, body, data, read_at, created_at)
  VALUES ((SELECT user_id FROM mrc_users WHERE email = 'pemilik1.sim@example.com'), 'LOW_STOCK', 'Stok menipis', 'Roti Bakar Cokelat tersisa 3 porsi (batas 5).',
    '{"sku":"MKN-SIM-01","stock":3,"threshold":5}', NULL, TIMESTAMP '2026-11-10 08:15:00');

COMMIT;
