/*=============================================================================
  File:     Step_05_Restore_With_TailLog.sql
  Purpose:  Restore Database พร้อม Tail-Log Backup (Complete Recovery - No Data Loss)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Restore database โดยรวม tail-log backup เพื่อกู้คืนข้อมูลให้ได้มากที่สุด
    ไม่มีการสูญเสียข้อมูลเลย (Zero Data Loss Recovery)
    
    Restore Sequence:
    1. RESTORE DATABASE (Full Backup)      - File #1  - WITH NORECOVERY
    2. RESTORE DATABASE (Differential)     - File #9  - WITH NORECOVERY  
    3. RESTORE LOG (Transaction Log)       - File #10 - WITH NORECOVERY
    4. RESTORE LOG (Transaction Log)       - File #11 - WITH NORECOVERY
    5. RESTORE LOG (Tail-Log Backup) ⭐    - TailLog  - WITH RECOVERY ✓
    
  Data Recovery:
    ✓  จะกู้คืนข้อมูลทั้งหมด รวมถึง:
        - UPDATE Person.Person ที่ทำเวลา 12:14 ✓
        - Transactions ทั้งหมดจนถึงก่อน crash ✓
        
  Recovery Point:
    ✓  Database จะกลับไปที่สถานะ: Wednesday 12:30 (ก่อน crash ทันที)
    ✓  Zero Data Loss - ไม่มีข้อมูลสูญหาย
    
  Use Case:
    - Transaction log file ยังไม่เสียหาย
    - ต้องการกู้คืนข้อมูลทั้งหมด (critical transactions)
    - Production environment ที่ต้องการ zero data loss
    
  Prerequisites:
    - ต้องรัน Step_01, Step_02 และ Step_03 ก่อน
    - มีไฟล์ D:\Backups\myDevice.bak (regular backups)
    - มีไฟล์ D:\Backups\AdventureWorks_TailLog.bak (tail-log)
    
  Comparison:
    Step_04 (Without Tail-Log): สูญเสียข้อมูลหลัง 10:00 ❌
    Step_05 (With Tail-Log):    ไม่สูญเสียข้อมูล ✓
    Step_06 (With UNDO):        ไม่สูญเสียข้อมูล + ยืดหยุ่นสูง ✓✓
=============================================================================*/

USE [master];
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║       DATABASE RESTORE - With Tail-Log (Zero Data Loss)          ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';
PRINT '✓ This restore includes TAIL-LOG backup';
PRINT '✓ All transactions will be recovered (NO DATA LOSS)';
PRINT '';
PRINT '📅 Recovery Target: Wednesday 12:30 (Before crash)';
PRINT '';

