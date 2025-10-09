/*=============================================================================
  File:     Step_03_Backup_TailLog_After_Crash.sql
  Purpose:  Backup Tail-Log หลังจาก Database Crash เพื่อกู้คืนข้อมูลล่าสุด
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Tail-Log Backup คือการ backup transaction log ที่เหลืออยู่หลังจาก
    database crash หรือเกิดปัญหา เพื่อกู้คืนข้อมูลให้ได้มากที่สุด
    
    ใช้ในสถานการณ์:
    - Database ไฟล์เสียหาย (.mdf สูญหาย)
    - ต้องการกู้คืน transactions ที่ยังไม่ได้ backup
    - Database อยู่ในสถานะ SUSPECT หรือ RECOVERY PENDING
    
  Important Notes:
    ⚠️  Tail-Log Backup จะทำได้ก็ต่อเมื่อ:
        - Transaction Log file (.ldf) ยังไม่เสียหาย
        - Database อยู่ใน FULL หรือ BULK_LOGGED recovery model
        - ใช้ option CONTINUE_AFTER_ERROR หรือ NO_TRUNCATE
        
    ✓  ข้อมูลที่จะได้กู้คืน:
        - UPDATE ที่ทำเวลา 12:14 (หลัง log backup ครั้งสุดท้าย)
        - Transactions อื่นๆ ที่ยังไม่ได้ backup
        
  Prerequisites:
    - Database ต้องอยู่ในสถานะ crash หรือ offline
    - Transaction log file ต้องไม่เสียหาย
    - ต้องรัน Step_02_Simulate_Backup_Schedule.sql และจำลอง crash แล้ว
    
  Next Steps:
    - รัน Step_05_Restore_With_TailLog.sql หรือ Step_06_Restore_With_TailLog_And_Undo.sql
=============================================================================*/

USE Master;
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║              TAIL-LOG BACKUP - Disaster Recovery Step            ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';
PRINT '📅 WEDNESDAY 12:35 - Emergency Tail-Log Backup';
PRINT '';

-- ========================================
-- ตรวจสอบสถานะ Database ก่อน Backup
-- ========================================

PRINT '🔍 Checking database status...';
GO

SELECT 
    name AS DatabaseName,
    state_desc AS CurrentState,
    recovery_model_desc AS RecoveryModel,
    log_reuse_wait_desc AS LogReuseWait
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

PRINT '';
PRINT '⚠️  Expected State: RECOVERY_PENDING or SUSPECT';
PRINT '⚠️  If state is ONLINE, you need to simulate crash first!';
PRINT '';
GO

-- ========================================
-- TAIL-LOG BACKUP with CONTINUE_AFTER_ERROR
-- ========================================

PRINT '💾 Starting Tail-Log Backup...';
PRINT '   Using CONTINUE_AFTER_ERROR to bypass database state checks';
PRINT '';
GO

-- Backup tail-log แม้ว่า database จะไม่สามารถเข้าถึงได้
BACKUP LOG [AdventureWorks]
TO DISK = N'D:\Backups\AdventureWorks_TailLog.bak'
WITH 
    CONTINUE_AFTER_ERROR,    -- บังคับ backup แม้ database จะมีปัญหา
    NO_TRUNCATE,             -- ไม่ truncate log (เพราะ database ไม่ online)
    NAME = N'AdventureWorks-Tail-Log Backup',
    DESCRIPTION = N'Emergency tail-log backup after crash - Wednesday 12:35',
    STATS = 10,
    FORMAT;                  -- สร้างไฟล์ใหม่
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║                  ✓ TAIL-LOG BACKUP SUCCESSFUL                    ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';

-- ========================================
-- แสดงข้อมูล Backup Set
-- ========================================

PRINT '📊 Backup Information:';
PRINT '';
GO

-- ดูข้อมูล backup set ที่เพิ่งสร้าง
SELECT TOP 1
    backup_set_id,
    database_name,
    type AS BackupType,
    CASE type
        WHEN 'D' THEN 'Full Database'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Transaction Log'
    END AS BackupTypeDescription,
    backup_start_date,
    backup_finish_date,
    DATEDIFF(SECOND, backup_start_date, backup_finish_date) AS DurationSeconds,
    backup_size / 1024.0 / 1024.0 AS BackupSizeMB,
    physical_device_name
FROM msdb.dbo.backupset bs
INNER JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE database_name = 'AdventureWorks'
ORDER BY backup_finish_date DESC;
GO

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '  RECOVERY OPTIONS - เลือกวิธีการ Restore';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '✓ Option 1: Restore พร้อม Tail-Log (กู้คืนข้อมูลทั้งหมด)';
PRINT '   รัน: Step_05_Restore_With_TailLog.sql';
PRINT '   ผลลัพธ์: จะได้ UPDATE ที่ทำเวลา 12:14 กลับมาด้วย';
PRINT '';
PRINT '✓ Option 2: Restore พร้อม Tail-Log + UNDO (ยืดหยุ่นสูงสุด)';
PRINT '   รัน: Step_06_Restore_With_TailLog_And_Undo.sql';
PRINT '   ผลลัพธ์: สามารถ restore log backups เพิ่มเติมได้ภายหลัง';
PRINT '';
PRINT '❌ Option 3: Restore โดยไม่ใช้ Tail-Log (สูญเสียข้อมูลบางส่วน)';
PRINT '   รัน: Step_04_Restore_Without_TailLog.sql';
PRINT '   ผลลัพธ์: สูญเสีย UPDATE ที่ทำเวลา 12:14';
PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

-- ========================================
-- ข้อมูลเพิ่มเติมเกี่ยวกับ Tail-Log Backup
-- ========================================

PRINT '📚 TAIL-LOG BACKUP - Additional Information:';
PRINT '';
PRINT 'Options Used:';
PRINT '  • CONTINUE_AFTER_ERROR - ใช้เมื่อ database ไม่สามารถเข้าถึงได้';
PRINT '  • NO_TRUNCATE - เก็บ log ไว้ใน transaction log file';
PRINT '';
PRINT 'Alternative Options:';
PRINT '  • WITH NORECOVERY - ใช้เมื่อวางแผนจะ restore ทันที';
PRINT '  • WITH STANDBY - ใช้เมื่อต้องการให้ database เป็น read-only';
PRINT '';
PRINT 'Best Practices:';
PRINT '  1. ทำ tail-log backup ทันทีเมื่อพบปัญหา';
PRINT '  2. เก็บไฟล์ tail-log แยกจาก backup หลัก';
PRINT '  3. ตรวจสอบว่า transaction log file ไม่เสียหาย';
PRINT '  4. Document เวลาที่เกิดปัญหาและ actions ที่ทำ';
PRINT '';
GO

/*
═══════════════════════════════════════════════════════════════════════
  TROUBLESHOOTING TIPS
═══════════════════════════════════════════════════════════════════════

Error: "The tail of the log for the database has not been backed up"
Solution: นี่คือสิ่งที่เรากำลังทำอยู่! รันสคริปต์นี้

Error: "Cannot open database 'AdventureWorks' - it is in the middle of a restore"
Solution: รอให้กระบวนการ restore เสร็จสิ้นก่อน

Error: "BACKUP LOG cannot be performed because there is no current database backup"
Solution: ต้องมี full backup อย่างน้อย 1 ครั้งก่อน (เรามีอยู่แล้วจาก Step 2)

Error: "The log in this backup set begins at LSN xxx, which is too recent"
Solution: Restore order ไม่ถูกต้อง ต้อง restore ตาม LSN sequence

═══════════════════════════════════════════════════════════════════════
*/

