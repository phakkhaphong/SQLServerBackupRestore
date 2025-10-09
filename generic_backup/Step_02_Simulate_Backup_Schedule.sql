/*=============================================================================
  File:     Step_02_Simulate_Backup_Schedule.sql
  Purpose:  จำลอง Backup Schedule แบบจริงและเตรียมสถานการณ์สำหรับ Disaster Recovery
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    จำลองตาราง backup schedule ตามแบบ production environment:
    - Full Backup ทุกวันเสาร์ 22:00 น.
    - Differential Backup ทุกวันจันทร์-ศุกร์ 22:00 น.
    - Transaction Log Backup ทุก 1 ชั่วโมง (9:00-18:00)
    
  Backup Timeline Simulation:
    📅 Saturday 22:00  → Full Backup (ครั้งที่ 1)
    📅 Monday    09:00  → Transaction Log Backup (ครั้งที่ 1)
    📅 Monday    10:00  → Transaction Log Backup (ครั้งที่ 2)
    📅 Monday    11:00  → Transaction Log Backup (ครั้งที่ 3)
    📅 Monday    22:00  → Differential Backup (ครั้งที่ 1)
    📅 Tuesday   09:00  → Transaction Log Backup (ครั้งที่ 4)
    📅 Tuesday   10:00  → Transaction Log Backup (ครั้งที่ 5)
    📅 Tuesday   11:00  → Transaction Log Backup (ครั้งที่ 6)
    📅 Tuesday   22:00  → Differential Backup (ครั้งที่ 2)
    📅 Wednesday 09:00  → Transaction Log Backup (ครั้งที่ 7)
    📅 Wednesday 10:00  → Transaction Log Backup (ครั้งที่ 8)
    📅 Wednesday 12:14  → 🔥 ทำ Transaction (UPDATE ข้อมูล)
    📅 Wednesday 12:30  → 💥 DATABASE CRASH! (ไฟล์ .mdf สูญหาย)
    
  Prerequisites:
    - ต้องรัน Step_01_Prepare_Database.sql ก่อน
    - Database ต้องอยู่ใน FULL recovery model
    
  Notes:
    - ในสถานการณ์จริง จะใช้ SQL Server Agent Jobs
    - สคริปต์นี้ใช้ WAITFOR DELAY เพื่อจำลอง time interval
    - สคริปต์นี้จะหยุดที่จุดที่ database crash (ไม่ทำ backup tail-log)
=============================================================================*/

USE Master;
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║      BACKUP SCHEDULE SIMULATION - Disaster Recovery Scenario     ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';

-- ========================================
-- WEEK 1: SATURDAY 22:00 - Full Backup
-- ========================================

PRINT '📅 SATURDAY 22:00 - Starting Full Backup...';
GO

-- Full backup เป็น baseline ของทุก differential และ log backups
BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    FORMAT,              -- สร้าง media set ใหม่ (ลบ backup เก่าทั้งหมด)
    INIT,                -- เขียนทับ backup ชุดแรก
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Full Database Backup',
    DESCRIPTION = N'Full backup - Saturday 22:00',
    STATS = 10;
GO

PRINT '✓ Full Backup เสร็จสมบูรณ์ (File #1)';
PRINT '';
GO

-- ========================================
-- WEEK 2: MONDAY - Transaction Log Backups (09:00-11:00)
-- ========================================

PRINT '📅 MONDAY 09:00 - Transaction Log Backup #1';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Monday 09:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #1 เสร็จสมบูรณ์ (File #2)';
GO

-- รอ 10 วินาที (ในสถานการณ์จริงคือ 1 ชั่วโมง)
PRINT '   Waiting 10 seconds (simulating 1 hour)...';
WAITFOR DELAY '00:00:10';
GO

PRINT '📅 MONDAY 10:00 - Transaction Log Backup #2';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Monday 10:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #2 เสร็จสมบูรณ์ (File #3)';
GO

PRINT '   Waiting 10 seconds (simulating 1 hour)...';
WAITFOR DELAY '00:00:10';
GO

PRINT '📅 MONDAY 11:00 - Transaction Log Backup #3';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Monday 11:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #3 เสร็จสมบูรณ์ (File #4)';
PRINT '';
GO

-- ========================================
-- MONDAY 22:00 - Differential Backup #1
-- ========================================

PRINT '📅 MONDAY 22:00 - Differential Backup #1';
GO

-- Differential backup เก็บเฉพาะส่วนที่เปลี่ยนแปลงจาก full backup ล่าสุด
BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    DIFFERENTIAL,        -- backup เฉพาะ pages ที่เปลี่ยนแปลง
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Differential Database Backup',
    DESCRIPTION = N'Differential backup - Monday 22:00',
    STATS = 10;
GO

PRINT '✓ Differential Backup #1 เสร็จสมบูรณ์ (File #5)';
PRINT '';
GO

-- ========================================
-- TUESDAY - Transaction Log Backups (09:00-11:00)
-- ========================================

PRINT '📅 TUESDAY 09:00 - Transaction Log Backup #4';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Tuesday 09:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #4 เสร็จสมบูรณ์ (File #6)';
GO

PRINT '   Waiting 10 seconds (simulating 1 hour)...';
WAITFOR DELAY '00:00:10';
GO

PRINT '📅 TUESDAY 10:00 - Transaction Log Backup #5';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Tuesday 10:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #5 เสร็จสมบูรณ์ (File #7)';
GO

