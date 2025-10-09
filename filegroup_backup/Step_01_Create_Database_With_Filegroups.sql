/*=============================================================================
  File:     Step_01_Create_Database_With_Filegroups.sql
  Purpose:  สร้าง Database พร้อม Multiple Filegroups
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Filegroups Created:
    - PRIMARY (FG_Primary)    - System tables, Lookup data
    - FG_Current              - ข้อมูลปี 2024 (READ-WRITE) ~1,000 rows
    - FG_History              - ข้อมูลปี 2022-2023 (READ-ONLY) ~800 rows
    - FG_Archive              - ข้อมูลปี 2020-2021 (READ-ONLY) ~300 rows
    
  FileGroup Backup Strategy Benefits:
    ✓ ลด backup time สำหรับ large databases (~67%)
    ✓ Backup เฉพาะ filegroups ที่เปลี่ยนแปลง
    ✓ Flexible restore strategies
    ✓ READ-ONLY filegroups backup ครั้งเดียว
    
  Prerequisites:
    สร้าง folders:
      PowerShell: New-Item -Path "D:\FileGroupDB\Data", "D:\FileGroupDB\Backups" -ItemType Directory -Force
      CMD:        mkdir D:\FileGroupDB\Data && mkdir D:\FileGroupDB\Backups
    
  Next Steps:
    🔥 Scenario A: รัน Scenario_A_Step_02, _03 (Partial failure)
    💥 Scenario B: รัน Scenario_B_Step_04, _05 (Complete disaster)
=============================================================================*/

USE master;
GO

-- ลบ database เดิม (ถ้ามี)
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'SalesDB')
BEGIN
    ALTER DATABASE SalesDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE SalesDB;
END
GO

-- ========================================
-- สร้าง Database พร้อม 4 Filegroups
-- ========================================

CREATE DATABASE SalesDB
ON PRIMARY
(
    NAME = N'SalesDB_Primary',
    FILENAME = N'D:\FileGroupDB\Data\SalesDB_Primary.mdf',
    SIZE = 50MB,
    FILEGROWTH = 10MB
),
FILEGROUP FG_Current  -- ข้อมูลปัจจุบัน (READ-WRITE)
(
    NAME = N'SalesDB_Current',
    FILENAME = N'D:\FileGroupDB\Data\SalesDB_Current.ndf',
    SIZE = 100MB,
    FILEGROWTH = 20MB
),
FILEGROUP FG_History  -- ข้อมูลประวัติศาสตร์ (จะ set READ-ONLY)
(
    NAME = N'SalesDB_History',
    FILENAME = N'D:\FileGroupDB\Data\SalesDB_History.ndf',
    SIZE = 200MB,
    FILEGROWTH = 50MB
),
FILEGROUP FG_Archive  -- ข้อมูล Archive (จะ set READ-ONLY)
(
    NAME = N'SalesDB_Archive',
    FILENAME = N'D:\FileGroupDB\Data\SalesDB_Archive.ndf',
    SIZE = 100MB,
    FILEGROWTH = 20MB
)
LOG ON
(
    NAME = N'SalesDB_Log',
    FILENAME = N'D:\FileGroupDB\Data\SalesDB_Log.ldf',
    SIZE = 50MB,
    FILEGROWTH = 10MB
);
GO

-- ตั้งค่า database
ALTER DATABASE SalesDB SET RECOVERY FULL;
GO

ALTER DATABASE SalesDB MODIFY FILEGROUP FG_Current DEFAULT;
GO

-- ========================================
-- สร้าง Tables ใน PRIMARY Filegroup
-- ========================================

USE SalesDB;
GO

CREATE TABLE dbo.Categories
(
    CategoryID INT PRIMARY KEY,
    CategoryName NVARCHAR(100) NOT NULL,
    Description NVARCHAR(500)
) ON [PRIMARY];
GO

