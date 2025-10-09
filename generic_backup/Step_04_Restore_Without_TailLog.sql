/*=============================================================================
  File:     Step_04_Restore_Without_TailLog.sql
  Purpose:  Restore Database โดยไม่ใช้ Tail-Log Backup (Point-in-Time Recovery)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Restore database ไปยังจุดเวลาของ transaction log backup ครั้งสุดท้าย
    โดยไม่รวม tail-log backup
    
    Restore Sequence:
    1. RESTORE DATABASE (Full Backup) - File #1 - WITH NORECOVERY
    2. RESTORE DATABASE (Differential) - File #9 - WITH NORECOVERY  
    3. RESTORE LOG (Transaction Log)  - File #10 - WITH NORECOVERY
    4. RESTORE LOG (Transaction Log)  - File #11 - WITH RECOVERY ✓
    
  Data Loss:
    ⚠️  จะสูญเสียข้อมูล:
        - UPDATE Person.Person ที่ทำเวลา 12:14 (หลัง File #11)
        - Transactions อื่นๆ ระหว่าง 10:00 - 12:30
        
  Recovery Point:
    ✓  Database จะกลับไปที่สถานะ: Wednesday 10:00 (หลัง log backup File #11)
    
  Use Case:
    - ไม่สามารถทำ tail-log backup ได้ (log file เสียหาย)
    - ยอมรับการสูญเสียข้อมูลบางส่วน
    - ต้องการ restore เร็วที่สุด
    
  Prerequisites:
    - ต้องรัน Step_01 และ Step_02 ก่อน
    - มีไฟล์ backup ที่ D:\Backups\myDevice.bak
    
  Notes:
    - REPLACE option จะเขียนทับ database เดิม
    - NORECOVERY = database ยังไม่พร้อมใช้งาน รอ restore ขั้นถัดไป
    - RECOVERY = database พร้อมใช้งาน ไม่สามารถ restore เพิ่มได้
=============================================================================*/

USE [master];
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║          DATABASE RESTORE - Without Tail-Log Backup              ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';
PRINT '⚠️  WARNING: This restore will result in data loss!';
PRINT '    Lost data: Transactions after Wednesday 10:00 (File #11)';
PRINT '';
PRINT '📅 Recovery Target: Wednesday 10:00';
PRINT '';

-- ========================================
-- STEP 1: Restore Full Backup (File #1)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 1 of 4: Restoring FULL Backup (Saturday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 1,                -- Full backup (Saturday 22:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore differential และ log
    REPLACE,                 -- เขียนทับ database เดิม
    STATS = 10;              -- แสดง progress ทุก 10%
GO

PRINT '✓ STEP 1 Complete: Full backup restored';
PRINT '';
GO

-- ========================================
-- STEP 2: Restore Differential Backup (File #9)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 2 of 4: Restoring DIFFERENTIAL Backup (Tuesday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT 'Why File #9?';
PRINT '  - File #9 is the LAST differential backup';
PRINT '  - Contains all changes from File #1 to Tuesday 22:00';
PRINT '  - Faster than applying all log backups';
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
PRINT '';
GO

-- ========================================
-- STEP 3: Restore Transaction Log #10
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 3 of 4: Restoring TRANSACTION LOG (Wednesday 09:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 10,               -- Log backup (Wednesday 09:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore log backup สุดท้าย
    STATS = 10;
GO

PRINT '✓ STEP 3 Complete: Transaction log #10 restored';
PRINT '';
GO

-- ========================================
-- STEP 4: Restore Transaction Log #11 (FINAL)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 4 of 4: Restoring TRANSACTION LOG (Wednesday 10:00) - FINAL';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '⚠️  Using RECOVERY option - Database will be online after this';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 11,               -- Log backup (Wednesday 10:00) - LAST backup
    RECOVERY,                -- เสร็จสิ้น database พร้อมใช้งาน
    STATS = 10;
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║              ✓ DATABASE RESTORE COMPLETED SUCCESSFULLY           ║';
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

-- ดูข้อมูล restore ล่าสุด
SELECT TOP 5
    restore_history_id,
    restore_date,
    restore_type,
    CASE restore_type
        WHEN 'D' THEN 'Database'
        WHEN 'F' THEN 'File'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS RestoreTypeDescription,
    user_name,
    backup_set_id
FROM msdb.dbo.restorehistory
WHERE destination_database_name = 'AdventureWorks'
ORDER BY restore_date DESC;
GO

PRINT '';
PRINT '3. Check Data - Person.ContactType:';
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
PRINT '4. Check Data - Person.Person ModifiedDate:';
PRINT '   (Should NOT reflect Wednesday 12:14 UPDATE - DATA LOST!)';
GO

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
PRINT 'Restore Chain:';
PRINT '  ✓ File #1  - Full Backup (Saturday 22:00)';
PRINT '  ✓ File #9  - Differential Backup (Tuesday 22:00)';
PRINT '  ✓ File #10 - Log Backup (Wednesday 09:00)';
PRINT '  ✓ File #11 - Log Backup (Wednesday 10:00) [FINAL]';
PRINT '';
PRINT 'Recovery Point: Wednesday 10:00';
PRINT '';
PRINT 'Data Status:';
PRINT '  ✓ Recovered: All data up to Wednesday 10:00';
PRINT '  ✓ Recovered: IT Auditor record (Tuesday 22:00)';
PRINT '  ❌ LOST: UPDATE Person.Person (Wednesday 12:14)';
PRINT '  ❌ LOST: Any transactions after Wednesday 10:00';
PRINT '';
PRINT 'Database Status: ONLINE and ready for use';
PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

/*
═══════════════════════════════════════════════════════════════════════
  COMPARISON WITH OTHER RESTORE OPTIONS
═══════════════════════════════════════════════════════════════════════

This Script (Step_04):
  ✗ Does NOT use tail-log backup
  ✗ Data loss: Transactions after File #11
  ✓ Simple and fast
  ✓ Good when log file is damaged

Step_05 (With Tail-Log):
  ✓ Uses tail-log backup
  ✓ NO data loss - recovers UPDATE at 12:14
  ✗ Requires transaction log file to be intact
  ✓ Best for complete recovery

Step_06 (With Tail-Log + UNDO):
  ✓ Uses tail-log backup
  ✓ NO data loss
  ✓ Can apply more log backups later
  ✗ More complex
  ✓ Maximum flexibility

═══════════════════════════════════════════════════════════════════════
*/

