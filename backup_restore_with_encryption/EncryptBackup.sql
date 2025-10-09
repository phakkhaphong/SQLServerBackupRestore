/*=============================================================================
  File:     EncryptBackup.sql
  Purpose:  Backup Database ด้วยการเข้ารหัส (Encrypted Backup)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Backup database โดยใช้ AES_256 encryption พร้อม certificate
    
  Prerequisites:
    - รัน CreateDMK_and_CertificateForEncryptBackup.sql ก่อน
    - Certificate BACKUP_Cert ต้องมีอยู่ใน master database
    
  Important:
    - ไฟล์ backup จะถูกเข้ารหัส ไม่สามารถ restore โดยไม่มี certificate
    - ต้องมีไฟล์ certificate สำหรับ restore บน instance อื่น
    
  Algorithms รองรับ: AES_128, AES_192, AES_256 (แนะนำ), TRIPLE_DES_3KEY
=============================================================================*/

-- Backup database ด้วยการเข้ารหัส AES_256
BACKUP DATABASE [AdventureWorks] 
TO [Dev02], [Dev03], [Dev01] 
WITH 
    FORMAT, 
    INIT,  
    MEDIANAME = N'myMedia',
    ENCRYPTION(ALGORITHM = AES_256, SERVER CERTIFICATE = [BACKUP_Cert]);
GO
