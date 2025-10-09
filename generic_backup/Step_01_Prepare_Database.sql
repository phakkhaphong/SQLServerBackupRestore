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
    - ต้องมีไฟล์ AdventureWorks.bak ที่ D:\Setupfiles\
    - ต้องสร้าง folder D:\Adv\ สำหรับเก็บ database files
    - ต้องสร้าง folder D:\Backups\ สำหรับเก็บ backup files
    
  Notes:
    - ปรับ path ให้เหมาะกับระบบของคุณ
    - ต้องมีสิทธิ์ sysadmin หรือเทียบเท่า
=============================================================================*/

USE Master;
GO

-- ========================================
-- SECTION 1: ลบ Database และ Backup History
-- ========================================

-- ลบ backup history ของ database เก่า (ถ้ามี)
EXEC msdb.dbo.sp_delete_database_backuphistory 
    @database_name = N'AdventureWorks';
GO

-- ลบ database ถ้ามีอยู่แล้ว (SQL Server 2016+)
DROP DATABASE IF EXISTS AdventureWorks;
GO

PRINT 'Step 1: Database และ backup history ถูกลบเรียบร้อยแล้ว';
GO

-- ========================================
-- SECTION 2: เตรียม Folders
-- ========================================

/*
  ⚠️ สำคัญ: สร้าง folders เหล่านี้ก่อนรันสคริปต์
  
  ใน Windows PowerShell:
    New-Item -Path "D:\Adv" -ItemType Directory -Force
    New-Item -Path "D:\Backups" -ItemType Directory -Force
    
  ใน Command Prompt:
    mkdir D:\Adv
    mkdir D:\Backups
*/

-- ========================================
-- SECTION 3: Restore AdventureWorks Database
-- ========================================

PRINT 'Step 2: กำลัง Restore AdventureWorks Database...';
GO

-- Restore database จากไฟล์ backup และย้ายไฟล์ไปยัง location ใหม่
RESTORE DATABASE AdventureWorks
FROM DISK = N'D:\Setupfiles\AdventureWorks.bak' 
WITH 
    MOVE N'AdventureWorks'     TO N'D:\Adv\AdventureWorks.mdf',
    MOVE N'AdventureWorks_Log' TO N'D:\Adv\AdventureWorks_log.ldf',
    STATS = 10;  -- แสดง progress ทุก 10%
GO

PRINT 'Database restored สำเร็จ';
GO

-- ========================================
-- SECTION 4: เปลี่ยน Recovery Model เป็น FULL
-- ========================================

-- เปลี่ยนเป็น FULL recovery model เพื่อรองรับ transaction log backups
ALTER DATABASE AdventureWorks 
SET RECOVERY FULL WITH NO_WAIT;
GO

PRINT 'Recovery model เปลี่ยนเป็น FULL แล้ว';
GO

-- ========================================
-- SECTION 5: สร้าง Backup Device
-- ========================================

PRINT 'Step 3: กำลังสร้าง Backup Device...';
GO

-- ลบ backup device เก่าถ้ามี
IF EXISTS(SELECT * FROM sys.backup_devices WHERE [name] = N'myDevice')
BEGIN
    EXEC master.dbo.sp_dropdevice 
        @logicalname = N'myDevice';
    PRINT 'Backup device เก่าถูกลบแล้ว';
END
GO

-- สร้าง backup device ใหม่
EXEC master.dbo.sp_addumpdevice  
    @devtype = N'disk', 
    @logicalname = N'myDevice',
    @physicalname = N'D:\Backups\myDevice.bak';
GO

PRINT 'Backup device [myDevice] ถูกสร้างเรียบร้อยแล้ว';
GO

-- ========================================
-- SECTION 6: ตรวจสอบผลลัพธ์
-- ========================================

-- แสดงข้อมูล database
SELECT 
    name AS DatabaseName,
    recovery_model_desc AS RecoveryModel,
    state_desc AS State,
    compatibility_level AS CompatibilityLevel
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

-- แสดงข้อมูล backup device
SELECT 
    name AS DeviceName,
    physical_name AS PhysicalPath,
    type_desc AS DeviceType
FROM sys.backup_devices
WHERE name = 'myDevice';
GO

PRINT '';
PRINT '✓ การเตรียมความพร้อมเสร็จสมบูรณ์!';
PRINT '✓ Database: AdventureWorks พร้อมใช้งาน';
PRINT '✓ Recovery Model: FULL';
PRINT '✓ Backup Device: myDevice พร้อมใช้งาน';
PRINT '';
PRINT 'ขั้นตอนถัดไป: รัน Step_02_Simulate_Backup_Schedule.sql';
GO

