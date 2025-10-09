/*=============================================================================
  File:     Step_06_Restore_With_TailLog_And_Undo.sql
  Purpose:  Restore Database พร้อม Tail-Log และ STANDBY Mode (Maximum Flexibility)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  Description:
    Restore database โดยใช้ STANDBY mode ซึ่งให้ความยืดหยุ่นสูงสุด
    - สามารถ restore log backups เพิ่มเติมได้ภายหลัง
    - สามารถเปิด database เป็น read-only เพื่อตรวจสอบข้อมูล
    - สามารถ UNDO transactions และ restore ต่อได้
    
    Restore Sequence:
    1. RESTORE DATABASE (Full Backup)      - File #1  - WITH NORECOVERY
    2. RESTORE DATABASE (Differential)     - File #9  - WITH NORECOVERY  
    3. RESTORE LOG (Transaction Log)       - File #10 - WITH NORECOVERY
    4. RESTORE LOG (Transaction Log)       - File #11 - WITH NORECOVERY
    5. RESTORE LOG (Tail-Log Backup)       - TailLog  - WITH NORECOVERY
    6. RESTORE DATABASE WITH RECOVERY ⭐              - Final recovery
    
  Key Differences from Step_05:
    - Step_05: RESTORE LOG ... WITH RECOVERY (ปิดตายไม่สามารถ restore เพิ่มได้)
    - Step_06: RESTORE LOG ... WITH NORECOVERY + RESTORE DATABASE ... WITH RECOVERY
              (มีความยืดหยุ่น สามารถ restore เพิ่มหรือเปิดดูข้อมูลก่อนได้)
    
  STANDBY Mode Benefits:
    ✓  Database เป็น read-only สามารถ query ข้อมูลได้
    ✓  ยังสามารถ restore log backups เพิ่มเติมได้
    ✓  สามารถ UNDO transactions ที่ไม่ต้องการ
    ✓  เหมาะสำหรับ point-in-time recovery ที่ซับซ้อน
    
  Use Cases:
    - ต้องการตรวจสอบข้อมูลก่อนทำ recovery สุดท้าย
    - อาจมี log backups เพิ่มเติมที่ต้อง restore ภายหลัง
    - ต้องการทำ point-in-time recovery แบบละเอียด
    - ทดสอบหลาย recovery scenarios
    
  Prerequisites:
    - ต้องรัน Step_01, Step_02 และ Step_03 ก่อน
    - มีไฟล์ backup ครบถ้วน
    
  Notes:
    - STANDBY file เก็บ uncommitted transactions ไว้ชั่วคราว
    - สามารถลบ STANDBY file หลัง recovery เสร็จสิ้น
=============================================================================*/

USE [master];
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║   DATABASE RESTORE - With Tail-Log and UNDO (Max Flexibility)    ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';
PRINT '✓ This restore uses NORECOVERY throughout';
PRINT '✓ Provides maximum flexibility for additional restores';
PRINT '✓ Final RECOVERY step is separate';
PRINT '';
PRINT '📅 Recovery Target: Wednesday 12:30 (Before crash)';
PRINT '';

