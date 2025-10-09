/*=============================================================================
  File:     Step_03_Restore_msdb_Database.sql
  Purpose:  Restore msdb Database (SQL Server Agent and Backup History)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  msdb Contains:
    - SQL Agent jobs และ schedules
    - Backup/restore history
    - Maintenance plans
    - Database mail configuration
    - Alerts และ operators
    
  Requirements:
    ⚠️ ต้อง Stop SQL Server Agent ก่อน restore
    ⚠️ ใช้ SINGLE_USER mode เพื่อตัด connections
    
  Impact:
    - การ restore msdb ไม่ส่งผลต่อ user databases
    - SQL Agent jobs จะกลับมาตาม backup
    - Backup history เป็นข้อมูล ณ เวลาที่ backup msdb
    
  Prerequisites:
    - มีไฟล์ msdb_backup.bak จาก Step_01
    - SQL Server Agent ต้อง stopped
    
  Post-Restore Checklist:
    □ Start SQL Server Agent
    □ ตรวจสอบ jobs ครบถ้วน
    □ ทดสอบรัน job
    □ ตรวจสอบ schedules, operators, alerts
    
  Next Step:
    รัน Step_04_Restore_model_Database_With_TraceFlags.sql
=============================================================================*/

USE master;
GO

/*
  Manual Step: Stop SQL Server Agent
  
  PowerShell:
    Stop-Service -Name "SQLSERVERAGENT" -Force
  
  CMD:
    net stop SQLSERVERAGENT
  
  หรือ SQL Server Configuration Manager:
    Right-click SQL Server Agent → Stop
*/

-- ตรวจสอบสถานะ msdb
SELECT 
    name,
    state_desc,
    CAST(size * 8.0 / 1024 AS DECIMAL(10,2)) AS SizeMB,
    recovery_model_desc
FROM sys.databases
WHERE name = 'msdb';
GO

-- ตรวจสอบ jobs ปัจจุบัน
SELECT 
    COUNT(*) AS TotalJobs,
    SUM(CASE WHEN enabled = 1 THEN 1 ELSE 0 END) AS EnabledJobs
FROM msdb.dbo.sysjobs;
GO

-- ตรวจสอบ connections ปัจจุบัน
SELECT 
    session_id,
    login_name,
    program_name
FROM sys.dm_exec_sessions
WHERE database_id = DB_ID('msdb');
GO

-- ========================================
-- Restore msdb Database
-- ========================================

-- Set เป็น SINGLE_USER (ตัด connections)
ALTER DATABASE msdb SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO

-- Restore msdb
RESTORE DATABASE [msdb]
FROM DISK = N'D:\SystemDB_Backups\msdb_backup.bak'
WITH 
    REPLACE,
    STATS = 10;
GO

-- คืนเป็น MULTI_USER
ALTER DATABASE msdb SET MULTI_USER;
GO

-- ========================================
-- Verification
-- ========================================

SELECT 
    name,
    state_desc,
    user_access_desc
FROM sys.databases
WHERE name = 'msdb';
GO

-- ตรวจสอบ jobs หลัง restore
SELECT 
    COUNT(*) AS TotalJobs,
    SUM(CASE WHEN enabled = 1 THEN 1 ELSE 0 END) AS EnabledJobs
FROM msdb.dbo.sysjobs;
GO

SELECT TOP 10
    name AS JobName,
    enabled AS IsEnabled,
    date_created AS CreatedDate
FROM msdb.dbo.sysjobs
ORDER BY name;
GO

-- ตรวจสอบ backup history
SELECT TOP 10
    database_name,
    CASE type
        WHEN 'D' THEN 'Full'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS BackupType,
    backup_start_date
FROM msdb.dbo.backupset
ORDER BY backup_start_date DESC;
GO

/*
  Manual Step: Start SQL Server Agent
  
  PowerShell:
    Start-Service -Name "SQLSERVERAGENT"
  
  CMD:
    net start SQLSERVERAGENT


  Restore Complete!
  
  ✓ msdb restored successfully
  ✓ SQL Agent jobs and schedules recovered
  ✓ Backup/restore history recovered
  
  Post-Restore Checklist:
    □ SQL Server Agent service started
    □ Jobs ครบถ้วน
    □ Job schedules ถูกต้อง
    □ Operators และ alerts ครบ
    □ ทดสอบรัน job: EXEC msdb.dbo.sp_start_job @job_name='JobName';
    
  Important Notes:
    • Jobs ที่ reference databases ที่ไม่มีจะ fail
    • Job owners ต้องมีอยู่ (logins from master)
    
  
  Next Step:
    รัน Step_04_Restore_model_Database_With_TraceFlags.sql
*/
