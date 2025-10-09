/*=============================================================================
  File:     Step_02_Simulate_Backup_Schedule.sql
  Purpose:  จำลอง Backup Schedule และเตรียมสถานการณ์ Disaster Recovery
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Backup Timeline Simulation:
    Saturday  22:00 → Full Backup (File #1)
    Monday    09-11  → Transaction Log Backups (Files #2-4)
    Monday    22:00 → Differential Backup (File #5)
    Tuesday   09-11  → Transaction Log Backups (Files #6-8)
    Tuesday   22:00 → Differential Backup + INSERT 'IT Auditor' (File #9)
    Wednesday 09-10  → Transaction Log Backups (Files #10-11)
    Wednesday 12:14 → 🔥 UPDATE Person.Person (NOT backed up yet!)
    Wednesday 12:30 → 💥 DATABASE CRASH!
    
  What's NOT in Backup:
    ❌ UPDATE Person.Person at 12:14 (after File #11)
    → อยู่ใน transaction log แต่ยังไม่ถูก Backup (สูญหาย)
    → ต้องใช้ tail-log backup เพื่อกู้คืน
    
  Manual Steps After This Script:
    1. หยุด SQL Server Service
    2. ลบไฟล์ D:\Adv\AdventureWorks.mdf (จำลอง crash)
    3. เริ่ม SQL Server Service
    4. Database จะเป็น RECOVERY PENDING
    5. รัน Step_03_Backup_TailLog_After_Crash.sql
    
  Prerequisites:
    - รัน Step_01_Prepare_Database.sql ก่อน
=============================================================================*/

USE Master;
GO

-- ========================================
-- SATURDAY 22:00 - Full Backup (Baseline)
-- ========================================

BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    FORMAT,              -- สร้าง media set ใหม่
    INIT,                -- เขียนทับ backup ชุดแรก
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Full Backup',
    STATS = 10;
GO

-- ========================================
-- MONDAY 09:00-11:00 - Transaction Log Backups
-- ========================================

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

WAITFOR DELAY '00:00:10';  -- รอคอย 10 วินาที จำลองแทน 1 ชั่วโมง
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

WAITFOR DELAY '00:00:10'; -- รอคอย 10 วินาที จำลองแทน 1 ชั่วโมง
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

-- ========================================
-- MONDAY 22:00 - Differential Backup
-- ========================================

BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    DIFFERENTIAL,
    MEDIANAME = N'My Media';
GO

-- ========================================
-- TUESDAY 09:00-11:00 - Transaction Log Backups
-- ========================================

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

WAITFOR DELAY '00:00:10'; -- รอคอย 10 วินาที จำลองแทน 1 ชั่วโมง
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

WAITFOR DELAY '00:00:10'; -- รอคอย 10 วินาที จำลองแทน 1 ชั่วโมง
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

-- ========================================
-- TUESDAY 22:00 - Differential Backup + Transaction
-- ========================================

USE AdventureWorks;
GO

-- INSERT ข้อมูลใหม่เพื่อสร้าง transaction
INSERT INTO Person.ContactType([Name], [ModifiedDate])
VALUES ('IT Auditor', GETDATE());
GO

USE Master;
GO

-- Backup differential
BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    DIFFERENTIAL,
    MEDIANAME = N'My Media';
GO

-- ========================================
-- WEDNESDAY 09:00-10:00 - Transaction Log Backups
-- ========================================

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

WAITFOR DELAY '00:00:10';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH MEDIANAME = N'My Media';
GO

-- ========================================
-- WEDNESDAY 12:14 - Critical Transaction (ก่อน Crash)
-- ========================================

USE AdventureWorks;
GO

-- UPDATE ข้อมูลทั้งตาราง (transaction สำคัญที่ยังไม่ได้ backup!)
UPDATE Person.Person
SET ModifiedDate = GETDATE();
GO

USE Master;
GO

/*
═══════════════════════════════════════════════════════════════════════
  DATABASE CRASH SIMULATION - Manual Steps
═══════════════════════════════════════════════════════════════════════

  📅 WEDNESDAY 12:30 - DATABASE CRASH!
  
  ขั้นตอนที่ต้องทำ Manual:
  
  1. Stop SQL Server Service:
     PowerShell: Stop-Service -Name "MSSQLSERVER" -Force
     CMD:        net stop MSSQLSERVER
  
  2. ลบไฟล์ D:\Adv\AdventureWorks.mdf (จำลองการเสียหาย)
     PowerShell: Remove-Item "D:\Adv\AdventureWorks.mdf" -Force
     CMD:        del "D:\Adv\AdventureWorks.mdf"
  
  3. Start SQL Server Service:
     PowerShell: Start-Service -Name "MSSQLSERVER"
     CMD:        net start MSSQLSERVER
  
  4. ตรวจสอบสถานะ:
     SELECT name, state_desc FROM sys.databases WHERE name = 'AdventureWorks';
     ควรเห็น: RECOVERY_PENDING
  
  
  Backup Summary (File Numbers):
    File #1  - Full Backup (Saturday 22:00)
    File #2  - Log (Monday 09:00)
    File #3  - Log (Monday 10:00)
    File #4  - Log (Monday 11:00)
    File #5  - Differential (Monday 22:00)
    File #6  - Log (Tuesday 09:00)
    File #7  - Log (Tuesday 10:00)
    File #8  - Log (Tuesday 11:00)
    File #9  - Differential (Tuesday 22:00) + IT Auditor ⭐ Latest Diff
    File #10 - Log (Wednesday 09:00)
    File #11 - Log (Wednesday 10:00) ⭐ Latest Log Backup
  
  Critical Data NOT in Backup:
    🔥 UPDATE Person.Person at 12:14
    → อยู่ใน transaction log แต่ยัง NOT BACKED UP
    → ต้องทำ tail-log backup (Step_03) เพื่อกู้คืน
  
  
  ขั้นตอนถัดไป:
    หลังจำลอง crash แล้ว → รัน Step_03_Backup_TailLog_After_Crash.sql

═══════════════════════════════════════════════════════════════════════
*/