PRINT '   Waiting 10 seconds (simulating 1 hour)...';
WAITFOR DELAY '00:00:10';
GO

PRINT '📅 TUESDAY 11:00 - Transaction Log Backup #6';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Tuesday 11:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #6 เสร็จสมบูรณ์ (File #8)';
PRINT '';
GO

-- ========================================
-- TUESDAY 22:00 - Differential Backup #2
-- ========================================

PRINT '📅 TUESDAY 22:00 - Differential Backup #2';
GO

-- ทำ transaction เล็กน้อยก่อน backup
USE AdventureWorks;
GO

-- INSERT ข้อมูลใหม่เพื่อสร้าง transaction
INSERT INTO Person.ContactType([Name], [ModifiedDate])
VALUES ('IT Auditor', GETDATE());
GO

PRINT '   ✓ Transaction: INSERT 1 row into Person.ContactType';
GO

USE Master;
GO

-- Backup differential ครั้งที่ 2
BACKUP DATABASE [AdventureWorks] 
TO [MyDevice] 
WITH 
    DIFFERENTIAL,
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Differential Database Backup',
    DESCRIPTION = N'Differential backup - Tuesday 22:00',
    STATS = 10;
GO

PRINT '✓ Differential Backup #2 เสร็จสมบูรณ์ (File #9)';
PRINT '';
GO

-- ========================================
-- WEDNESDAY - Transaction Log Backups (09:00-11:00)
-- ========================================

PRINT '📅 WEDNESDAY 09:00 - Transaction Log Backup #7';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Wednesday 09:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #7 เสร็จสมบูรณ์ (File #10)';
GO

PRINT '   Waiting 10 seconds (simulating 1 hour)...';
WAITFOR DELAY '00:00:10';
GO

PRINT '📅 WEDNESDAY 10:00 - Transaction Log Backup #8';
GO

BACKUP LOG [AdventureWorks] 
TO [MyDevice] 
WITH 
    MEDIANAME = N'My Media',
    NAME = N'AdventureWorks-Transaction Log Backup',
    DESCRIPTION = N'Log backup - Wednesday 10:00',
    STATS = 10;
GO

PRINT '✓ Log Backup #8 เสร็จสมบูรณ์ (File #11)';
PRINT '';
GO

-- ========================================
-- WEDNESDAY 12:14 - Critical Transaction (ก่อน Crash)
-- ========================================

PRINT '📅 WEDNESDAY 12:14 - Critical Transaction Occurred!';
GO

USE AdventureWorks;
GO

-- UPDATE ข้อมูลทั้งตาราง (transaction สำคัญ)
PRINT '   🔥 Executing UPDATE on Person.Person table...';
UPDATE Person.Person
SET ModifiedDate = GETDATE();
GO

DECLARE @RowCount INT = @@ROWCOUNT;
PRINT '   ✓ Transaction: UPDATE ' + CAST(@RowCount AS NVARCHAR(10)) + ' rows in Person.Person';
PRINT '';
GO

USE Master;
GO

-- ========================================
-- WEDNESDAY 12:30 - DATABASE CRASH SIMULATION
-- ========================================

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║                    💥 DATABASE CRASH OCCURRED!                    ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';
PRINT '📅 WEDNESDAY 12:30 - Simulating Database Crash';
PRINT '';
PRINT '⚠️  ขั้นตอนถัดไป (ทำ Manual):';
PRINT '    1. หยุด SQL Server Service';
PRINT '    2. ลบไฟล์ D:\Adv\AdventureWorks.mdf (จำลองการเสียหาย)';
PRINT '    3. เริ่ม SQL Server Service อีกครั้ง';
PRINT '    4. Database จะอยู่ในสถานะ RECOVERY PENDING';
PRINT '';
PRINT '📝 Backup Summary:';
PRINT '    File #1  - Full Backup (Saturday 22:00)';
PRINT '    File #2  - Log Backup (Monday 09:00)';
PRINT '    File #3  - Log Backup (Monday 10:00)';
PRINT '    File #4  - Log Backup (Monday 11:00)';
PRINT '    File #5  - Differential Backup (Monday 22:00)';
PRINT '    File #6  - Log Backup (Tuesday 09:00)';
PRINT '    File #7  - Log Backup (Tuesday 10:00)';
PRINT '    File #8  - Log Backup (Tuesday 11:00)';
PRINT '    File #9  - Differential Backup (Tuesday 22:00) ⭐ Latest Differential';
PRINT '    File #10 - Log Backup (Wednesday 09:00)';
PRINT '    File #11 - Log Backup (Wednesday 10:00) ⭐ Latest Log Backup';
PRINT '';
PRINT '🔥 Critical Data (NOT in backup):';
PRINT '    - UPDATE on Person.Person at 12:14 (after File #11)';
PRINT '    - อยู่ใน transaction log แต่ยัง NOT BACKED UP';
PRINT '';
PRINT '➡️  หลังจำลอง crash แล้ว รันไฟล์ถัดไป:';
PRINT '    - Step_03_Backup_TailLog_After_Crash.sql (สำหรับกู้ transaction ที่ไม่ได้ backup)';
PRINT '    - หรือ Step_04_Restore_Without_TailLog.sql (กู้เฉพาะข้อมูลที่ backup ไว้)';
PRINT '';
GO