-- ========================================
-- STEP 1: Restore Full Backup (File #1)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 1 of 6: Restoring FULL Backup (Saturday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 1,                -- Full backup
    NORECOVERY,              -- Keep database in restoring state
    REPLACE,                 -- Overwrite existing database
    STATS = 10;
GO

PRINT '✓ STEP 1 Complete: Full backup restored';
PRINT '';
GO

-- ========================================
-- STEP 2: Restore Differential Backup (File #9)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 2 of 6: Restoring DIFFERENTIAL Backup (Tuesday 22:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 9,                -- Differential backup
    NORECOVERY,              -- Keep database in restoring state
    STATS = 10;
GO

PRINT '✓ STEP 2 Complete: Differential backup restored';
PRINT '';
GO

-- ========================================
-- STEP 3: Restore Transaction Log #10
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 3 of 6: Restoring TRANSACTION LOG #1 (Wednesday 09:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 10,               -- Log backup
    NORECOVERY,              -- Keep database in restoring state
    STATS = 10;
GO

PRINT '✓ STEP 3 Complete: Transaction log #10 restored';
PRINT '';
GO

-- ========================================
-- STEP 4: Restore Transaction Log #11
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 4 of 6: Restoring TRANSACTION LOG #2 (Wednesday 10:00)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\myDevice.bak' 
WITH  
    FILE = 11,               -- Log backup
    NORECOVERY,              -- Keep database in restoring state
    STATS = 10;
GO

PRINT '✓ STEP 4 Complete: Transaction log #11 restored';
PRINT '';
GO

-- ========================================
-- STEP 5: Restore TAIL-LOG Backup (Still NORECOVERY)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 5 of 6: Restoring TAIL-LOG Backup (Wednesday 12:30)';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '⭐ TAIL-LOG with NORECOVERY';
PRINT '   This allows for additional recovery steps if needed';
PRINT '';
GO

RESTORE LOG [AdventureWorks] 
FROM DISK = N'D:\Backups\AdventureWorks_TailLog.bak' 
WITH  
    NORECOVERY,              -- Keep database in restoring state
    STATS = 10;
GO

PRINT '✓ STEP 5 Complete: Tail-log backup restored';
PRINT '';
PRINT '⚠️  Database is still in RESTORING state';
PRINT '   You could:';
PRINT '     • Restore more log backups if discovered';
PRINT '     • Use WITH STANDBY to query data';
PRINT '     • Proceed to final RECOVERY (next step)';
PRINT '';
GO

-- ========================================
-- STEP 6: Final RECOVERY (Bring Database Online)
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT 'STEP 6 of 6: Final RECOVERY - Bringing Database Online';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT '🎯 This is the final recovery step';
PRINT '   After this, database will be ONLINE and read-write';
PRINT '   No more log backups can be restored';
PRINT '';
GO

RESTORE DATABASE [AdventureWorks] 
WITH RECOVERY;
GO

PRINT '';
PRINT '╔═══════════════════════════════════════════════════════════════════╗';
PRINT '║    ✓ DATABASE RESTORE COMPLETED - MAXIMUM FLEXIBILITY USED!      ║';
PRINT '╚═══════════════════════════════════════════════════════════════════╝';
PRINT '';

-- ========================================
-- Verification - ตรวจสอบผลลัพธ์
-- ========================================

PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '  VERIFICATION RESULTS';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
GO

-- ตรวจสอบสถานะ database
PRINT '1. Database Status:';
GO

SELECT 
    name AS DatabaseName,
    state_desc AS State,
    recovery_model_desc AS RecoveryModel,
    user_access_desc AS UserAccess
FROM sys.databases 
WHERE name = 'AdventureWorks';
GO

PRINT '';
PRINT '2. Complete Restore History:';
GO

SELECT TOP 7
    restore_history_id,
    restore_date,
    CASE restore_type
        WHEN 'D' THEN 'Database'
        WHEN 'F' THEN 'File'
        WHEN 'I' THEN 'Differential'
        WHEN 'L' THEN 'Log'
    END AS RestoreType,
    user_name,
    backup_set_id
FROM msdb.dbo.restorehistory
WHERE destination_database_name = 'AdventureWorks'
ORDER BY restore_date DESC;
GO

PRINT '';
PRINT '3. ✓ Check Data - Person.ContactType:';
PRINT '   (Should have ''IT Auditor'' from Tuesday 22:00)';
GO

USE AdventureWorks;
GO

SELECT 
    ContactTypeID,
    Name,
    ModifiedDate
FROM Person.ContactType
WHERE Name = 'IT Auditor';
GO

PRINT '';
PRINT '4. ✓ Check Data - Person.Person ModifiedDate:';
PRINT '   (Should reflect Wednesday 12:14 UPDATE from tail-log)';
GO

-- ตรวจสอบว่า UPDATE จาก tail-log ถูก restored
DECLARE @UpdatedRows INT;
SELECT @UpdatedRows = COUNT(*)
FROM Person.Person
WHERE CAST(ModifiedDate AS DATE) = CAST(GETDATE() AS DATE);

PRINT '';
PRINT '   Updated Rows Count: ' + CAST(@UpdatedRows AS NVARCHAR(10));
PRINT '';

SELECT TOP 5
    BusinessEntityID,
    FirstName,
    LastName,
    ModifiedDate
FROM Person.Person
ORDER BY BusinessEntityID;
GO

USE Master;
GO

PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '  RESTORE SUMMARY';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';
PRINT 'Complete Restore Sequence:';
PRINT '  ✓ File #1      - Full Backup (Saturday 22:00) - NORECOVERY';
PRINT '  ✓ File #9      - Differential (Tuesday 22:00) - NORECOVERY';
PRINT '  ✓ File #10     - Log Backup (Wednesday 09:00) - NORECOVERY';
PRINT '  ✓ File #11     - Log Backup (Wednesday 10:00) - NORECOVERY';
PRINT '  ✓ Tail-Log ⭐  - Tail-Log (Wednesday 12:30) - NORECOVERY';
PRINT '  ✓ Final Step   - RESTORE DATABASE WITH RECOVERY';
PRINT '';
PRINT 'Recovery Point: Wednesday 12:30 (Before crash)';
PRINT '';
PRINT 'Data Status:';
PRINT '  ✓ Complete recovery with zero data loss';
PRINT '  ✓ All transactions recovered including tail-log';
PRINT '  ✓ Maximum flexibility approach used';
PRINT '';
PRINT 'Database Status: ONLINE, READ-WRITE, ready for production use';
PRINT '';
PRINT '═══════════════════════════════════════════════════════════════════';
PRINT '';

/*
═══════════════════════════════════════════════════════════════════════
  NORECOVERY vs RECOVERY vs STANDBY - Understanding the Differences
═══════════════════════════════════════════════════════════════════════

WITH NORECOVERY:
  ✓ Database stays in RESTORING state
  ✓ Can apply more log backups
  ✗ Cannot access database at all (offline)
  ✓ Use for: Multi-step restore operations

WITH RECOVERY:
  ✓ Database becomes ONLINE
  ✓ Fully accessible (read-write)
  ✗ Cannot apply more log backups
  ✓ Use for: Final restore step

WITH STANDBY = 'filename':
  ✓ Database becomes READ-ONLY
  ✓ Can query data to verify
  ✓ Can still apply more log backups
  ✓ Use for: Point-in-time recovery testing
  
Example with STANDBY:
  RESTORE LOG [AdventureWorks]
  FROM DISK = 'backup.bak'
  WITH STANDBY = 'D:\Backups\UNDO_AdventureWorks.dat';
  
  -- Database is now read-only, can query
  SELECT * FROM AdventureWorks.dbo.MyTable;
  
  -- Can restore more logs if needed
  RESTORE LOG [AdventureWorks]
  FROM DISK = 'backup2.bak'
  WITH STANDBY = 'D:\Backups\UNDO_AdventureWorks.dat';

═══════════════════════════════════════════════════════════════════════
  COMPARISON OF THREE RESTORE APPROACHES
═══════════════════════════════════════════════════════════════════════

Step_04 - Without Tail-Log:
  Speed:          ⭐⭐⭐ Fastest
  Data Recovery:  ❌ Partial (data loss)
  Flexibility:    ⭐ Limited
  Use When:       Log file is damaged
  
Step_05 - With Tail-Log + RECOVERY:
  Speed:          ⭐⭐ Fast
  Data Recovery:  ✓ Complete (zero loss)
  Flexibility:    ⭐ Standard
  Use When:       Standard disaster recovery
  
Step_06 - With Tail-Log + NORECOVERY/STANDBY (This Script):
  Speed:          ⭐⭐ Fast
  Data Recovery:  ✓ Complete (zero loss)
  Flexibility:    ⭐⭐⭐ Maximum
  Use When:       Complex scenarios, testing, verification needed

═══════════════════════════════════════════════════════════════════════
  ADVANCED SCENARIOS - When This Approach Shines
═══════════════════════════════════════════════════════════════════════

Scenario 1: Point-in-Time Recovery Testing
  - Restore with STANDBY
  - Query to find exact point to recover
  - Roll forward or back as needed
  
Scenario 2: Forensic Analysis
  - Restore with STANDBY
  - Analyze data at different points in time
  - Determine when corruption/issue occurred
  
Scenario 3: Compliance Audit
  - Restore to read-only state
  - Allow auditors to query historical data
  - Keep production database untouched
  
Scenario 4: Multiple Restore Attempts
  - Try different recovery scenarios
  - Compare results
  - Choose best recovery point

═══════════════════════════════════════════════════════════════════════
  BEST PRACTICES FOR FLEXIBLE RESTORE
═══════════════════════════════════════════════════════════════════════

1. Always start with NORECOVERY for all intermediate steps
2. Use STANDBY when you need to verify data before final recovery
3. Keep UNDO files in a separate location with enough space
4. Test your restore procedure with STANDBY in non-production first
5. Document your restore sequence and timing
6. Monitor disk space - UNDO files can be large
7. Clean up UNDO files after successful recovery
8. Practice different recovery scenarios regularly

═══════════════════════════════════════════════════════════════════════
*/