INSERT INTO dbo.Categories VALUES 
(1, N'Electronics', N'อุปกรณ์อิเล็กทรอนิกส์'),
(2, N'Clothing', N'เสื้อผ้า'),
(3, N'Food', N'อาหาร'),
(4, N'Books', N'หนังสือ');
GO

CREATE TABLE dbo.Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName NVARCHAR(200) NOT NULL,
    Email NVARCHAR(200),
    CreatedDate DATETIME DEFAULT GETDATE()
) ON [PRIMARY];
GO

INSERT INTO dbo.Customers (CustomerName, Email) VALUES
(N'บริษัท ABC จำกัด', 'abc@email.com'),
(N'ร้าน XYZ', 'xyz@email.com'),
(N'คุณสมชาย', 'somchai@email.com');
GO

-- ========================================
-- สร้าง Tables ใน FG_Current Filegroup
-- ========================================

CREATE TABLE dbo.Sales_2024
(
    SaleID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    CategoryID INT NOT NULL,
    SaleDate DATE NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    Quantity INT NOT NULL,
    CONSTRAINT FK_Sales2024_Customer FOREIGN KEY (CustomerID) REFERENCES dbo.Customers(CustomerID),
    CONSTRAINT FK_Sales2024_Category FOREIGN KEY (CategoryID) REFERENCES dbo.Categories(CategoryID)
) ON FG_Current;
GO

-- สร้างข้อมูลตัวอย่าง 1,000 rows
DECLARE @i INT = 1;
WHILE @i <= 1000
BEGIN
    INSERT INTO dbo.Sales_2024 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
    VALUES 
    (
        ((@i % 3) + 1),
        ((@i % 4) + 1),
        DATEADD(DAY, -(@i % 365), GETDATE()),
        RAND() * 10000,
        (@i % 10) + 1
    );
    SET @i = @i + 1;
END
GO

-- ========================================
-- สร้าง Tables ใน FG_History Filegroup
-- ========================================

CREATE TABLE dbo.Sales_2023
(
    SaleID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    CategoryID INT NOT NULL,
    SaleDate DATE NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    Quantity INT NOT NULL
) ON FG_History;
GO

INSERT INTO dbo.Sales_2023 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 500
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 365), '2023-12-31'),
    RAND(CHECKSUM(NEWID())) * 8000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects o1, sys.objects o2;
GO

CREATE TABLE dbo.Sales_2022
(
    SaleID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    CategoryID INT NOT NULL,
    SaleDate DATE NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    Quantity INT NOT NULL
) ON FG_History;
GO

INSERT INTO dbo.Sales_2022 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 300
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 365), '2022-12-31'),
    RAND(CHECKSUM(NEWID())) * 7000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects o1, sys.objects o2;
GO

-- ========================================
-- สร้าง Tables ใน FG_Archive Filegroup
-- ========================================

CREATE TABLE dbo.Sales_2021
(
    SaleID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    CategoryID INT NOT NULL,
    SaleDate DATE NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    Quantity INT NOT NULL
) ON FG_Archive;
GO

INSERT INTO dbo.Sales_2021 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 200
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 365), '2021-12-31'),
    RAND(CHECKSUM(NEWID())) * 6000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects o1, sys.objects o2;
GO

CREATE TABLE dbo.Sales_2020
(
    SaleID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID INT NOT NULL,
    CategoryID INT NOT NULL,
    SaleDate DATE NOT NULL,
    Amount DECIMAL(18,2) NOT NULL,
    Quantity INT NOT NULL
) ON FG_Archive;
GO

INSERT INTO dbo.Sales_2020 (CustomerID, CategoryID, SaleDate, Amount, Quantity)
SELECT TOP 100
    (ABS(CHECKSUM(NEWID())) % 3) + 1,
    (ABS(CHECKSUM(NEWID())) % 4) + 1,
    DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 365), '2020-12-31'),
    RAND(CHECKSUM(NEWID())) * 5000,
    (ABS(CHECKSUM(NEWID())) % 10) + 1
FROM sys.objects o1, sys.objects o2;
GO

