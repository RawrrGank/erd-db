-- Cek koneksi user project (jalankan dari SQL client sebagai WONDR_MERCHANT, koneksi WONDR_MERCHANT @ FREEPDB1)
-- Yang harus terlihat: login_sebagai = WONDR_MERCHANT, database = FREEPDB1, service = freepdb1,
-- dan daftar hak berisi DB_DEVELOPER_ROLE.
COLUMN login_sebagai FORMAT A16
COLUMN database      FORMAT A12
COLUMN service       FORMAT A12
COLUMN banner_full   FORMAT A85
COLUMN granted_role  FORMAT A20

SELECT USER AS login_sebagai,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS database,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service
FROM dual;

SELECT granted_role FROM user_role_privs ORDER BY granted_role;

SELECT banner_full FROM v$version;

-- Setelah db/00-run-all.sql dijalankan: 14 tabel MRC_* dan 5 view MRC_* ada di skema ini
SELECT object_type, COUNT(*) AS jumlah
FROM user_objects
WHERE object_name LIKE 'MRC\_%' ESCAPE '\' AND object_type IN ('TABLE', 'VIEW')
GROUP BY object_type
ORDER BY object_type;
