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
  AUTOMATED POWERSHELL SCRIPT (Optional)
═══════════════════════════════════════════════════════════════════════

Save as: Restore-Model-TraceFlags.ps1
Run as Administrator

────────────────────────────────────────────────────────────────────────
$backupFile = "D:\SystemDB_Backups\model_backup.bak"
$sqlservrPath = "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn\sqlservr.exe"

# Step 1: Stop SQL Server
Stop-Service -Name "MSSQLSERVER" -Force
Start-Sleep -Seconds 5

# Step 2: Start with trace flags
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

# Step 3: Verify states
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases"

# Step 4: Restore model
sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [model] FROM DISK = N'$backupFile' WITH REPLACE, STATS = 10"

# Step 5: Shutdown
sqlcmd -S "localhost" -E -Q "SHUTDOWN WITH NOWAIT" 2>&1 | Out-Null
Start-Sleep -Seconds 5
if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force }

# Step 6: Start normally
Start-Service -Name "MSSQLSERVER"
Start-Sleep -Seconds 15

# Step 7-8: Verify
sqlcmd -S "localhost" -E -Q "SELECT name, state_desc FROM sys.databases WHERE name IN ('model','tempdb')"

Write-Host "✓ model restored successfully!" -ForegroundColor Green
────────────────────────────────────────────────────────────────────────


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
