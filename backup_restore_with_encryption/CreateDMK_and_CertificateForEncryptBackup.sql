/*=============================================================================
  File:     CreateDMK_and_CertificateForEncryptBackup.sql
  Purpose:  สร้าง Database Master Key (DMK) และ Certificate สำหรับ Encrypted Backup
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    1. สร้าง Database Master Key (DMK) ใน master database
    2. สร้าง Certificate สำหรับการเข้ารหัส backup
    3. Backup Certificate และ Private Key ออกมาเป็นไฟล์
    
  Prerequisites:
    สร้าง folder ก่อน: mkdir D:\CERT
    
  Important:
    - เก็บไฟล์ certificate แยกจาก backup files
    - เก็บ certificate backup ไว้หลายที่
    - จำรหัสผ่านทั้ง DMK และ Certificate
    - ถ้าสูญหาย จะไม่สามารถ restore encrypted backup ได้!
    
  Next Step:
    รัน EncryptBackup.sql
=============================================================================*/

USE master;
GO

-- สร้าง Database Master Key (DMK)
-- ⚠️ เปลี่ยนรหัสผ่านให้แข็งแรงและจดจำไว้
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'fhfhhhUIO&*&hjk908';
GO

-- สร้าง Certificate สำหรับเข้ารหัส backup
CREATE CERTIFICATE BACKUP_Cert 
WITH SUBJECT = 'Backup certificate';
GO

-- Backup Certificate และ Private Key ออกมาเป็นไฟล์
-- ไฟล์เหล่านี้จำเป็นสำหรับ restore บน instance อื่น
BACKUP CERTIFICATE BACKUP_Cert
TO FILE = 'D:\CERT\BACKUP_Cert.bak'
WITH PRIVATE KEY 
(
    FILE = 'D:\CERT\BACKUP_Cert_pk.bak',
    ENCRYPTION BY PASSWORD = '*R8vkULA5aKhp3ekGg1o3'  -- จดจำรหัสนี้!
);
GO

-- Verification (Optional)
SELECT 
    name,
    subject,
    start_date,
    expiry_date
FROM sys.certificates
WHERE name = 'BACKUP_Cert';
GO
