/*=============================================================================
  File:     Step_04_Restore_model_Database_With_TraceFlags.sql
  Purpose:  Restore model Database (Microsoft Best Practice)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  ✅ Microsoft Best Practice:
     ใช้ Trace Flags -T3608 -T3609
     → ปลอดภัยที่สุดสำหรับ Production
     → ไม่มี connection conflicts
  
  What are Trace Flags?
    -T3608 = ป้องกัน automatic recovery (ยกเว้น master)
             → model ไม่ online → restore ได้!
    
    -T3609 = ไม่สร้าง tempdb ตอน startup
             → ไม่ conflict กับ model (tempdb ใช้ model เป็น template)
  
  Prerequisites:
    - มีไฟล์ model_backup.bak จาก Step_01
    - สิทธิ์ Windows Administrator
    - RTO: ~2-3 นาที
=============================================================================*/

/*
╔═══════════════════════════════════════════════════════════════════════╗
║              Microsoft Recommended Restore Procedure                 ║
╚═══════════════════════════════════════════════════════════════════════╝

Why -T3608 -T3609?
  ✅ model ไม่ online → restore ได้ปลอดภัย 100%
  ✅ tempdb ไม่ถูกสร้าง → ไม่ conflict
  ✅ User databases ไม่ online → ไม่มีใครรบกวน


═══════════════════════════════════════════════════════════════════════
  8-STEP RESTORE PROCEDURE
═══════════════════════════════════════════════════════════════════════

STEP 1: Stop SQL Server
────────────────────────
PowerShell (Run as Administrator):
  Stop-Service -Name "MSSQLSERVER" -Force


STEP 2: Start with Trace Flags
───────────────────────────────
cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
sqlservr.exe -T3608 -T3609

⚠️ เปิดทิ้งไว้ อย่าปิด window
⚠️ รอเห็น "Recovery is complete" (10-30 วินาที)


STEP 3: ตรวจสอบสถานะ (เปิด Window ใหม่)
────────────────────────────────────────
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases ORDER BY database_id"

Expected:
  ✅ master  = ONLINE
  ❌ model   = RESTORING/OFFLINE
  ❌ msdb    = OFFLINE
  ❌ tempdb  = ไม่มี


STEP 4: Restore model Database
───────────────────────────────
sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [model] FROM DISK = N'D:\SystemDB_Backups\model_backup.bak' WITH REPLACE, STATS = 10"

✅ ไม่มี conflicts, ไม่ต้อง SINGLE_USER


STEP 5: Shutdown SQL Server
────────────────────────────
sqlcmd -S "localhost" -E -Q "SHUTDOWN WITH NOWAIT"

(หรือ Ctrl+C ใน console ที่รัน sqlservr.exe)


STEP 6: Start Service ปกติ
───────────────────────────
Start-Service -Name "MSSQLSERVER"

รอ 15-30 วินาที


STEP 7: Verification
────────────────────
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases WHERE name IN ('model', 'tempdb')"

Expected:
  ✅ model  = ONLINE
  ✅ tempdb = ONLINE (สร้างใหม่จาก model ที่ restore แล้ว)


STEP 8: Test
────────────
sqlcmd -S "localhost" -E -Q "SELECT @@VERSION"

✅ Done!

═══════════════════════════════════════════════════════════════════════
*/

═══════════════════════════════════════════════════════════════════════
  AUTOMATED POWERSHELL SCRIPT
═══════════════════════════════════════════════════════════════════════

ต้องการ Automate ทั้ง 8 steps?
  
  ✅ ใช้ PowerShell script พร้อมใช้งาน:
     📁 Restore-Model-TraceFlags.ps1.txt
  
  วิธีใช้:
    1. เปลี่ยนนามสกุลเป็น .ps1
    2. Run as Administrator
    3. Script จะทำทุกขั้นตอนอัตโนมัติ (~3 นาที)
  
  หมายเหตุ:
    • ใช้นามสกุล .ps1.txt เพื่อป้องกันการรันโดยไม่ตั้งใจ
    • ตรวจสอบ paths ในไฟล์ก่อนใช้งาน
    • มี error handling และ verification ครบถ้วน


═══════════════════════════════════════════════════════════════════════
  TROUBLESHOOTING
═══════════════════════════════════════════════════════════════════════

Problem: SQL Server won't start with trace flags
  → ตรวจสอบ path ของ sqlservr.exe
  → ดู ERRORLOG ใน ...\MSSQL\Log\

Problem: Cannot connect
  → รอให้ start เสร็จ (10-30 วินาที)
  → ลอง sqlcmd -S "localhost" -E -Q "SELECT 1"

Problem: model database in use
  → Trace flags ไม่ work
  → ตรวจสอบ startup parameters ว่ามี -T3608 -T3609

═══════════════════════════════════════════════════════════════════════
*/
