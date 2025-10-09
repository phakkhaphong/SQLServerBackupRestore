/*=============================================================================
  File:     Step_02_Restore_master_Database.sql
  Purpose:  Restore master Database (ต้องใช้ Single-User Mode)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  ⚠️  CRITICAL: master restore แตกต่างจาก user databases!
  
  Requirements:
    - ต้อง start SQL Server ใน single-user mode (-m)
    - ไม่สามารถ restore ผ่าน SSMS ได้
    - ต้องใช้ sqlcmd เท่านั้น
    - SQL Server จะ restart อัตโนมัติหลัง restore
    
  Consequences of Restore:
    - Logins, databases metadata, configurations จะถูกแทนที่
    - User database files ยังอยู่ แต่ metadata มาจาก backup
    - อาจต้อง attach databases ที่สร้างหลัง backup master
    
  Prerequisites:
    - มีไฟล์ master_backup.bak จาก Step_01
    - สิทธิ์ Windows Administrator
    - สามารถ stop/start SQL Server service
    
  WARNING:
    ⚠️  ไม่สามารถรันใน SSMS ได้!
    ⚠️  ทดสอบใน test environment ก่อนเสมอ
    ⚠️  Backup master ปัจจุบันก่อน (ถ้าทำได้)
=============================================================================*/

/*
╔═══════════════════════════════════════════════════════════════════════╗
║             ⚠️  MANUAL PROCEDURE REQUIRED  ⚠️                        ║
╚═══════════════════════════════════════════════════════════════════════╝

ไม่สามารถรันไฟล์นี้ใน SSMS ได้โดยตรง!
ต้องทำตามขั้นตอนด้านล่าง


STEP 1: Stop SQL Server Service
────────────────────────────────

PowerShell (Run as Administrator):
  Stop-Service -Name "MSSQLSERVER" -Force
  # หรือสำหรับ named instance:
  Stop-Service -Name "MSSQL$INSTANCENAME" -Force

Command Prompt (Run as Administrator):
  net stop MSSQLSERVER


STEP 2: Start SQL Server in Single-User Mode
─────────────────────────────────────────────

Method 1: Using sqlservr.exe (แนะนำ)
  
  cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
  sqlservr.exe -m
  
  หมายเหตุ:
  - Console จะแสดง log messages - เปิดทิ้งไว้
  - เห็น "Recovery is complete" = พร้อม restore

Method 2: Using Configuration Manager
  
  1. เปิด SQL Server Configuration Manager
  2. Right-click SQL Server service → Properties
  3. Startup Parameters → เพิ่ม "-m"
  4. Start service
  
  ⚠️ อย่าลืมลบ -m parameter หลัง restore!


STEP 3: Restore master (New Window)
────────────────────────────────────

PowerShell/CMD (New window - Run as Administrator):
  
  sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [master] FROM DISK = N'D:\SystemDB_Backups\master_backup.bak' WITH REPLACE, STATS = 10"


STEP 4: Wait for SQL Server Restart
────────────────────────────────────

  • SQL Server จะ shutdown อัตโนมัติหลัง restore
  • รอ 30 วินาที


STEP 5: Start SQL Server Normally
──────────────────────────────────

PowerShell:
  Start-Service -Name "MSSQLSERVER"

Command Prompt:
  net start MSSQLSERVER

รอ 10-30 วินาที ให้ SQL Server start เสร็จ


STEP 6: Verification
────────────────────

sqlcmd -S "localhost" -E -Q "SELECT @@SERVERNAME; SELECT name FROM sys.databases;"


═══════════════════════════════════════════════════════════════════════
  ACTUAL RESTORE COMMAND (for sqlcmd)
═══════════════════════════════════════════════════════════════════════
*/

-- ⚠️ ต้องรันผ่าน sqlcmd ขณะที่ SQL Server อยู่ใน single-user mode

RESTORE DATABASE [master] 
FROM DISK = N'D:\SystemDB_Backups\master_backup.bak' 
WITH 
    REPLACE,      -- เขียนทับ master database เดิม
    STATS = 10;
GO

/*
  SQL Server จะ shutdown อัตโนมัติ
  รอ 30 วินาที แล้ว start service ปกติ


═══════════════════════════════════════════════════════════════════════
  COMPLETE POWERSHELL SCRIPT
═══════════════════════════════════════════════════════════════════════

# Save as: Restore-Master.ps1
# Run as Administrator

Stop-Service -Name "MSSQLSERVER" -Force
Start-Sleep -Seconds 5

Start-Process -FilePath "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn\sqlservr.exe" `
              -ArgumentList "-m" `
              -NoNewWindow

Start-Sleep -Seconds 10

sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [master] FROM DISK = N'D:\SystemDB_Backups\master_backup.bak' WITH REPLACE"

Start-Sleep -Seconds 30

Start-Service -Name "MSSQLSERVER"

sqlcmd -S "localhost" -E -Q "SELECT @@SERVERNAME, @@VERSION"


═══════════════════════════════════════════════════════════════════════
  TROUBLESHOOTING
═══════════════════════════════════════════════════════════════════════

Problem: "Only SA can restore master"
Solution: ใช้ Windows Authentication ที่มีสิทธิ์ sysadmin

Problem: "Cannot connect to server after restore"
Solution: 
  1. ตรวจสอบ SQL Server service started
  2. ดู error log: C:\Program Files\...\MSSQL\LOG\ERRORLOG
  3. อาจต้อง restore จาก backup อื่น

Problem: "SQL Server won't start"
Solution:
  1. ดู ERRORLOG
  2. ลอง start ใน single-user mode อีกครั้ง
  3. Restore จาก backup ที่ใหม่กว่า/เก่ากว่า

Problem: "User databases ไม่ปรากฏ"
Solution:
  • Backup เก่าเกินไป (ไม่มี metadata ของ databases ใหม่)
  • Attach user databases กลับเข้ามา:
    CREATE DATABASE [YourDB] ON (FILENAME='path') FOR ATTACH;


═══════════════════════════════════════════════════════════════════════
  NEXT STEPS
═══════════════════════════════════════════════════════════════════════

หลัง restore master:
  1. ตรวจสอบ: SELECT name FROM sys.databases;
  2. Restore msdb → Step_03_Restore_msdb_Database.sql
  3. Restore model → Step_04_Restore_model_Database_With_TraceFlags.sql
  4. Attach/Restore user databases

═══════════════════════════════════════════════════════════════════════
*/
