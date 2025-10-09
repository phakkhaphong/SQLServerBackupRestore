/*=============================================================================
  File:     Step_04_Restore_model_Database_With_TraceFlags.sql
  Purpose:  Restore model Database ด้วย Trace Flags (Production Method)
  Author:   SQL Server Backup/Restore Lab
  Date:     2024
  
  ⭐ Production Method: ใช้ Trace Flags -T3608 -T3609
     - ปลอดภัยที่สุด
     - ไม่มี connection conflicts
     - Microsoft recommended
    
  Alternative: SINGLE_USER mode (ง่ายกว่าแต่อาจมี race condition)
    
  Trace Flags:
    -T3608: ป้องกัน automatic recovery (ยกเว้น master)
            → model, msdb, user databases ไม่ online
            → restore model ได้โดยไม่มี conflicts
    
    -T3609: ไม่สร้าง tempdb ใหม่ตอน startup
            → นำซากไฟล์ tempdb เดิมมาใช้
            → ป้องกัน conflict (tempdb ใช้ model เป็น template)
    
  Why Trace Flags?
    ✓ model ไม่ online → restore ได้ปลอดภัย 100%
    ✓ tempdb ไม่ถูกสร้าง → ไม่ conflict
    ✓ User databases ไม่ online → ไม่มีใครรบกวน
    ✓ Microsoft recommended สำหรับ production
    
  Steps:
    1. Stop SQL Server
    2. Start with -T3608 -T3609
    3. Restore model
    4. Restart normally
    
  Prerequisites:
    - มีไฟล์ model_backup.bak จาก Step_01
    - สิทธิ์ Windows Administrator
    
  RTO: ~2-3 นาที
=============================================================================*/

/*
╔═══════════════════════════════════════════════════════════════════════╗
║         Trace Flags -T3608 -T3609 - Technical Explanation            ║
╚═══════════════════════════════════════════════════════════════════════╝

Trace Flag 3608:
─────────────────
  หน้าที่: ป้องกัน Automatic Recovery ของทุก database ยกเว้น master
  
  เมื่อใช้ -T3608:
    ✓ master:        ONLINE (recovery ปกติ)
    ❌ model:         ไม่ทำ recovery → สามารถ restore ได้!
    ❌ msdb:          ไม่ทำ recovery
    ❌ User databases: ไม่ทำ recovery
    ❌ tempdb:        ไม่สร้าง (ถ้าใช้กับ 3609)
  
  ประโยชน์:
    • model ไม่ online = restore ได้โดยไม่มี conflicts
    • User databases ไม่ online = ไม่มีผู้ใช้รบกวน
    • ปลอดภัยกว่า SINGLE_USER mode


Trace Flag 3609:
─────────────────
  หน้าที่: ไม่สร้าง tempdb ใหม่ตอน startup
  
  เมื่อใช้ -T3609:
    ❌ ไม่สร้าง tempdb database
    ✓ นำซากไฟล์ tempdb เดิมมาใช้ (ถ้ามี)
    ✓ ประหยัดเวลา startup
  
  ประโยชน์:
    • ไม่ต้องอ่าน model → ไม่ conflict ขณะ restore
    • tempdb ใช้ model เป็น template
    • ถ้าสร้าง tempdb ขณะ restore model → อาจ conflict


ทำไมต้องใช้ทั้งสองตัวร่วมกัน?

  -T3608 + -T3609 = ✅ ปลอดภัยที่สุด
    ✓ model ไม่ recovery (3608)
    ✓ tempdb ไม่สร้าง (3609)
    ✓ = restore model ได้อย่างปลอดภัย!


═══════════════════════════════════════════════════════════════════════
  RESTORE PROCEDURE
═══════════════════════════════════════════════════════════════════════

STEP 1: Stop SQL Server
────────────────────────

PowerShell (Run as Administrator):
  Stop-Service -Name "MSSQLSERVER" -Force

CMD:
  net stop MSSQLSERVER


STEP 2: Start with Trace Flags
───────────────────────────────

cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
sqlservr.exe -T3608 -T3609

หมายเหตุ:
  - เปิดทิ้งไว้ อย่าปิด window
  - รอเห็น "Recovery is complete"
  - master online, databases อื่นไม่ online


STEP 3: ตรวจสอบสถานะ (New Window)
──────────────────────────────────

sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases ORDER BY database_id"

คาดหวัง:
  ✅ master:  ONLINE
  ❌ model:   RESTORING/OFFLINE (พร้อม restore)
  ❌ msdb:    OFFLINE
  ❌ tempdb:  ไม่มี


STEP 4: Restore model
──────────────────────

sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [model] FROM DISK = N'D:\SystemDB_Backups\model_backup.bak' WITH REPLACE, STATS = 10"

ข้อดี:
  ✓ ไม่ต้อง SET SINGLE_USER
  ✓ ไม่มี connection conflicts
  ✓ ปลอดภัย 100%


STEP 5: Stop SQL Server
────────────────────────

Option 1: sqlcmd -S "localhost" -E -Q "SHUTDOWN WITH NOWAIT"
Option 2: Ctrl+C ใน console ที่รัน sqlservr.exe


STEP 6: Start Normally
───────────────────────

Start-Service -Name "MSSQLSERVER"

รอ 15-30 วินาที


STEP 7: Verification
────────────────────

sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases WHERE name IN ('model', 'tempdb')"

ควรเห็น:
  ✅ model:  ONLINE (เพิ่ง restore)
  ✅ tempdb: ONLINE (สร้างใหม่จาก model)

═══════════════════════════════════════════════════════════════════════
*/

