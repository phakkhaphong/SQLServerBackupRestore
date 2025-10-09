/*=============================================================================
  File:     Scenario_B_Step_04_Partial_Backup.sql
  Scenario: B - Database ทั้งหมดสูญหาย (Complete Disaster)
  Purpose:  Partial Backup (PRIMARY + READ-WRITE filegroups only)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Partial Backup:
    - Backup PRIMARY filegroup (อัตโนมัติ)
    - Backup เฉพาะ READ_WRITE filegroups (FG_Current)
    - ❌ ไม่ backup READ_ONLY filegroups (FG_History, FG_Archive)
    
  Benefits:
    ✓ เร็วกว่า full backup มาก (~67%)
    ✓ ประหยัด storage
    ✓ ยังคง consistency ของ database
    
  Use Cases:
    ✓ Very large databases ที่มี historical data เป็น READ-ONLY
    ✓ Backup window จำกัด
    ✓ READ-ONLY data backup แยกไว้แล้ว
    
  Prerequisites:
    - รัน Step_01 ก่อน
    - มี filegroups ที่เป็น READ-ONLY
    
  Next Step (Scenario B):
    รัน Scenario_B_Step_05_Piecemeal_Restore.sql
=============================================================================*/

USE master;
GO

-- ========================================
-- เพิ่มข้อมูลใหม่ใน FG_Current
-- ========================================

USE SalesDB;
GO

INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 100
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 30), GETDATE()),
    RAND(CHECKSUM(NEWID())) * 15000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects o1, sys.objects o2;
GO

USE master;
GO

-- แสดงสถานะ filegroups
SELECT 
    fg.name AS FileGroupName,
    CASE WHEN fg.is_read_only = 1 THEN 'READ-ONLY' ELSE 'READ-WRITE' END AS Status,
    COUNT(DISTINCT t.name) AS TableCount
FROM sys.filegroups fg
LEFT JOIN sys.indexes i ON fg.data_space_id = i.data_space_id
LEFT JOIN sys.tables t ON i.object_id = t.object_id AND i.index_id < 2
WHERE DB_NAME() = 'SalesDB'
GROUP BY fg.name, fg.is_read_only
ORDER BY fg.name;
GO

-- ========================================
-- Traditional Full Backup (สำหรับเปรียบเทียบ)
-- ========================================

BACKUP DATABASE SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Full_Traditional.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Full Backup',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Partial Backup (PRIMARY + READ-WRITE only)
-- ========================================

BACKUP DATABASE SalesDB
READ_WRITE_FILEGROUPS  -- Backup เฉพาะ PRIMARY + FG_Current
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Partial.bak'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Partial Backup',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Differential Partial Backup
-- ========================================

USE SalesDB;
GO

INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
VALUES (1, 2, GETDATE(), 8000.00, 8);
GO

USE master;
GO

BACKUP DATABASE SalesDB
READ_WRITE_FILEGROUPS
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Partial_Diff.bak'
WITH
    DIFFERENTIAL,
    FORMAT,
    INIT,
    NAME = 'SalesDB-Differential Partial',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Transaction Log Backup
-- ========================================

BACKUP LOG SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Log_After_Partial.trn'
WITH
    FORMAT,
    INIT,
    NAME = 'SalesDB-Log After Partial',
    COMPRESSION;
GO

-- ========================================
-- Comparison Results
-- ========================================

SELECT 
    CASE 
        WHEN is_partial = 1 AND type = 'D' THEN 'Partial Backup'
        WHEN is_partial = 1 AND type = 'I' THEN 'Diff Partial'
        WHEN type = 'D' THEN 'Full Backup'
    END AS BackupType,
    backup_start_date,
    CAST(backup_size / 1024.0 / 1024.0 AS DECIMAL(10,2)) AS SizeMB,
    DATEDIFF(SECOND, backup_start_date, backup_finish_date) AS DurationSec
FROM msdb.dbo.backupset
WHERE database_name = 'SalesDB'
    AND backup_start_date >= DATEADD(MINUTE, -10, GETDATE())
ORDER BY backup_start_date DESC;
GO

/*
  Size Comparison:
    Full Backup:    ~450 MB
    Partial Backup: ~150 MB
    💚 Saved:       ~300 MB (67%)
    
  When to Use Partial Backup:
    ✓ Database มีขนาดใหญ่มาก (> 1 TB)
    ✓ มี historical data ที่เป็น READ-ONLY
    ✓ Backup window จำกัด
    
  When NOT to Use:
    ❌ Database ขนาดเล็ก (< 100 GB)
    ❌ ไม่มี READ-ONLY filegroups
    ❌ ต้องการ restore ที่ง่าย
    
  
  Next Step - Scenario B:
    รัน Scenario_B_Step_05_Piecemeal_Restore.sql
    (จำลอง database ทั้งหมดสูญหาย → Restore ทีละ filegroup)
*/
