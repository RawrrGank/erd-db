-- Setup user database project Wondr Merchant di FREEPDB1
-- User WONDR_MERCHANT adalah pemilik semua tabel, view, dan index MRC_* (skema project).
-- Jalankan sebagai SYSDBA di dalam container (bukan dari SQL Developer):
--   docker cp setup/01-wondr-merchant.sql oracle-alp:/tmp/01-wondr-merchant.sql
--   docker exec -it oracle-alp sqlplus / as sysdba "@/tmp/01-wondr-merchant.sql"
-- Aman dijalankan ulang: tablespace dan user hanya dibuat kalau belum ada; password diganti dengan yang baru diketik.
SET VERIFY OFF FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE
-- Berhenti kalau dijalankan dari SQL client sebagai user biasa, bukan SYSDBA di terminal
BEGIN
  IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'SYS' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Script admin: jalankan lewat terminal dengan docker exec ... as sysdba, bukan dari SQL client.');
  END IF;
END;
/
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON

ACCEPT wm_pwd CHAR PROMPT 'Password baru untuk WONDR_MERCHANT: ' HIDE

-- Tablespace USERS untuk data project (image Oracle Free versi lite belum menyediakannya di FREEPDB1)
DECLARE
  v_dir   VARCHAR2(400);
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_tablespaces WHERE tablespace_name = 'USERS';
  IF v_count = 0 THEN
    SELECT REGEXP_SUBSTR(file_name, '^.*/') INTO v_dir
      FROM dba_data_files WHERE tablespace_name = 'SYSTEM' FETCH FIRST 1 ROW ONLY;
    EXECUTE IMMEDIATE 'CREATE TABLESPACE users DATAFILE ''' || v_dir || 'users01.dbf'''
                   || ' SIZE 100M AUTOEXTEND ON NEXT 50M MAXSIZE 2G';
    DBMS_OUTPUT.PUT_LINE('Tablespace USERS dibuat.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('Tablespace USERS sudah ada.');
  END IF;
END;
/

CREATE USER IF NOT EXISTS wondr_merchant IDENTIFIED BY "&wm_pwd"
  DEFAULT TABLESPACE users QUOTA UNLIMITED ON users;
ALTER USER wondr_merchant IDENTIFIED BY "&wm_pwd" ACCOUNT UNLOCK;

-- Hak yang dibutuhkan skema project: login, membuat tabel (termasuk kolom IDENTITY dan index),
-- view, sequence, prosedur dan trigger untuk job kedaluwarsa QRIS, serta DBMS_STATS/EXPLAIN PLAN di skema sendiri.
GRANT DB_DEVELOPER_ROLE TO wondr_merchant;

SET FEEDBACK ON
COLUMN username FORMAT A16
COLUMN default_tablespace FORMAT A20
COLUMN account_status FORMAT A16
SELECT username, default_tablespace, account_status FROM dba_users WHERE username = 'WONDR_MERCHANT';
PROMPT Setup WONDR_MERCHANT selesai.
EXIT
