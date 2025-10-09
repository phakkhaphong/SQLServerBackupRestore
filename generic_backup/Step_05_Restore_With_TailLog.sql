/*=============================================================================
  File:     Step_05_Restore_With_TailLog.sql
  Purpose:  Restore Database พร้อม Tail-Log Backup (Zero Data Loss)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Restore Sequence:
    1. RESTORE DATABASE (Full)      - File #1  - WITH NORECOVERY, REPLACE
    2. RESTORE DATABASE (Diff)      - File #9  - WITH NORECOVERY  
    3. RESTORE LOG                  - File #10 - WITH NORECOVERY
    4. RESTORE LOG                  - File #11 - WITH NORECOVERY
    5. RESTORE LOG (Tail-Log) ⭐    - TailLog  - WITH RECOVERY ✓
    
  Data Recovery:
    ✓ จะกู้คืนข้อมูลทั้งหมด:
      - UPDATE Person.Person ที่ทำเวลา 12:14 ✓
      - Transactions ทั้งหมดจนถึงก่อน crash ✓
        
  Recovery Point:
    ✓ Database: Wednesday 12:30 (ก่อน crash ทันที) - Zero Data Loss
    
  Use Case:
    - Transaction log file ยังไม่เสียหาย
    - ต้องการกู้คืนข้อมูลทั้งหมด
    - Production environment ที่ต้องการ zero data loss
    
  Prerequisites:
    - รัน Step_01, Step_02, Step_03 ก่อน
    - มีไฟล์ D:\Backups\myDevice.bak
    - มีไฟล์ D:\Backups\AdventureWorks_TailLog.bak
    
  Compare With:
    Step_04: Without tail-log → มีข้อมูลสูญหาย ❌
    Step_05: With tail-log → Zero data loss ✓ (This script)
    Step_06: With UNDO → Zero data loss + Flexible ✓✓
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
-- STEP 5: Restore TAIL-LOG Backup (FINAL STEP)
-- ========================================
-- Tail-log มี UPDATE ที่ทำเวลา 12:14 (Critical!)

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\AdventureWorks_TailLog.bak' 
WITH  
    RECOVERY,                -- เสร็จสิ้น database พร้อมใช้งาน
    STATS = 10;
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

SELECT TOP 6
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

-- ตรวจสอบ: ควรมี 'IT Auditor'
SELECT 
    ContactTypeID,
    Name,
    ModifiedDate
FROM Person.ContactType
WHERE Name = 'IT Auditor';
GO

-- ตรวจสอบ ModifiedDate: ควรเห็น UPDATE ที่ 12:14 (NO DATA LOST!)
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
    ✓ File #1      - Full Backup (Saturday 22:00)
    ✓ File #9      - Differential (Tuesday 22:00)
    ✓ File #10     - Log (Wednesday 09:00)
    ✓ File #11     - Log (Wednesday 10:00)
    ✓ Tail-Log ⭐  - Tail-Log Backup (Wednesday 12:30) [FINAL]
    
  Recovery Point: Wednesday 12:30 (Before crash)
  
  Data Status:
    ✓ Complete: All data up to Wednesday 12:30
    ✓ Recovered: IT Auditor record
    ✓ Recovered: UPDATE Person.Person (Wednesday 12:14) 🎉
    ✓ NO DATA LOSS - Complete recovery!
    
  Database Status: ONLINE
*/
