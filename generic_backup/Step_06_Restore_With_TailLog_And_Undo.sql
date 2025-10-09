/*=============================================================================
  File:     Step_06_Restore_With_TailLog_And_Undo.sql
  Purpose:  Restore Database พร้อม Tail-Log และ NORECOVERY (Maximum Flexibility)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Restore Sequence:
    1. RESTORE DATABASE (Full)      - File #1  - WITH NORECOVERY, REPLACE
    2. RESTORE DATABASE (Diff)      - File #9  - WITH NORECOVERY  
    3. RESTORE LOG                  - File #10 - WITH NORECOVERY
    4. RESTORE LOG                  - File #11 - WITH NORECOVERY
    5. RESTORE LOG (Tail-Log)       - TailLog  - WITH NORECOVERY
    6. RESTORE DATABASE WITH RECOVERY ⭐      - Final recovery
    
  Key Difference from Step_05:
    Step_05: RESTORE LOG tail-log WITH RECOVERY (ปิดตาย)
    Step_06: RESTORE LOG tail-log WITH NORECOVERY + RESTORE DATABASE WITH RECOVERY
             (ยืดหยุ่น สามารถ restore log เพิ่มหรือใช้ STANDBY ได้)
    
  Benefits:
    ✓ Zero data loss เหมือน Step_05
    ✓ สามารถ restore log backups เพิ่มเติมได้ (ก่อน final recovery)
    ✓ สามารถใช้ STANDBY เพื่อ query ข้อมูลก่อน final recovery
    ✓ Maximum flexibility สำหรับ point-in-time recovery
    
  Use Case:
    - Complex disaster recovery scenarios
    - ต้องการทดสอบหลาย recovery points
    - Forensic analysis
    - Compliance และ audit requirements
    
  Prerequisites:
    - รัน Step_01, Step_02, Step_03 ก่อน
    - มีไฟล์ backup ครบถ้วน
    
  STANDBY Mode (Optional):
    สามารถใช้ STANDBY แทน NORECOVERY เพื่อเปิด database เป็น read-only
    RESTORE LOG ... WITH STANDBY = 'D:\Backups\UNDO.dat';
=============================================================================*/

USE [master];
GO

-- ========================================
-- STEP 1: Restore Full Backup (File #1)
-- ========================================

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 1,
    NORECOVERY,
    REPLACE,
    STATS = 10;
GO

-- ========================================
-- STEP 2: Restore Differential Backup (File #9)
-- ========================================

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 9,
    NORECOVERY,
    STATS = 10;
GO

-- ========================================
-- STEP 3: Restore Transaction Log #10
-- ========================================

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 10,
    NORECOVERY,
    STATS = 10;
GO

-- ========================================
-- STEP 4: Restore Transaction Log #11
-- ========================================

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 11,
    NORECOVERY,              -- ยังไม่เสร็จ รอ tail-log
    STATS = 10;
GO

-- ========================================
-- STEP 5: Restore TAIL-LOG Backup (Still NORECOVERY)
-- ========================================

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\AdventureWorks_TailLog.bak' 
WITH  
    NORECOVERY,              -- Keep database in restoring state
    STATS = 10;
GO

/*
  ณ จุดนี้ database ยัง RESTORING
  
  ตัวเลือกที่มี:
  1. Restore log backups เพิ่มเติม (ถ้ามี)
  2. ใช้ WITH STANDBY เพื่อ query ข้อมูล
  3. ทำ final RECOVERY (ขั้นตอนถัดไป)
*/

-- ========================================
-- STEP 6: Final RECOVERY (Bring Database Online)
-- ========================================

RESTORE DATABASE [AdventureWorks] 
WITH RECOVERY;
GO

-- ========================================
-- Verification
-- ========================================

SELECT 
    name AS DatabaseName,
    state_desc AS State,
    recovery_model_desc AS RecoveryModel
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

SELECT TOP 7
    restore_date,
    CASE restore_type
        WHEN 'D' THEN 'Database'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS RestoreType
FROM msdb.dbo.restorehistory
WHERE destination_database_name = 'AdventureWorks'
ORDER BY restore_date DESC;
GO

USE AdventureWorks;
GO

-- ควรมี 'IT Auditor'
SELECT 
    ContactTypeID,
    Name,
    ModifiedDate
FROM Person.ContactType
WHERE Name = 'IT Auditor';
GO

-- ควรเห็น UPDATE ที่ 12:14 (from tail-log)
SELECT 
    COUNT(*) AS UpdatedRowsToday
FROM Person.Person
WHERE CAST(ModifiedDate AS DATE) = CAST(GETDATE() AS DATE);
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

/*
  Restore Summary:
    ✓ File #1      - Full (Saturday 22:00) - NORECOVERY
    ✓ File #9      - Differential (Tuesday 22:00) - NORECOVERY
    ✓ File #10     - Log (Wednesday 09:00) - NORECOVERY
    ✓ File #11     - Log (Wednesday 10:00) - NORECOVERY
    ✓ Tail-Log ⭐  - Tail-Log (Wednesday 12:30) - NORECOVERY
    ✓ Final Step   - RESTORE DATABASE WITH RECOVERY
    
  Recovery Point: Wednesday 12:30
  
  Data Status:
    ✓ Complete recovery with zero data loss
    ✓ All transactions recovered including tail-log
    ✓ Maximum flexibility approach used
    
  Database Status: ONLINE, READ-WRITE
  
  
  NORECOVERY vs RECOVERY vs STANDBY:
  
  WITH NORECOVERY:
    - Database อยู่ใน RESTORING state
    - สามารถ restore log backups เพิ่มได้
    - ไม่สามารถเข้าถึง database

  WITH RECOVERY:
    - Database เป็น ONLINE
    - ไม่สามารถ restore log backups เพิ่มได้
    - Fully accessible (read-write)

  WITH STANDBY = 'filename':
    - Database เป็น READ-ONLY
    - สามารถ query ข้อมูลได้
    - ยังสามารถ restore log backups เพิ่มได้
*/
