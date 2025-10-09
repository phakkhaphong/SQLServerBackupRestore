/*=============================================================================
  File:     RESTORECertificateOtherInstance.sql
  Purpose:  Restore Certificate บน SQL Server Instance อื่น
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Restore certificate และ private key จากไฟล์ไปยัง instance อื่น
    จำเป็นสำหรับการ restore encrypted backup บนเครื่องอื่น
    
  Prerequisites:
    - Copy ไฟล์ BACKUP_Cert.bak และ BACKUP_Cert_pk.bak ไปยัง destination server
    - วางไฟล์ที่ D:\CERT\ (หรือ path ที่กำหนด)
    - รู้รหัสผ่าน private key (ที่ใช้ใน ENCRYPTION BY PASSWORD)
    
  Important:
    - Master Key บน destination instance สามารถใช้รหัสผ่านต่างจาก source ได้
    - รหัสผ่าน DECRYPTION ต้องตรงกับรหัสที่ใช้ ENCRYPTION private key
    
  Next Step:
    Restore encrypted backup ตามปกติ
=============================================================================*/

USE master;
GO

-- สร้าง Master Key บน destination instance (ถ้ายังไม่มี)
-- รหัสผ่านนี้ไม่จำเป็นต้องเหมือนกับ source instance
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'fhgjhfghgjkhg^&*%&^7889';
GO

-- Restore Certificate จากไฟล์
CREATE CERTIFICATE BACKUP_cert 
FROM FILE = 'D:\CERT\BACKUP_Cert.bak'
WITH PRIVATE KEY 
(
    FILE = 'D:\CERT\BACKUP_Cert_pk.bak',
    DECRYPTION BY PASSWORD = '*R8vkULA5aKhp3ekGg1o3'  -- ต้องตรงกับรหัสที่ใช้ encrypt
);
GO

-- Verification (Optional)
SELECT 
    name,
    subject,
    pvt_key_encryption_type_desc
FROM sys.certificates
WHERE name = 'BACKUP_cert';
GO
