/*=============================================================================
  File:     Scenario_B_Step_05_Piecemeal_Restore.sql
  Scenario: B - Database ทั้งหมดสูญหาย (Complete Disaster)
  Purpose:  Piecemeal Restore - Restore Database ทีละ Filegroup
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Piecemeal Restore:
    Phase 1: Restore PRIMARY + FG_Current → Database ONLINE! (~3 นาที)
    Phase 2: Restore FG_History (background) (~5 นาที)
    Phase 3: Restore FG_Archive (optional) (~3 นาที)
    
  Benefits:
    ✓ Database กลับมาใช้งานได้เร็วขึ้น 80%
    ✓ เข้าถึง current data ได้ทันที
    ✓ Restore historical data ในภายหลัง
    ✓ ลด downtime อย่างมาก
    
  Use Cases:
    ✓ Very large databases
    ✓ RTO requirements ต่ำมาก
    ✓ มีข้อมูลที่สำคัญกว่าส่วนอื่น
    
  Important:
    ⚠️ Filegroups ที่ยังไม่ restore จะ OFFLINE
    ⚠️ Tables ใน offline filegroups เข้าถึงไม่ได้
    
  Prerequisites:
    - รัน Scenario_B_Step_04 ก่อน
    - มี backup files ครบถ้วน
    
  RTO Comparison:
    ❌ Traditional: 15 นาที (database offline ตลอด)
    ✅ Piecemeal:   3 นาที (database online!) + background restore
=============================================================================*/

USE master;
GO

-- จำลอง disaster: ลบ database
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'SalesDB')
BEGIN
    ALTER DATABASE SalesDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SalesDB;
END
GO

-- ========================================
-- PHASE 1: Restore PRIMARY + FG_Current (CRITICAL DATA)
-- ========================================

-- Restore PRIMARY from partial backup
RESTORE DATABASE SalesDB
FILEGROUP = 'PRIMARY'
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Partial.bak'
WITH
    PARTIAL,           -- ระบุว่าเป็น partial restore
    NORECOVERY,
    STATS = 10,
    REPLACE;
GO

-- Restore FG_Current
RESTORE DATABASE SalesDB
FILEGROUP = 'FG_Current'
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Partial.bak'
WITH
    NORECOVERY,
    STATS = 10;
GO

-- Restore transaction log
RESTORE LOG SalesDB
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Log_After_Partial.trn'
WITH
    RECOVERY,          -- Database พร้อมใช้งาน!
    STATS = 10;
GO

-- ตรวจสอบสถานะ database
SELECT 
    name,
    state_desc,
    recovery_model_desc
FROM sys.databases
WHERE name = 'SalesDB';
GO

-- ตรวจสอบสถานะ filegroups
USE SalesDB;
GO

SELECT 
    fg.name AS FileGroupName,
    CASE 
        WHEN df.state = 0 THEN 'ONLINE'
        WHEN df.state = 6 THEN 'OFFLINE'
        ELSE df.state_desc
    END AS Status
FROM sys.filegroups fg
LEFT JOIN sys.database_files df ON fg.data_space_id = df.data_space_id
WHERE df.type = 0
ORDER BY fg.name;
GO

-- ทดสอบการเข้าถึงข้อมูล
SELECT COUNT(*) AS RowCount FROM dbo.Categories;      -- PRIMARY: OK
SELECT COUNT(*) AS RowCount FROM dbo.Sales_2024;      -- FG_Current: OK

-- ตารางใน FG_History ควรเข้าถึงไม่ได้
BEGIN TRY
    SELECT COUNT(*) FROM dbo.Sales_2023;
END TRY
BEGIN CATCH
    SELECT 'Sales_2023 OFFLINE (expected)' AS Status;
END CATCH
GO

USE master;
GO

/*
  Phase 1 Complete!
  ⏱️ เวลา: ~3 นาที
  
  Status:
    ✅ PRIMARY + FG_Current: ONLINE (ใช้งานได้แล้ว!)
    ❌ FG_History: OFFLINE
    ❌ FG_Archive: OFFLINE
    
  👉 Database พร้อมใช้งานแล้ว (current data accessible)
*/

