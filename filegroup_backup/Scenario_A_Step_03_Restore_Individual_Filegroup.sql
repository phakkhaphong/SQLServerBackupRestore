/*=============================================================================
  File:     Scenario_A_Step_03_Restore_Individual_Filegroup.sql
  Scenario: A - บาง Filegroup เสียหาย (Partial Failure)
  Purpose:  Restore เฉพาะ Filegroup ที่เสียหาย
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Scenario:
    - FG_Current filegroup เสียหาย (disk failure)
    - PRIMARY, FG_History, FG_Archive ยังใช้งานได้
    - ต้องการ restore เฉพาะ FG_Current
    
  Benefits:
    ✓ ลดเวลา restore (~70%)
    ✓ Database ส่วนอื่นยังใช้งานได้
    ✓ ไม่ต้อง restore ทั้ง database
    
  Manual Steps ก่อนรัน script:
    1. Stop SQL Server
    2. ลบไฟล์: D:\FileGroupDB\Data\SalesDB_Current.ndf
    3. Start SQL Server (database จะ offline)
    
  Prerequisites:
    - รัน Scenario_A_Step_02 ก่อน
    - มี filegroup backup และ log backup ครบถ้วน
=============================================================================*/

USE master;
GO

-- ตรวจสอบสถานะปัจจุบัน
SELECT 
    name,
    state_desc,
    recovery_model_desc
FROM sys.databases
WHERE name = 'SalesDB';
GO

USE SalesDB;
GO

SELECT 
    fg.name AS FileGroupName,
    df.state_desc AS FileState,
    CAST(df.size * 8.0 / 1024 AS DECIMAL(10,2)) AS SizeMB
FROM sys.filegroups fg
INNER JOIN sys.database_files df ON fg.data_space_id = df.data_space_id
WHERE df.type = 0
ORDER BY fg.name;
GO

USE master;
GO

/*
  Manual Step - Simulate FG_Current Corruption:
  
  1. Stop SQL Server:
     Stop-Service MSSQLSERVER -Force
  
  2. Delete file:
     Remove-Item "D:\FileGroupDB\Data\SalesDB_Current.ndf" -Force
  
  3. Start SQL Server:
     Start-Service MSSQLSERVER
  
  4. Check status:
     SELECT name, state_desc FROM sys.databases WHERE name = 'SalesDB';
     (Should show error/offline)
  
  Press Enter when ready...
*/

-- ========================================
-- Backup Tail-Log (ถ้าทำได้)
-- ========================================

BACKUP LOG SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_TailLog_Emergency.trn'
WITH 
    NO_TRUNCATE,
    NORECOVERY,
    FORMAT,
    INIT,
    NAME = 'SalesDB-Emergency Tail-Log',
    COMPRESSION;
GO

-- ========================================
-- Restore FG_Current Filegroup
-- ========================================

-- Restore from filegroup backup
RESTORE DATABASE SalesDB
FILEGROUP = 'FG_Current'
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Current_Day2.bak'
WITH
    NORECOVERY,
    REPLACE,
    STATS = 10;
GO

-- Restore transaction logs ตามลำดับ
DECLARE @Day INT = 2;
DECLARE @LogFile NVARCHAR(500);

WHILE @Day <= 6
BEGIN
    SET @LogFile = 'D:\FileGroupDB\Backups\SalesDB_Log_Day' + CAST(@Day AS VARCHAR(2)) + '.trn';
    
    RESTORE LOG SalesDB
    FROM DISK = @LogFile
    WITH NORECOVERY;
    
    SET @Day = @Day + 1;
END
GO

-- Restore tail-log (ถ้ามี)
RESTORE LOG SalesDB
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_TailLog_Emergency.trn'
WITH NORECOVERY;
GO

-- Final recovery
RESTORE DATABASE SalesDB WITH RECOVERY;
GO

-- ========================================
-- Verification
-- ========================================

SELECT 
    name,
    state_desc,
    user_access_desc
FROM sys.databases
WHERE name = 'SalesDB';
GO

USE SalesDB;
GO

SELECT 
    fg.name AS FileGroupName,
    CASE WHEN df.state = 0 THEN 'ONLINE' ELSE df.state_desc END AS Status,
    CAST(df.size * 8.0 / 1024 AS DECIMAL(10,2)) AS SizeMB
FROM sys.filegroups fg
INNER JOIN sys.database_files df ON fg.data_space_id = df.data_space_id
WHERE df.type = 0
ORDER BY fg.name;
GO

-- ทดสอบการเข้าถึงข้อมูล
SELECT 'Categories' AS TableName, COUNT(*) AS RowCount FROM dbo.Categories
UNION ALL
SELECT 'Sales_2024', COUNT(*) FROM dbo.Sales_2024
UNION ALL
SELECT 'Sales_2023', COUNT(*) FROM dbo.Sales_2023
UNION ALL
SELECT 'Sales_2020', COUNT(*) FROM dbo.Sales_2020;
GO

USE master;
GO

/*
  Restore Summary:
  
  What was restored:
    ✓ FG_Current filegroup (เสียหาย → restored)
    
  What was NOT restored:
    ✓ PRIMARY (ไม่เสียหาย - ใช้ของเดิม)
    ✓ FG_History (ไม่เสียหาย)
    ✓ FG_Archive (ไม่เสียหาย)
    
  Benefits:
    ✅ Restore เฉพาะที่เสียหาย (~100 MB)
    ✅ ไม่ต้อง restore ทั้งหมด (~450 MB)
    ✅ ประหยัดเวลา 70%
    ✅ RTO: 3-5 นาที
    
  
  Scenario A Complete!
  
  For Scenario B (Complete Disaster):
    → รัน Scenario_B_Step_04_Partial_Backup.sql
    → รัน Scenario_B_Step_05_Piecemeal_Restore.sql
*/
