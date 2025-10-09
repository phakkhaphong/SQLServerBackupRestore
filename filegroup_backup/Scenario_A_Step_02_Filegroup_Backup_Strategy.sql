/*=============================================================================
  File:     Scenario_A_Step_02_Filegroup_Backup_Strategy.sql
  Scenario: A - บาง Filegroup เสียหาย (Partial Failure)
  Purpose:  Backup แต่ละ Filegroup แยกกัน
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Backup Strategy:
    📅 Day 1 (Sunday):    Full Backup (ทุก filegroups)
    📅 Day 2 (Monday):    PRIMARY + FG_Current filegroup backups + Log
    📅 Day 3-6:           Transaction Log backups only
    📅 Day 7 (Saturday):  Differential filegroup backup (FG_Current)
    📅 One-time:          FG_History + FG_Archive backups (READ-ONLY)
    
  Cost Savings:
    ❌ Traditional: 450 MB ทุกวัน = 3,150 MB/week
    ✅ Filegroup:   150 MB ทุกวัน = 1,050 MB/week
    💚 ประหยัด: ~67% storage, ~70% time
    
  Prerequisites:
    - รัน Step_01_Create_Database_With_Filegroups.sql ก่อน
    
  Next Step (Scenario A):
    รัน Scenario_A_Step_03_Restore_Individual_Filegroup.sql
=============================================================================*/

USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'SalesDB')
BEGIN
    RAISERROR('Database SalesDB not found. Please run Step_01 first.', 16, 1);
    RETURN;
END
GO

-- ========================================
-- DAY 1: Full Backup (ทุก Filegroups)
-- ========================================

BACKUP DATABASE SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Full_Day1.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Full Backup Day 1',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- DAY 2: Filegroup Backups (PRIMARY + FG_Current)
-- ========================================

USE SalesDB;
GO

-- เพิ่มข้อมูลใหม่
INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
VALUES (1, 1, GETDATE(), 5000.00, 5);
GO

USE master;
GO

-- Backup PRIMARY filegroup
BACKUP DATABASE SalesDB
FILEGROUP = 'PRIMARY'
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_PRIMARY_Day2.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-PRIMARY Filegroup',
    STATS = 10,
    COMPRESSION;
GO

-- Backup FG_Current filegroup
BACKUP DATABASE SalesDB
FILEGROUP = 'FG_Current'
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Current_Day2.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Current Filegroup',
    STATS = 10,
    COMPRESSION;
GO

-- Transaction Log Backup
BACKUP LOG SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Log_Day2.trn'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Log Day 2',
    COMPRESSION;
GO

-- ========================================
-- DAY 3-6: Transaction Log Backups Only
-- ========================================
-- ไม่ต้อง backup filegroups ทุกวัน

DECLARE @Day INT = 3;
WHILE @Day <= 6
BEGIN
    USE SalesDB;
    INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
    VALUES ((@Day % 3) + 1, (@Day % 4) + 1, GETDATE(), RAND() * 5000, @Day);
    
    USE master;
    
    DECLARE @LogFile NVARCHAR(500) = 'D:\FileGroupDB\Backups\SalesDB_Log_Day' + CAST(@Day AS VARCHAR(2)) + '.trn';
    
    BACKUP LOG SalesDB
    TO DISK = @LogFile
    WITH
        FORMAT,
        INIT,
        NAME = 'SalesDB-Log Backup',
        COMPRESSION;
    
    SET @Day = @Day + 1;
END
GO

-- ========================================
-- DAY 7: Differential Filegroup Backup
-- ========================================

USE SalesDB;
GO

-- เพิ่มข้อมูล
INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 50
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 7), GETDATE()),
    RAND(CHECKSUM(NEWID())) * 10000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects;
GO

USE master;
GO

-- Differential backup ของ FG_Current
BACKUP DATABASE SalesDB
FILEGROUP = 'FG_Current'
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Current_Diff_Day7.bak'
WITH
    DIFFERENTIAL,
    FORMAT,
    INIT,
    NAME = 'SalesDB-Current Differential',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Backup READ-ONLY Filegroups (ครั้งเดียว)
-- ========================================
-- READ-ONLY filegroups backup แค่ครั้งเดียว แล้วนำไปใช้ซ้ำได้

BACKUP DATABASE SalesDB
FILEGROUP = 'FG_History'
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_History_ReadOnly.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-History Filegroup',
    STATS = 10,
    COMPRESSION;
GO

BACKUP DATABASE SalesDB
FILEGROUP = 'FG_Archive'
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Archive_ReadOnly.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Archive Filegroup',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Backup Summary
-- ========================================

SELECT 
    database_name,
    CASE type
        WHEN 'D' THEN 'Full/Filegroup'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS BackupType,
    backup_start_date,
    CAST(backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2)) AS SizeMB,
    name AS BackupSetName
FROM msdb.dbo.backupset
WHERE database_name = 'SalesDB'
    AND backup_start_date >= DATEADD(HOUR, -1, GETDATE())
ORDER BY backup_start_date DESC;
GO

/*
  Backup Strategy Summary:
  
  Daily (จันทร์-เสาร์):
    • PRIMARY filegroup backup
    • FG_Current filegroup backup (หรือ differential)
    • Transaction log backups
    
  Weekly (อาทิตย์):
    • Full database backup
    
  One-time (หลัง set READ-ONLY):
    • FG_History backup ✓
    • FG_Archive backup ✓
    
  
  Next Step - Scenario A:
    รัน Scenario_A_Step_03_Restore_Individual_Filegroup.sql
    (จำลอง FG_Current เสียหาย → Restore เฉพาะ filegroup นั้น)
*/
