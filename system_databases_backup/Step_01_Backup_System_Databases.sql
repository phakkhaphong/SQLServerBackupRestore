/*=============================================================================
  File:     Step_01_Backup_System_Databases.sql
  Purpose:  Backup ฐานข้อมูลระบบทั้งหมด (System Databases)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  System Databases ที่ต้อง backup:
    - master 🔴 CRITICAL: Metadata ทั้งหมด, Logins, Configurations
    - msdb   🟠 HIGH:     SQL Agent jobs, Backup history, Alerts
    - model  🟡 MEDIUM:   Template สำหรับ databases ใหม่
    
  ไม่ต้อง backup:
    - tempdb ⚪ สร้างใหม่ทุกครั้งที่ start SQL Server
    
  Best Practices:
    ✓ Backup ทุกวัน (automated)
    ✓ Backup ทันทีหลังการเปลี่ยนแปลงสำคัญ:
      • สร้าง/ลบ database
      • เปลี่ยนแปลง logins/permissions
      • แก้ไข SQL Agent jobs
      • เปลี่ยนแปลง linked servers
    ✓ เก็บ backup ไว้หลายที่ (onsite + offsite)
    ✓ Encrypt backups (มี sensitive data)
    
  Prerequisites:
    สร้าง folder: mkdir D:\SystemDB_Backups
    สิทธิ์: sysadmin
    
  Schedule Recommendation:
    master: ทุกวัน 23:00, retention 30 วัน
    msdb:   ทุกวัน 23:10, retention 30 วัน
    model:  สัปดาห์ละครั้ง, retention 14 วัน
    
  Next Steps:
    Step_02: Restore master (single-user -m)
    Step_03: Restore msdb (Stop Agent)
    Step_04: Restore model (Trace Flags -T3608 -T3609)
=============================================================================*/

USE master;
GO

-- ========================================
-- ตรวจสอบ System Databases
-- ========================================

SELECT 
    name AS DatabaseName,
    database_id AS ID,
    recovery_model_desc AS RecoveryModel,
    state_desc AS State,
    CAST((size * 8.0 / 1024) AS DECIMAL(10,2)) AS SizeMB
FROM sys.databases
WHERE database_id <= 4
ORDER BY database_id;
GO

/*
  System Databases:
    1. master  - 🔴 CRITICAL (SQL Server metadata)
    2. tempdb  - ⚪ Skip (recreated on startup)
    3. model   - 🟡 MEDIUM (template for new databases)
    4. msdb    - 🟠 HIGH (jobs, backup history, alerts)
*/

-- ========================================
-- Backup master Database
-- ========================================

BACKUP DATABASE [master]
TO DISK = N'D:\SystemDB_Backups\master_backup.bak'
WITH 
    FORMAT,
    INIT,
    NAME = N'master-Full Backup',
    DESCRIPTION = N'Complete backup of master database',
    STATS = 10,
    COMPRESSION,
    CHECKSUM;
GO

-- ========================================
-- Backup model Database
-- ========================================

BACKUP DATABASE [model]
TO DISK = N'D:\SystemDB_Backups\model_backup.bak'
WITH 
    FORMAT,
    INIT,
    NAME = N'model-Full Backup',
    STATS = 10,
    COMPRESSION,
    CHECKSUM;
GO

-- ========================================
-- Backup msdb Database
-- ========================================

BACKUP DATABASE [msdb]
TO DISK = N'D:\SystemDB_Backups\msdb_backup.bak'
WITH 
    FORMAT,
    INIT,
    NAME = N'msdb-Full Backup',
    STATS = 10,
    COMPRESSION,
    CHECKSUM;
GO

-- ========================================
-- Backup Summary
-- ========================================

SELECT 
    bs.database_name AS DatabaseName,
    CASE bs.database_name
        WHEN 'master' THEN '🔴 CRITICAL'
        WHEN 'msdb' THEN '🟠 HIGH'
        WHEN 'model' THEN '🟡 MEDIUM'
    END AS Priority,
    bs.backup_start_date AS BackupTime,
    CAST(bs.backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2)) AS SizeMB,
    bmf.physical_device_name AS BackupFile
FROM msdb.dbo.backupset bs
INNER JOIN msdb.dbo.backupmediafamily bmf ON bs.media_set_id = bmf.media_set_id
WHERE bs.database_name IN ('master', 'model', 'msdb')
    AND bs.backup_start_date >= DATEADD(MINUTE, -10, GETDATE())
ORDER BY 
    CASE bs.database_name WHEN 'master' THEN 1 WHEN 'msdb' THEN 2 ELSE 3 END;
GO

-- ========================================
-- Backup History (Last 7 Days)
-- ========================================

SELECT 
    database_name,
    COUNT(*) AS BackupCount,
    MAX(backup_start_date) AS LastBackup,
    DATEDIFF(HOUR, MAX(backup_start_date), GETDATE()) AS HoursAgo
FROM msdb.dbo.backupset
WHERE database_name IN ('master', 'model', 'msdb')
    AND backup_start_date >= DATEADD(DAY, -7, GETDATE())
    AND type = 'D'
GROUP BY database_name;
GO

-- ⚠️ หาก HoursAgo > 24 → ควร backup ทันที!

-- ========================================
-- Verify Backup Integrity
-- ========================================

RESTORE VERIFYONLY FROM DISK = N'D:\SystemDB_Backups\master_backup.bak';
GO

RESTORE VERIFYONLY FROM DISK = N'D:\SystemDB_Backups\model_backup.bak';
GO

RESTORE VERIFYONLY FROM DISK = N'D:\SystemDB_Backups\msdb_backup.bak';
GO

-- ========================================
-- Export Configuration (Bonus)
-- ========================================

-- Current Logins
SELECT 
    name AS LoginName,
    type_desc AS LoginType,
    is_disabled AS IsDisabled
FROM sys.server_principals
WHERE type IN ('S', 'U', 'G')
    AND name NOT LIKE '##%'
ORDER BY name;
GO

-- SQL Agent Jobs
SELECT 
    name AS JobName,
    enabled AS IsEnabled,
    date_created AS CreatedDate
FROM msdb.dbo.sysjobs
ORDER BY name;
GO

/*
  Backup Complete!
  
  Files Created:
    ✓ D:\SystemDB_Backups\master_backup.bak
    ✓ D:\SystemDB_Backups\model_backup.bak
    ✓ D:\SystemDB_Backups\msdb_backup.bak
    
  Important:
    🔴 master: ถ้าสูญหาย SQL Server start ไม่ได้!
    🟠 msdb:   สูญเสีย jobs และ backup history
    🟡 model:  Databases ใหม่ใช้ default settings
    
  Storage Recommendations:
    ✓ Primary:   Local disk
    ✓ Secondary: Network share
    ✓ Offsite:   Cloud storage
    
  Automation (SQL Agent Job Example):
    EXEC msdb.dbo.sp_add_job @job_name=N'Backup System Databases';
    EXEC msdb.dbo.sp_add_jobschedule 
      @job_name=N'Backup System Databases',
      @name=N'Daily at 11PM', 
      @freq_type=4, 
      @active_start_time=230000;
*/
