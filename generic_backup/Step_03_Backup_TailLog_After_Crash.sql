/*=============================================================================
  File:     Step_03_Backup_TailLog_After_Crash.sql
  Purpose:  Backup Tail-Log หลังจาก Database Crash
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Tail-Log Backup = backup transaction log ที่เหลืออยู่หลัง database crash
    เพื่อกู้คืนข้อมูลให้ได้มากที่สุด (Zero Data Loss)
    
  When to Use:
    - Database ไฟล์เสียหาย (.mdf สูญหาย)
    - Database อยู่ในสถานะ SUSPECT หรือ RECOVERY PENDING
    - ต้องการกู้คืน transactions ที่ยังไม่ได้ backup
    
  Requirements:
    - Transaction Log file (.ldf) ต้องไม่เสียหาย
    - Database อยู่ใน FULL หรือ BULK_LOGGED recovery model
    - ใช้ option CONTINUE_AFTER_ERROR หรือ NO_TRUNCATE
    
  Prerequisites:
    - รัน Step_01 และ Step_02 ก่อน
    - จำลอง crash แล้ว (ลบไฟล์ .mdf, database เป็น RECOVERY PENDING)
    
  What Will Be Recovered:
    ✓ UPDATE ที่ทำเวลา 12:14 (หลัง log backup ครั้งสุดท้าย)
    ✓ Transactions ทั้งหมดจนถึงก่อน crash
    
  Next Steps:
    เลือก 1 จาก 3:
    - Step_04: Restore โดยไม่ใช้ tail-log (มีข้อมูลสูญหาย)
    - Step_05: Restore พร้อม tail-log (แนะนำ - zero data loss)
    - Step_06: Restore แบบยืดหยุ่น (advanced - zero data loss + flexible)
=============================================================================*/

USE Master;
GO

-- ========================================
-- Backup Tail-Log with CONTINUE_AFTER_ERROR
-- ========================================
-- ใช้ CONTINUE_AFTER_ERROR เพื่อ bypass database state checks
-- ใช้ NO_TRUNCATE เพราะ database ไม่ online

BACKUP LOG [AdventureWorks]
TO DISK = N'D:\Backups\AdventureWorks_TailLog.bak'
WITH 
    CONTINUE_AFTER_ERROR,    -- บังคับ backup แม้ database มีปัญหา
    NO_TRUNCATE,             -- ไม่ truncate log (เพราะ database offline)
    NAME = N'AdventureWorks-Tail-Log Backup',
    STATS = 10,
    FORMAT;
GO

-- Verification (Optional)
SELECT TOP 1
    backup_set_id,
    database_name,
    type AS BackupType,
    backup_start_date,
    backup_finish_date,
    backup_size / 1024.0 / 1024.0 AS BackupSizeMB
FROM msdb.dbo.backupset
WHERE database_name = 'AdventureWorks'
ORDER BY backup_finish_date DESC;
GO

/*
  ขั้นตอนถัดไป - เลือก 1 ใน 3:
  
  Option 1: Step_04_Restore_Without_TailLog.sql
    - ไม่ใช้ tail-log backup
    - มีข้อมูลสูญหาย (UPDATE at 12:14)
    - RTO: เร็วที่สุด
  
  Option 2: Step_05_Restore_With_TailLog.sql (แนะนำ)
    - ใช้ tail-log backup
    - Zero data loss
    - RTO: ปานกลาง
  
  Option 3: Step_06_Restore_With_TailLog_And_Undo.sql
    - ใช้ tail-log + NORECOVERY
    - Zero data loss + Maximum flexibility
    - RTO: ปานกลาง
*/