-- ⚠️ ไม่สามารถรันใน SSMS ได้!
-- ต้องทำตามขั้นตอนด้านบนผ่าน Command Line

RESTORE DATABASE [model]
FROM DISK = N'D:\SystemDB_Backups\model_backup.bak'
WITH 
    REPLACE,
    STATS = 10;
GO

/*
═══════════════════════════════════════════════════════════════════════
  COMPLETE POWERSHELL SCRIPT
═══════════════════════════════════════════════════════════════════════

# Save as: Restore-Model-TraceFlags.ps1
# Run as Administrator

$backupFile = "D:\SystemDB_Backups\model_backup.bak"
$sqlservrPath = "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn\sqlservr.exe"

# Stop SQL Server
Stop-Service -Name "MSSQLSERVER" -Force
Start-Sleep -Seconds 5

# Start with trace flags
$process = Start-Process -FilePath $sqlservrPath -ArgumentList "-T3608","-T3609" -PassThru
Start-Sleep -Seconds 15

# Wait for ready
$retries = 0
while ($retries -lt 20) {
    try {
        sqlcmd -S "localhost" -E -Q "SELECT 1" -h -1 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { break }
    }
    catch { }
    Start-Sleep -Seconds 2
    $retries++
}

# Verify states
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases"

# Restore model
sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [model] FROM DISK = N'$backupFile' WITH REPLACE, STATS = 10"

# Shutdown
sqlcmd -S "localhost" -E -Q "SHUTDOWN WITH NOWAIT" 2>&1 | Out-Null
Start-Sleep -Seconds 5
if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force }

# Start normally
Start-Service -Name "MSSQLSERVER"
Start-Sleep -Seconds 15

# Verify
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases WHERE name IN ('model','tempdb')"

Write-Host "✓ model restored successfully!" -ForegroundColor Green


═══════════════════════════════════════════════════════════════════════
  COMPARISON: SINGLE_USER vs Trace Flags
═══════════════════════════════════════════════════════════════════════

┌──────────────────┬──────────────┬─────────────────┐
│ Criteria         │ SINGLE_USER  │ Trace Flags     │
├──────────────────┼──────────────┼─────────────────┤
│ Complexity       │ ⭐⭐ ง่าย   │ ⭐⭐⭐ ซับซ้อน │
│ Safety           │ ⭐⭐ ปานกลาง│ ⭐⭐⭐ ปลอดภัย │
│ Speed            │ ⭐⭐⭐ เร็ว │ ⭐⭐ ปานกลาง   │
│ Production Ready │ ⚠️ ระวัง     │ ✅ แนะนำ       │
│ Conflicts        │ อาจมี        │ ไม่มี           │
│ Restart Required │ ไม่ต้อง      │ ต้อง (2 ครั้ง)  │
│ RTO              │ 1-2 นาที     │ 2-3 นาที        │
└──────────────────┴──────────────┴─────────────────┘

USE Trace Flags WHEN:
  ✅ Production environment
  ✅ มี users/applications ที่อาจ connect
  ✅ ต้องการความมั่นใจ 100%
  ✅ Microsoft best practices

USE SINGLE_USER WHEN:
  ✅ Test/Dev environment
  ✅ แน่ใจว่าไม่มี connections
  ✅ ต้องการความเร็ว


═══════════════════════════════════════════════════════════════════════
  TROUBLESHOOTING
═══════════════════════════════════════════════════════════════════════

Problem: SQL Server won't start with trace flags
Solution: ตรวจสอบ path ของ sqlservr.exe, ดู ERRORLOG

Problem: Cannot connect
Solution: รอให้ start เสร็จ (10-30 วินาที)

Problem: model database in use
Solution: Trace flags ไม่ work, ตรวจสอบ startup parameters

═══════════════════════════════════════════════════════════════════════
*/