-- ========================================
-- สร้าง View และ Indexes
-- ========================================

CREATE VIEW dbo.vw_AllSales
AS
SELECT SaleID, CustomerID, CategoryID, SaleDate, Amount, Quantity, 2024 AS SaleYear FROM dbo.Sales_2024
UNION ALL
SELECT SaleID, CustomerID, CategoryID, SaleDate, Amount, Quantity, 2023 AS SaleYear FROM dbo.Sales_2023
UNION ALL
SELECT SaleID, CustomerID, CategoryID, SaleDate, Amount, Quantity, 2022 AS SaleYear FROM dbo.Sales_2022
UNION ALL
SELECT SaleID, CustomerID, CategoryID, SaleDate, Amount, Quantity, 2021 AS SaleYear FROM dbo.Sales_2021
UNION ALL
SELECT SaleID, CustomerID, CategoryID, SaleDate, Amount, Quantity, 2020 AS SaleYear FROM dbo.Sales_2020;
GO

CREATE NONCLUSTERED INDEX IX_Sales_2024_Date ON dbo.Sales_2024(SaleDate);
CREATE NONCLUSTERED INDEX IX_Sales_2023_Date ON dbo.Sales_2023(SaleDate);
GO

-- ========================================
-- Set Filegroups เป็น READ-ONLY
-- ========================================

USE master;
GO

ALTER DATABASE SalesDB MODIFY FILEGROUP FG_Archive READ_ONLY;
GO

ALTER DATABASE SalesDB MODIFY FILEGROUP FG_History READ_ONLY;
GO

-- ========================================
-- Initial Full Backup
-- ========================================

BACKUP DATABASE SalesDB
TO DISK = 'D:\FileGroupDB\Backups\SalesDB_Full_Initial.bak'
WITH 
    FORMAT,
    INIT,
    NAME = 'SalesDB-Full Backup',
    STATS = 10,
    COMPRESSION;
GO

-- ========================================
-- Verification
-- ========================================

SELECT 
    fg.name AS FileGroupName,
    fg.is_read_only AS IsReadOnly,
    fg.is_default AS IsDefault,
    df.name AS FileName,
    CAST(df.size * 8.0 / 1024 AS DECIMAL(10,2)) AS SizeMB
FROM sys.filegroups fg
INNER JOIN sys.database_files df ON fg.data_space_id = df.data_space_id
WHERE DB_NAME() = 'SalesDB'
ORDER BY fg.name;
GO

USE SalesDB;
GO

SELECT 
    SCHEMA_NAME(t.schema_id) + '.' + t.name AS TableName,
    fg.name AS FileGroupName,
    p.rows AS RowCount
FROM sys.tables t
INNER JOIN sys.indexes i ON t.object_id = i.object_id
INNER JOIN sys.partitions p ON i.object_id = p.object_id AND i.index_id = p.index_id
INNER JOIN sys.filegroups fg ON i.data_space_id = fg.data_space_id
WHERE i.index_id < 2
GROUP BY t.schema_id, t.name, fg.name, p.rows
ORDER BY fg.name, t.name;
GO

USE master;
GO

/*
  Setup Complete!
  
  Database: SalesDB with 4 filegroups
  Total Rows: ~2,100
  
  Next Steps - Choose Scenario:
  
  🔥 SCENARIO A: บาง Filegroup เสียหาย
     Use Case: Disk failure ใน filegroup เดียว
     
     → รัน Scenario_A_Step_02_Filegroup_Backup_Strategy.sql
     → รัน Scenario_A_Step_03_Restore_Individual_Filegroup.sql
     
     Result: RTO 3-5 นาที (restore เฉพาะที่เสียหาย)
  
  💥 SCENARIO B: Database ทั้งหมดสูญหาย
     Use Case: Server failure, Complete data loss
     
     → รัน Scenario_B_Step_04_Partial_Backup.sql
     → รัน Scenario_B_Step_05_Piecemeal_Restore.sql
     
     Result: RTO 3 นาที (database online) + background restore
*/
