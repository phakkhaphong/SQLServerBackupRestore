/*=============================================================================
  File:     Step_05_Complete_System_Recovery.sql
  Purpose:  Complete System Database Recovery - Full Disaster Recovery
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Disaster Recovery Procedure สำหรับ:
    - SQL Server installation เสียหาย
    - System disk failure
    - Ransomware attack
    - ย้าย SQL Server ไป hardware ใหม่
    
  Recovery Order (ต้องทำตามลำดับ!):
    1. Restore master database (single-user mode -m)
    2. Restart SQL Server
    3. Restore msdb database (Stop Agent ก่อน)
    4. Restore model database (Trace Flags -T3608 -T3609)
    5. Attach/Restore user databases
    
  Prerequisites:
    - Backup files ครบถ้วน (master, msdb, model)
    - SQL Server ติดตั้งแล้ว (version ต้องตรงกัน)
    - สิทธิ์ Windows Administrator
    
  Estimated RTO:
    master:  5-10 นาที
    msdb:    2-3 นาที
    model:   2-3 นาที
    Total:   10-20 นาที
    
  ⚠️  อ่านทั้งหมดก่อนเริ่ม - เป็น procedure guide ไม่ใช่ executable script
=============================================================================*/

/*
╔═══════════════════════════════════════════════════════════════════════╗
║              COMPLETE DISASTER RECOVERY PROCEDURE                     ║
╚═══════════════════════════════════════════════════════════════════════╝


PHASE 1: ASSESS THE DAMAGE
───────────────────────────
□ ตรวจสอบว่า system databases ไหนเสียหาย
□ ตรวจสอบ user database files ยังอยู่หรือไม่
□ ตรวจสอบมี backup files ครบถ้วน
□ ตรวจสอบ SQL Server version


PHASE 2: PREPARE FOR RECOVERY
──────────────────────────────
□ ติดตั้ง SQL Server ใหม่ (ถ้า hardware ใหม่)
  - Version เดียวกันหรือใหม่กว่า
  - Instance name เหมือนเดิม
  - Service accounts settings

□ Copy backup files มายัง server
  - master_backup.bak
  - msdb_backup.bak
  - model_backup.bak
  - User database backups


PHASE 3: RESTORE MASTER (CRITICAL!)
────────────────────────────────────

⚠️ ต้องทำผ่าน sqlcmd เท่านั้น!

Step 3.1: Stop SQL Server
  Stop-Service -Name "MSSQLSERVER" -Force

Step 3.2: Start in Single-User Mode
  cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
  sqlservr.exe -m

Step 3.3: Restore master (New window)
  sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [master] FROM DISK = N'D:\SystemDB_Backups\master_backup.bak' WITH REPLACE"

Step 3.4: Wait for Restart (30 วินาที)

Step 3.5: Start Normally
  Start-Service -Name "MSSQLSERVER"


PHASE 4: VERIFY MASTER RESTORE
───────────────────────────────
sqlcmd -S "localhost" -E -Q "SELECT name FROM sys.databases"
sqlcmd -S "localhost" -E -Q "SELECT name FROM sys.server_principals WHERE type IN ('S','U','G')"


PHASE 5: RESTORE MSDB
─────────────────────

Step 5.1: Stop SQL Agent
  Stop-Service -Name "SQLSERVERAGENT" -Force

Step 5.2: Restore msdb
  sqlcmd -S "localhost" -E -i "Step_03_Restore_msdb_Database.sql"

Step 5.3: Start SQL Agent
  Start-Service -Name "SQLSERVERAGENT"


PHASE 6: RESTORE MODEL (Trace Flags Method)
────────────────────────────────────────────

Method 1: Trace Flags (Production - แนะนำ) ⭐
  
  Stop-Service MSSQLSERVER -Force
  
  cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
  sqlservr.exe -T3608 -T3609
  
  # New window:
  sqlcmd -S localhost -E -Q "RESTORE DATABASE model FROM DISK='D:\SystemDB_Backups\model_backup.bak' WITH REPLACE"
  
  # Shutdown และ restart normally
  SHUTDOWN WITH NOWAIT
  Start-Service MSSQLSERVER
  
  💡 ดูรายละเอียดใน Step_04_Restore_model_Database_With_TraceFlags.sql

Method 2: SINGLE_USER (Quick - Test/Dev)
  
  sqlcmd -S "localhost" -E -Q "ALTER DATABASE model SET SINGLE_USER WITH ROLLBACK IMMEDIATE; RESTORE DATABASE model FROM DISK='D:\SystemDB_Backups\model_backup.bak' WITH REPLACE; ALTER DATABASE model SET MULTI_USER"


PHASE 7: RESTORE USER DATABASES
────────────────────────────────

Option 1: Attach (ถ้าไฟล์ยังอยู่)
  CREATE DATABASE [YourDB] ON
  ( FILENAME = N'D:\Data\YourDB.mdf' ),
  ( FILENAME = N'D:\Data\YourDB_log.ldf' )
  FOR ATTACH;

Option 2: Restore from backup
  RESTORE DATABASE [YourDB] 
  FROM DISK = N'D:\Backups\YourDB.bak'
  WITH REPLACE;


PHASE 8: FINAL VERIFICATION
───────────────────────────
*/

-- ========================================
-- Verification Queries
-- ========================================

-- ทุก databases
SELECT 
    name,
    state_desc,
    recovery_model_desc
FROM sys.databases
ORDER BY database_id;
GO

-- Logins
SELECT 
    name,
    type_desc,
    is_disabled
FROM sys.server_principals
WHERE type IN ('S', 'U', 'G')
    AND name NOT LIKE '##%'
ORDER BY name;
GO

-- SQL Agent Jobs
SELECT 
    name,
    enabled,
    date_created
FROM msdb.dbo.sysjobs
ORDER BY name;
GO

-- Backup History (ล่าสุด)
SELECT TOP 10
    database_name,
    type AS BackupType,
    backup_start_date,
    user_name
FROM msdb.dbo.backupset
ORDER BY backup_start_date DESC;
GO

/*
╔═══════════════════════════════════════════════════════════════════════╗
║                    RECOVERY COMPLETE!                                 ║
╚═══════════════════════════════════════════════════════════════════════╝

  Final Checklist:
    □ ทุก system databases ONLINE
    □ SQL Agent service running
    □ Jobs ทำงานได้
    □ Logins connect ได้
    □ User databases accessible
    □ ทดสอบ backup operation
    
  Key Lessons:
    ✓ System databases backup สำคัญที่สุด
    ✓ master restore ต้องใช้ single-user mode
    ✓ model restore แนะนำใช้ trace flags (production)
    ✓ msdb restore ต้อง stop SQL Agent
    ✓ ทำตามลำดับที่ถูกต้อง
    ✓ Document procedures
    
  Remember:
    • Backup system databases ทุกวัน
    • เก็บ backup ไว้หลายที่
    • Test restore เป็นประจำ
    • มี documented procedures สำหรับฉุกเฉิน

═══════════════════════════════════════════════════════════════════════
*/
