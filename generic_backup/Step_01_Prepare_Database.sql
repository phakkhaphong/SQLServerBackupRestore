/*=============================================================================
  File:     Step_01_Prepare_Database.sql
  Purpose:  เตรียม AdventureWorks Database สำหรับการทดสอบ Backup และ Restore
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    - ลบ database เดิมและ backup history
    - Restore AdventureWorks database จากไฟล์ backup
    - เปลี่ยน recovery model เป็น FULL
    - สร้าง backup device สำหรับเก็บไฟล์ backup
    
  Prerequisites:
    สร้าง folders ก่อนรันสคริปต์:
      PowerShell: New-Item -Path "D:\Adv", "D:\Backups", "D:\Setupfiles" -ItemType Directory -Force
      CMD:        mkdir D:\Adv && mkdir D:\Backups && mkdir D:\Setupfiles
    
    ต้องมีไฟล์: D:\Setupfiles\AdventureWorks.bak
    
  Next Step:
    รัน Step_02_Simulate_Backup_Schedule.sql
=============================================================================*/

USE Master;
GO

-- ========================================
-- ลบ Database และ Backup History
-- ========================================

EXEC msdb.dbo.sp_delete_database_backuphistory 
    @database_name = N'AdventureWorks';
GO

DROP DATABASE IF EXISTS AdventureWorks;
GO

-- ========================================
-- Restore AdventureWorks Database
-- ========================================

RESTORE DATABASE AdventureWorks
FROM DISK = N'D:\Setupfiles\AdventureWorks.bak' 
WITH 
    MOVE N'AdventureWorks'     TO N'D:\Adv\AdventureWorks.mdf',
    MOVE N'AdventureWorks_Log' TO N'D:\Adv\AdventureWorks_log.ldf',
    STATS = 10;
GO

-- ========================================
-- เปลี่ยน Recovery Model เป็น FULL
-- ========================================

ALTER DATABASE AdventureWorks 
SET RECOVERY FULL WITH NO_WAIT;
GO

-- ========================================
-- สร้าง Backup Device
-- ========================================

-- ลบ backup device เก่าถ้ามี
IF EXISTS(SELECT * FROM sys.backup_devices WHERE [name] = N'myDevice')
    EXEC master.dbo.sp_dropdevice @logicalname = N'myDevice';
GO

-- สร้าง backup device ใหม่
EXEC master.dbo.sp_addumpdevice  
    @devtype = N'disk', 
    @logicalname = N'myDevice',
    @physicalname = N'D:\Backups\myDevice.bak';
GO

-- ========================================
-- Verification (Optional)
-- ========================================

-- ตรวจสอบ database
SELECT 
    name AS DatabaseName,
    recovery_model_desc AS RecoveryModel,
    state_desc AS State
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

-- ตรวจสอบ backup device
SELECT 
    name AS DeviceName,
    physical_name AS PhysicalPath
FROM sys.backup_devices
WHERE name = 'myDevice';
GO