-- ========================================
-- STEP 1: Restore Full Backup (File #1)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 1 of 5: Restoring FULL Backup (Saturday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 1,                -- Full backup (Saturday 22:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore ขั้นถัดไป
    REPLACE,                 -- เขียนทับ database เดิม
    STATS = 10;
GO

PRINT '✓ STEP 1 Complete: Full backup restored';
PRINT '  Base: All data as of Saturday 22:00';
PRINT '';
GO

-- ========================================
-- STEP 2: Restore Differential Backup (File #9)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 2 of 5: Restoring DIFFERENTIAL Backup (Tuesday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT 'Differential Info:';
PRINT '  - Covers: Saturday 22:00 → Tuesday 22:00';
PRINT '  - Includes: IT Auditor INSERT';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 9,                -- Differential backup (Tuesday 22:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore log backups
    STATS = 10;
GO

PRINT '✓ STEP 2 Complete: Differential backup restored';
PRINT '  Current: All data as of Tuesday 22:00';
PRINT '';
GO

-- ========================================
-- STEP 3: Restore Transaction Log #10
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 3 of 5: Restoring TRANSACTION LOG #1 (Wednesday 09:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 10,               -- Log backup (Wednesday 09:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore log ถัดไป
    STATS = 10;
GO

PRINT '✓ STEP 3 Complete: Transaction log #10 restored';
PRINT '  Current: All data as of Wednesday 09:00';
PRINT '';
GO

-- ========================================
-- STEP 4: Restore Transaction Log #11
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 4 of 5: Restoring TRANSACTION LOG #2 (Wednesday 10:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '⚠️  NOTE: This is NOT the final step!';
PRINT '   We still need to restore TAIL-LOG backup';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 11,               -- Log backup (Wednesday 10:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore tail-log
    STATS = 10;
GO

PRINT '✓ STEP 4 Complete: Transaction log #11 restored';
PRINT '  Current: All data as of Wednesday 10:00';
PRINT '';
GO

-- ========================================
-- STEP 5: Restore TAIL-LOG Backup (FINAL STEP)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 5 of 5: Restoring TAIL-LOG Backup (Wednesday 12:30) - FINAL';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '⭐ TAIL-LOG BACKUP - Critical Recovery Step!';
PRINT '   This backup contains:';
PRINT '     • UPDATE Person.Person (12:14) - 🔥 CRITICAL DATA';
PRINT '     • All transactions between 10:00 and 12:30';
PRINT '';
PRINT '⚠️  Using RECOVERY option - Database will be online after this';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\AdventureWorks_TailLog.bak' 
WITH  
    RECOVERY,                -- เสร็จสิ้น database พร้อมใช้งาน
    STATS = 10;
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║         ✓ DATABASE RESTORE COMPLETED - ZERO DATA LOSS!           ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';

-- ========================================
-- Verification - ตรวจสอบผลลัพธ์
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '  VERIFICATION RESULTS';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

-- ตรวจสอบสถานะ database
PRINT '1. Database Status:';
GO

SELECT 
    name AS DatabaseName,
    state_desc AS State,
    recovery_model_desc AS RecoveryModel,
    user_access_desc AS UserAccess
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

PRINT '';
PRINT '2. Last Restore Information:';
GO

SELECT TOP 6
    restore_history_id,
    restore_date,
    CASE restore_type
        WHEN 'D' THEN 'Database'
        WHEN 'F' THEN 'File'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS RestoreType,
    user_name,
    backup_set_id
FROM msdb.dbo.restorehistory
WHERE destination_database_name = 'AdventureWorks'
ORDER BY restore_date DESC;
GO

PRINT '';
PRINT '3. ✓ Check Data - Person.ContactType:';
PRINT '   (Should have ''IT Auditor'' from Tuesday 22:00)';
GO

USE AdventureWorks;
GO

SELECT 
    ContactTypeID,
    Name,
    ModifiedDate
FROM Person.ContactType
WHERE Name = 'IT Auditor';
GO

PRINT '';
PRINT '4. ✓ Check Data - Person.Person ModifiedDate:';
PRINT '   (Should reflect Wednesday 12:14 UPDATE - NO DATA LOST!)';
PRINT '   (ModifiedDate should be recent)';
GO

-- นับจำนวน rows ที่ถูก UPDATE
DECLARE @UpdatedRows INT;
SELECT @UpdatedRows = COUNT(*)
FROM Person.Person
WHERE CAST(ModifiedDate AS DATE) = CAST(GETDATE() AS DATE);

PRINT '';
PRINT '   Updated Rows: ' + CAST(@UpdatedRows AS NVARCHAR(10));

SELECT TOP 5
    BusinessEntityID,
    FirstName,
    LastName,
    ModifiedDate
FROM Person.Person
ORDER BY BusinessEntityID;
GO

USE Master;
GO

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '  RESTORE SUMMARY';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT 'Complete Restore Chain:';
PRINT '  ✓ File #1      - Full Backup (Saturday 22:00)';
PRINT '  ✓ File #9      - Differential Backup (Tuesday 22:00)';
PRINT '  ✓ File #10     - Log Backup (Wednesday 09:00)';
PRINT '  ✓ File #11     - Log Backup (Wednesday 10:00)';
PRINT '  ✓ Tail-Log ⭐  - Tail-Log Backup (Wednesday 12:30) [FINAL]';
PRINT '';
PRINT 'Recovery Point: Wednesday 12:30 (Before crash)';
PRINT '';
PRINT 'Data Status:';
PRINT '  ✓ Recovered: All data up to Wednesday 12:30';
PRINT '  ✓ Recovered: IT Auditor record (Tuesday 22:00)';
PRINT '  ✓ Recovered: UPDATE Person.Person (Wednesday 12:14) 🎉';
PRINT '  ✓ NO DATA LOSS - Complete recovery achieved!';
PRINT '';
PRINT 'Database Status: ONLINE and ready for use';
PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

/*
═══════════════════════════════════════════════════════════════════════
  TAIL-LOG BACKUP - Why It Matters
═══════════════════════════════════════════════════════════════════════

Without Tail-Log (Step_04):
  Saturday 22:00  →  [Full Backup]
  Tuesday 22:00   →  [Differential]
  Wednesday 10:00 →  [Log Backup #11] ← Recovery stops here
  Wednesday 12:14 →  UPDATE (LOST! ❌)
  Wednesday 12:30 →  CRASH

With Tail-Log (Step_05 - This Script):
  Saturday 22:00  →  [Full Backup]
  Tuesday 22:00   →  [Differential]
  Wednesday 10:00 →  [Log Backup #11]
  Wednesday 12:14 →  UPDATE (IN TAIL-LOG)
  Wednesday 12:30 →  CRASH
  Wednesday 12:35 →  [Tail-Log Backup] ← Captures UPDATE! ✓
  
Result: NO DATA LOSS! 🎉

═══════════════════════════════════════════════════════════════════════
  WHEN TO USE TAIL-LOG BACKUP
═══════════════════════════════════════════════════════════════════════

Always use Tail-Log Backup when:
  ✓ Transaction log file is intact
  ✓ Database is in FULL or BULK_LOGGED recovery
  ✓ You need to minimize data loss
  ✓ Compliance requires complete recovery
  ✓ Production critical systems

Cannot use Tail-Log Backup when:
  ✗ Transaction log file is damaged/lost
  ✗ Database is in SIMPLE recovery model
  ✗ Log chain is broken

═══════════════════════════════════════════════════════════════════════
  BEST PRACTICES
═══════════════════════════════════════════════════════════════════════

1. Always try to backup tail-log first in disaster scenarios
2. Store tail-log backup separately from regular backups
3. Test your restore procedures regularly
4. Document your backup/restore procedures
5. Monitor transaction log size to ensure backups complete
6. Keep transaction log on separate drive from data files
7. Maintain backup retention policy
8. Test restore on different servers

═══════════════════════════════════════════════════════════════════════
*/