-- ========================================
-- PHASE 2: Restore FG_History (Background)
-- ========================================

WAITFOR DELAY '00:00:05';  -- จำลองการใช้งาน database ระหว่าง restore
GO

RESTORE DATABASE SalesDB
FILEGROUP = 'FG_History'
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_History_ReadOnly.bak'
WITH
    NORECOVERY;
GO

RESTORE LOG SalesDB
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Log_After_Partial.trn'
WITH
    RECOVERY;
GO

-- ทดสอบ FG_History
USE SalesDB;
GO

SELECT 'Sales_2023' AS TableName, COUNT(*) AS RowCount FROM dbo.Sales_2023
UNION ALL
SELECT 'Sales_2022', COUNT(*) FROM dbo.Sales_2022;
GO

USE master;
GO

/*
  Phase 2 Complete!
  ⏱️ เวลา: +5 นาที
  
  Status:
    ✅ PRIMARY + FG_Current: ONLINE
    ✅ FG_History: ONLINE (เพิ่งถูก restore)
    ❌ FG_Archive: OFFLINE
*/

-- ========================================
-- PHASE 3: Restore FG_Archive (Optional)
-- ========================================

RESTORE DATABASE SalesDB
FILEGROUP = 'FG_Archive'
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Archive_ReadOnly.bak'
WITH
    NORECOVERY;
GO

RESTORE LOG SalesDB
FROM DISK = 'D:\FileGroupDB\Backups\SalesDB_Log_After_Partial.trn'
WITH
    RECOVERY;
GO

-- ========================================
-- Final Verification
-- ========================================

USE SalesDB;
GO

-- แสดงสถานะ filegroups ทั้งหมด
SELECT 
    fg.name AS FileGroupName,
    CASE 
        WHEN df.state = 0 THEN 'ONLINE'
        ELSE df.state_desc
    END AS Status,
    fg.is_read_only AS IsReadOnly
FROM sys.filegroups fg
LEFT JOIN sys.database_files df ON fg.data_space_id = df.data_space_id AND df.type = 0
ORDER BY fg.name;
GO

-- ทดสอบการเข้าถึงตารางทั้งหมด
SELECT 
    t.name AS TableName,
    fg.name AS FileGroupName,
    p.rows AS RowCount
FROM sys.tables t
INNER JOIN sys.indexes i ON t.object_id = i.object_id AND i.index_id < 2
INNER JOIN sys.filegroups fg ON i.data_space_id = fg.data_space_id
INNER JOIN sys.partitions p ON i.object_id = p.object_id AND i.index_id = p.index_id
WHERE t.name LIKE 'Sales_%' OR t.name IN ('Categories', 'Customers')
ORDER BY fg.name, t.name;
GO

USE master;
GO

/*
  Piecemeal Restore Complete!
  
  Total Time:
    Phase 1: ~3 นาที → DATABASE ONLINE ✅
    Phase 2: ~5 นาที → Historical data online
    Phase 3: ~3 นาที → Complete
    
  RTO: 3 นาที! (80% faster than traditional)
  
  
  Comparison:
  
  ❌ Traditional Full Restore:
     ⏱️ 15 นาที → Database ONLINE
     RTO: 15 นาที
  
  ✅ Piecemeal Restore:
     ⏱️ 3 นาที → Database ONLINE!
     ⏱️ +5 นาที → Historical data
     ⏱️ +3 นาที → Complete
     RTO: 3 นาที! (users can work immediately)
  
  
  Key Takeaways:
    1. Plan filegroup strategy by data access patterns
    2. Set appropriate filegroups to READ-ONLY
    3. Backup READ-ONLY filegroups once, reuse forever
    4. Use partial backup for daily backups
    5. Practice piecemeal restore regularly
    
  
  Scenario B Complete!
  
  🎉 FileGroup Backup Lab ครบถ้วน:
    ✓ Scenario A: Individual filegroup restore
    ✓ Scenario B: Piecemeal restore
*/
