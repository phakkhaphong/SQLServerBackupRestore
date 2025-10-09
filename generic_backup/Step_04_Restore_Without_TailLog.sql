/*=============================================================================
  File:     Step_04_Restore_Without_TailLog.sql
  Purpose:  Restore Database โดยไม่ใช้ Tail-Log Backup (มีข้อมูลสูญหาย)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Restore Sequence:
    1. RESTORE DATABASE (Full) - File #1  - WITH NORECOVERY, REPLACE
    2. RESTORE DATABASE (Diff)  - File #9  - WITH NORECOVERY  
    3. RESTORE LOG              - File #10 - WITH NORECOVERY
    4. RESTORE LOG              - File #11 - WITH RECOVERY ✓
    
  Data Loss:
    ❌ สูญเสีย: UPDATE Person.Person ที่ทำเวลา 12:14 (หลัง File #11)
    ❌ สูญเสีย: Transactions ระหว่าง 10:00 - 12:30
        
  Recovery Point:
    ✓ Database จะกลับไปที่: Wednesday 10:00 (หลัง log backup File #11)
    
  Use Case:
    - ไม่สามารถทำ tail-log backup ได้ (log file เสียหาย)
    - ยอมรับการสูญเสียข้อมูลบางส่วน
    
  Prerequisites:
    - รัน Step_01 และ Step_02 ก่อน
    - มีไฟล์ backup ที่ D:\Backups\myDevice.bak
    
  Compare With:
    Step_05: Restore พร้อม tail-log → Zero data loss
    Step_06: Restore แบบยืดหยุ่น → Zero data loss + Flexible
=============================================================================*/

USE [master];
GO

-- ========================================
-- STEP 1: Restore Full Backup (File #1)
-- ========================================

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 1,                -- Full backup (Saturday 22:00)
    NORECOVERY,              -- ยังไม่เสร็จ รอ restore differential และ log
    REPLACE,                 -- เขียนทับ database เดิม
    STATS = 10;
GO

-- ========================================
-- STEP 2: Restore Differential Backup (File #9)
-- ========================================
-- File #9 = Latest differential (Tuesday 22:00)
-- Contains all changes from File #1 to Tuesday 22:00

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 9,                -- Differential backup (Tuesday 22:00)
    NORECOVERY,
    STATS = 10;
GO

-- ========================================
-- STEP 3: Restore Transaction Log #10
-- ========================================

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 10,               -- Log backup (Wednesday 09:00)
    NORECOVERY,
    STATS = 10;
GO

-- ========================================
-- STEP 4: Restore Transaction Log #11 (FINAL - No Tail-Log)
-- ========================================

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 11,               -- Log backup (Wednesday 10:00) - LAST
    RECOVERY,                -- เสร็จสิ้น database พร้อมใช้งาน
    STATS = 10;
GO

-- ========================================
-- Verification
-- ========================================

-- ตรวจสอบสถานะ database
SELECT 
    name AS DatabaseName,
    state_desc AS State,
    recovery_model_desc AS RecoveryModel
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

-- ตรวจสอบ restore history
SELECT TOP 5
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

-- ตรวจสอบข้อมูล: ควรมี 'IT Auditor' (จาก File #9)
SELECT 
    ContactTypeID,
    Name,
    ModifiedDate
FROM Person.ContactType
WHERE Name = 'IT Auditor';
GO

-- ตรวจสอบ ModifiedDate: ไม่ควรเห็น UPDATE ที่ 12:14 (DATA LOST!)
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
    ✓ File #1  - Full Backup (Saturday 22:00)
    ✓ File #9  - Differential (Tuesday 22:00)
    ✓ File #10 - Log (Wednesday 09:00)
    ✓ File #11 - Log (Wednesday 10:00) [FINAL]
    
  Recovery Point: Wednesday 10:00
  
  Data Status:
    ✓ Recovered: All data up to Wednesday 10:00
    ✓ Recovered: IT Auditor record (Tuesday 22:00)
    ❌ LOST: UPDATE Person.Person (Wednesday 12:14)
    ❌ LOST: Transactions after Wednesday 10:00
    
  Database Status: ONLINE
*/
