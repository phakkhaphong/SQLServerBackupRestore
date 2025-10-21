# System Databases Backup & Restore - master, msdb, model

This guide and scripts provide essential knowledge and practical steps for backing up and restoring SQL Server system databases (master, msdb, model). Mastering these procedures is critical for any SQL Server administrator to ensure database availability and recoverability.

คู่มือและสคริปต์สำหรับการ Backup และ Restore ฐานข้อมูลระบบของ SQL Server (System Databases) ซึ่งเป็นส่วนสำคัญที่สุดของ SQL Server

## 🎯 ภาพรวมของ Lab

**System Databases** เป็นหัวใจสำคัญของการทำงานของ SQL Server หากฐานข้อมูลเหล่านี้เสียหาย SQL Server จะไม่สามารถเริ่มต้นทำงานได้อย่างถูกต้อง หรืออาจนำไปสู่การสูญเสียข้อมูลการกำหนดค่าที่สำคัญ Lab นี้จะแนะนำวิธีการสำรองและกู้คืนฐานข้อมูลระบบแต่ละประเภทอย่างละเอียด เพื่อให้มั่นใจว่าคุณสามารถกู้คืน SQL Server กลับมาทำงานได้อย่างรวดเร็วและมีประสิทธิภาพ

### ฐานข้อมูลระบบที่ต้อง Backup

| Database | Priority | เนื้อหา | ผลกระทบหากเสียหาย |
|----------|----------|---------|-------------------|
| **master** | 🔴 CRITICAL | Metadata ทั้งหมด, Logins, Configurations | ❌ SQL Server ใช้งานไม่ได้ |
| **msdb** | 🟠 HIGH | SQL Agent jobs, Backup history, Alerts | ⚠️ สูญเสีย jobs และ history |
| **model** | 🟡 MEDIUM | Template สำหรับ databases ใหม่ | ⚠️ Databases ใหม่ใช้ default |
| **tempdb** | ⚪ SKIP | Temporary data | ✓ สร้างใหม่ทุกครั้ง (ไม่ต้อง backup) |

## 📂 ไฟล์และลำดับการใช้งาน

| ลำดับ | ไฟล์ | วัตถุประสงค์ | รายละเอียด | ระยะเวลา |
|-------|------|-------------|-------------|---------|
| 1️⃣ | `Step_01_Backup_System_Databases.sql` | สำรองฐานข้อมูลระบบ | สคริปต์สำหรับสำรองฐานข้อมูล `master`, `msdb`, และ `model` ไปยังตำแหน่งที่กำหนด | ~2 นาที |
| 2️⃣ | `Step_02_Restore_master_Database.sql` | กู้คืน `master` | สคริปต์สำหรับกู้คืนฐานข้อมูล `master` ซึ่งต้องดำเนินการในโหมด Single-User | ~5 นาที |
| 3️⃣ | `Step_03_Restore_msdb_Database.sql` | กู้คืน `msdb` | สคริปต์สำหรับกู้คืนฐานข้อมูล `msdb` โดยต้องหยุด SQL Server Agent ก่อน | ~2 นาที |
| 4️⃣ | `Step_04_Restore_model_Database_With_TraceFlags.sql` | กู้คืน `model` | สคริปต์สำหรับกู้คืนฐานข้อมูล `model` โดยใช้ Trace Flags (-T3608 -T3609) ซึ่งเป็นวิธีแนะนำสำหรับ Production | ~3 นาที |
| 🤖 | `Restore-Model-TraceFlags.ps1.txt` | อัตโนมัติ `model` Restore | สคริปต์ PowerShell สำหรับการกู้คืน `model` database แบบอัตโนมัติด้วย Trace Flags (ทางเลือก) | ~3 นาที |

## ⚠️ ความสำคัญของ master Database

### master Database เก็บอะไรบ้าง?

```
master Database (🔴 CRITICAL)
├── System Metadata
│   ├── รายชื่อ databases ทั้งหมด
│   ├── ตำแหน่งไฟล์ของแต่ละ database
│   └── Database properties และ settings
│
├── Security
│   ├── Server logins (SA, Windows accounts)
│   ├── Server-level permissions
│   └── Credentials และ passwords
│
├── Server Objects
│   ├── Linked servers
│   ├── Endpoints
│   └── Server triggers
│
└── Configuration
    ├── sp_configure settings
    ├── Server properties
    └── Collation settings
```

### ถ้า master เสียหาย?

```
❌ ผลกระทบ:
   • SQL Server start ไม่ได้
   • ไม่รู้ว่ามี databases อะไรบ้าง
   • Logins หายหมด
   • Linked servers หาย
   • Configurations หาย

⚠️ แต่:
   • User database files ยังอยู่!
   • สามารถ restore master แล้ว attach databases กลับได้
```

## 🚀 Quick Start

### ขั้นตอนที่ 1: Backup System Databases

```powershell
# สร้าง folder
New-Item -Path "D:\SystemDB_Backups" -ItemType Directory -Force

# รัน backup
cd system_databases_backup
sqlcmd -S "localhost" -E -i "Step_01_Backup_System_Databases.sql"
```

**ผลลัพธ์:**
- ✅ master_backup.bak
- ✅ msdb_backup.bak
- ✅ model_backup.bak

### ขั้นตอนที่ 2: Restore master (ซับซ้อน!)

⚠️ **CANNOT run through SSMS!** ต้องใช้ sqlcmd

```powershell
# 1. Stop SQL Server
Stop-Service -Name "MSSQLSERVER" -Force

# 2. Start in single-user mode
cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
Start-Process sqlservr.exe -ArgumentList "-m"

# 3. Restore master (new PowerShell window)
sqlcmd -S "localhost" -E -Q "RESTORE DATABASE [master] FROM DISK = N'D:\SystemDB_Backups\master_backup.bak' WITH REPLACE"

# 4. Wait for restart (~30 seconds)

# 5. Start SQL Server normally
Start-Service -Name "MSSQLSERVER"
```

### ขั้นตอนที่ 3: Restore msdb

```powershell
# Stop SQL Agent first
Stop-Service -Name "SQLSERVERAGENT" -Force

# Restore msdb
sqlcmd -S "localhost" -E -i "Step_03_Restore_msdb_Database.sql"

# Start SQL Agent
Start-Service -Name "SQLSERVERAGENT"
```

### ขั้นตอนที่ 4: Restore model (Trace Flags Method) ⭐

**วิธีที่ 1: Manual (ดู Step_04 สำหรับรายละเอียด)**
```powershell
# Quick commands:
Stop-Service MSSQLSERVER -Force
cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
sqlservr.exe -T3608 -T3609

# (New window) Restore
sqlcmd -S localhost -E -Q "RESTORE DATABASE model FROM DISK='D:\SystemDB_Backups\model_backup.bak' WITH REPLACE"

# Restart
Start-Service MSSQLSERVER
```

**วิธีที่ 2: Automated PowerShell Script (แนะนำ)** 🤖
```powershell
# เปลี่ยนนามสกุลให้รันได้
ren "Restore-Model-TraceFlags.ps1.txt" "Restore-Model-TraceFlags.ps1"

# Run as Administrator
.\Restore-Model-TraceFlags.ps1

# Script จะทำทั้ง 8 steps อัตโนมัติ:
#   ✓ Stop SQL Server
#   ✓ Start with trace flags
#   ✓ Verify states
#   ✓ Restore model
#   ✓ Shutdown
#   ✓ Start normally
#   ✓ Verify results
#   ✓ Test connectivity
```

## 📅 Backup Schedule แนะนำ

### Production Environment

```
🔴 master Database:
   ───────────────────────────────────────────
   📅 Backup หลังการเปลี่ยนแปลงทันที:
      • สร้าง/ลบ database
      • เปลี่ยนแปลง logins/permissions
      • แก้ไข linked servers
      • เปลี่ยนแปลง configurations
   
   📅 Automated Backup:
      • ทุกวัน 23:00 น.
      • Retention: 30 วัน

🟠 msdb Database:
   ───────────────────────────────────────────
   📅 Backup หลังการเปลี่ยนแปลงทันที:
      • สร้าง/แก้ไข SQL Agent jobs
      • Setup maintenance plans
      • Configure database mail
   
   📅 Automated Backup:
      • ทุกวัน 23:10 น.
      • Retention: 30 วัน

🟡 model Database:
   ───────────────────────────────────────────
   📅 Backup หลังการเปลี่ยนแปลง:
      • Customize default settings
      • เพิ่ม objects ที่ต้องการทุก database
   
   📅 Automated Backup:
      • สัปดาห์ละครั้ง
      • Retention: 14 วัน
```

### Development/Test Environment

```
📅 Weekly Backup (ก่อนวันหยุดสุดสัปดาห์):
   • master, msdb, model
   • หรือหลังการเปลี่ยนแปลงสำคัญ
```

## 💥 Disaster Recovery Scenarios

### Scenario 1: master เสียหายเพียงอย่างเดียว

```
สถานการณ์: master database corrupt/lost
ผลกระทบ:   SQL Server start ไม่ได้
Urgency:    🔴 CRITICAL - แก้ไขทันที!

Recovery Steps:
  1. Start SQL Server (-m single-user mode)
  2. Restore master from backup
  3. SQL Server restart อัตโนมัติ
  4. Verify databases และ logins

RTO: ~5-10 นาที
```

### Scenario 2: msdb เสียหาย

```
สถานการณ์: msdb database corrupt/lost
ผลกระทบ:   SQL Agent jobs หาย, backup history หาย
Urgency:    🟠 HIGH - แก้ไขเร็วๆ

Recovery Steps:
  1. Stop SQL Agent
  2. Restore msdb (REPLACE)
  3. Start SQL Agent
  4. Verify jobs และ schedules

RTO: ~3-5 นาที
```

### Scenario 3: model เสียหาย

```
สถานการณ์: model database corrupt/lost
ผลกระทบ:   Databases ใหม่ใช้ default settings, tempdb อาจมีปัญหา
Urgency:    🟡 MEDIUM

Recovery Steps (2 วิธี):

  วิธีที่ 1: SINGLE_USER Mode (ง่าย - Test/Dev)
    1. Set model SINGLE_USER
    2. Restore model (REPLACE)
    3. Set model MULTI_USER
    RTO: ~1-2 นาที

  วิธีที่ 2: Trace Flags (แนะนำ - Production) ⭐
    1. Stop SQL Server
    2. Start with -T3608 -T3609
    3. Restore model (ไม่ต้อง SINGLE_USER)
    4. Restart SQL Server ปกติ
    RTO: ~3-5 นาที

Trace Flags:
  -T3608: ป้องกัน auto recovery (ยกเว้น master)
  -T3609: ไม่สร้าง tempdb ใหม่
```

### Scenario 4: ทุก System Databases เสียหาย (Complete Disaster)

```
สถานการณ์: Server failure, Disk failure, Ransomware
ผลกระทบ:   SQL Server ใช้งานไม่ได้เลย
Urgency:    🔴 CRITICAL - Emergency!

Recovery Steps:
  1. ติดตั้ง SQL Server ใหม่ (ถ้า hardware ใหม่)
  2. Restore master (single-user mode)
  3. Restart SQL Server
  4. Restore msdb
  5. Restore model  
  6. Attach/Restore user databases

RTO: ~15-30 นาที (ไม่รวม SQL Server installation)
```

## 🔧 Trace Flags สำหรับ model Restore

### ทำไมต้องใช้ Trace Flags?

**ปัญหาของการ restore model แบบปกติ:**
```
SQL Server Startup:
  1. Start SQL Server
  2. อ่าน model database
  3. สร้าง tempdb จาก model template
  4. Recovery databases อื่นๆ

ถ้า restore model ระหว่างนี้:
  ❌ model อาจถูกใช้งานโดย process อื่น
  ❌ tempdb กำลังถูกสร้างจาก model → conflict!
  ❌ SINGLE_USER mode อาจมี race condition
```

**Solution: Trace Flags -T3608 และ -T3609**

| Trace Flag | หน้าที่ | ผลลัพธ์ |
|------------|---------|---------|
| **-T3608** | ป้องกัน auto recovery ยกเว้น master | databases อื่นไม่ online |
| **-T3609** | ไม่สร้าง tempdb ใหม่ | ใช้ไฟล์เดิม (หรือไม่มี) |

**ข้อดี:**
- ✅ model ไม่ online → restore ได้ปลอดภัย
- ✅ tempdb ไม่ถูกสร้าง → ไม่ conflict
- ✅ ไม่มี connection conflicts
- ✅ Microsoft แนะนำสำหรับ production

### เปรียบเทียบวิธี Restore model

| Method | Complexity | Safety | Speed | Production |
|--------|------------|--------|-------|------------|
| **SINGLE_USER** | ⭐⭐ | ⭐⭐ | ⭐⭐⭐ | ⚠️ ระวัง |
| **Trace Flags** | ⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐ | ✅ แนะนำ |

### Quick Command

```powershell
# Stop SQL Server
Stop-Service MSSQLSERVER -Force

# Start with trace flags
cd "C:\Program Files\Microsoft SQL Server\MSSQL15.MSSQLSERVER\MSSQL\Binn"
sqlservr.exe -T3608 -T3609

# Restore (new window)
sqlcmd -S localhost -E -Q "RESTORE DATABASE [model] FROM DISK='D:\SystemDB_Backups\model_backup.bak' WITH REPLACE"

# Restart normally
SHUTDOWN WITH NOWAIT
Start-Service MSSQLSERVER
```

---

## 🤖 PowerShell Automation Script

### Restore-Model-TraceFlags.ps1.txt

**ไฟล์นี้คืออะไร?**
- PowerShell script พร้อมใช้งานสำหรับ automate การ restore model database
- ใช้ Trace Flags method (Microsoft Best Practice)
- ทำทั้ง 8 steps อัตโนมัติพร้อม error handling

**ทำไมใช้นามสกุล .ps1.txt?**
```
✅ Safety First:
   • ป้องกันการรันโดยไม่ตั้งใจ (double-click ไม่รัน)
   • ต้องเปลี่ยนนามสกุลเป็น .ps1 ก่อนใช้งาน
   • ให้โอกาสตรวจสอบและปรับแต่ง paths ก่อน
```

**Features:**
- ✅ Error handling ครบถ้วน (ถ้า fail จะ cleanup อัตโนมัติ)
- ✅ Verification ทุก step
- ✅ Progress reporting พร้อม colored output
- ✅ Automatic retry mechanism (รอ SQL Server ready)
- ✅ Configuration ที่ต้นไฟล์ (ปรับแต่งง่าย)

**วิธีใช้งาน:**

```powershell
# 1. ตรวจสอบและปรับแต่ง configuration
notepad Restore-Model-TraceFlags.ps1.txt

# แก้ไข paths ตามความเหมาะสม:
#   $backupFile = "D:\SystemDB_Backups\model_backup.bak"
#   $sqlservrPath = "C:\Program Files\..."
#   $serviceName = "MSSQLSERVER"  # หรือ instance name

# 2. เปลี่ยนนามสกุล
ren "Restore-Model-TraceFlags.ps1.txt" "Restore-Model-TraceFlags.ps1"

# 3. Run as Administrator
.\Restore-Model-TraceFlags.ps1

# หรือ bypass execution policy
PowerShell -ExecutionPolicy Bypass -File Restore-Model-TraceFlags.ps1
```

**Expected Output:**
```
═══════════════════════════════════════════════════════════
  Restore model Database - Microsoft Best Practice
  Using Trace Flags -T3608 -T3609
═══════════════════════════════════════════════════════════

✓ Backup file found: D:\SystemDB_Backups\model_backup.bak

[Step 1/8] Stopping SQL Server...
✓ SQL Server stopped

[Step 2/8] Starting SQL Server with Trace Flags -T3608 -T3609...
✓ SQL Server started with trace flags (PID: 12345)

[Step 3/8] Waiting for SQL Server to be ready...
✓ SQL Server is ready

[Step 3b/8] Verifying database states...
name     state_desc
master   ONLINE
model    RESTORING
msdb     OFFLINE

[Step 4/8] Restoring model database...
✓ model database restored successfully

[Step 5/8] Shutting down SQL Server...
✓ SQL Server stopped

[Step 6/8] Starting SQL Server normally...
✓ SQL Server started normally

[Step 7/8] Verifying model and tempdb status...
name     state_desc  create_date
model    ONLINE      2024-XX-XX
tempdb   ONLINE      2024-XX-XX (just created!)

[Step 8/8] Running final connectivity test...
✓ SQL Server is fully operational

═══════════════════════════════════════════════════════════
  ✅ model Database Restored Successfully!
═══════════════════════════════════════════════════════════
```

**Troubleshooting:**

| ปัญหา | สาเหตุ | แก้ไข |
|-------|--------|-------|
| "Cannot find path" | sqlservr.exe path ผิด | แก้ไข `$sqlservrPath` ในไฟล์ |
| "Access denied" | ไม่ได้ run as Administrator | Run PowerShell as Administrator |
| "Backup file not found" | Path ไม่ถูกต้อง | แก้ไข `$backupFile` |
| Script ไม่รัน | Execution policy | ใช้ `-ExecutionPolicy Bypass` |
| SQL Server ไม่ start | Service name ผิด | ตรวจสอบ `$serviceName` |

**ข้อดีเมื่อเทียบกับ Manual:**

| คุณสมบัติ | Manual | Script |
|----------|--------|--------|
| Error Handling | ❌ | ✅ Auto cleanup |
| Verification | ⚠️ Manual | ✅ Automatic |
| Retry Logic | ❌ | ✅ 20 retries |
| Progress Reporting | ⚠️ ต้องดูเอง | ✅ Clear output |
| Consistency | ⚠️ อาจพลาด step | ✅ ทุกครั้งเหมือนกัน |
| Speed | ~3 นาที | ~3 นาที |

**เมื่อไหร่ควรใช้ Manual vs Script:**

✅ **ใช้ Script เมื่อ:**
- Production environment (ต้องการความแม่นยำ)
- ไม่คุ้นเคยกับ trace flags method
- ต้องการ documentation (script เป็น documentation)
- ทำบ่อยๆ (automation ลด human error)

✅ **ใช้ Manual เมื่อ:**
- เรียนรู้วิธีการ (เพื่อเข้าใจทุก step)
- Troubleshooting (เห็นปัญหาได้ชัดเจน)
- Custom scenario (ต้อง adapt steps)

---

## 🛡️ Best Practices

### 1. Backup Strategy

✅ **ควรทำ:**
- Backup system databases ทุกวัน
- Backup ทันทีหลังการเปลี่ยนแปลงสำคัญ
- ใช้ COMPRESSION และ CHECKSUM
- เก็บ backup ไว้หลายที่ (onsite + offsite)
- Encrypt backup files (มี sensitive data)

❌ **ไม่ควรทำ:**
- ลืม backup system databases
- เก็บ backup เพียงที่เดียว
- ไม่ test restore
- ไม่ document procedures

### 2. Storage Strategy

```
Primary Location:   D:\SystemDB_Backups\
                   ├── master_backup.bak
                   ├── msdb_backup.bak
                   └── model_backup.bak

Secondary Location: \\BackupServer\SystemDB\
                   └── Daily copies

Offsite Storage:    Azure Blob Storage / AWS S3
                   └── Encrypted copies
```

### 3. Automation (SQL Agent Job)

```sql
-- สร้าง Job สำหรับ backup system databases
USE msdb;
GO

EXEC dbo.sp_add_job
    @job_name = N'Daily System Database Backup';

EXEC dbo.sp_add_jobstep
    @job_name = N'Daily System Database Backup',
    @step_name = N'Backup System Databases',
    @command = N'
        BACKUP DATABASE [master] TO DISK = N''D:\SystemDB_Backups\master.bak'' WITH COMPRESSION, INIT;
        BACKUP DATABASE [msdb] TO DISK = N''D:\SystemDB_Backups\msdb.bak'' WITH COMPRESSION, INIT;
        BACKUP DATABASE [model] TO DISK = N''D:\SystemDB_Backups\model.bak'' WITH COMPRESSION, INIT;
    ';

EXEC dbo.sp_add_schedule
    @schedule_name = N'Daily at 11 PM',
    @freq_type = 4,  -- Daily
    @active_start_time = 230000;  -- 23:00:00

EXEC dbo.sp_attach_schedule
    @job_name = N'Daily System Database Backup',
    @schedule_name = N'Daily at 11 PM';

EXEC dbo.sp_add_jobserver
    @job_name = N'Daily System Database Backup';
```

### 4. Monitoring และ Alerts

```sql
-- ตรวจสอบ backup ล่าสุด
SELECT 
    database_name,
    MAX(backup_finish_date) AS LastBackup,
    DATEDIFF(HOUR, MAX(backup_finish_date), GETDATE()) AS HoursAgo
FROM msdb.dbo.backupset
WHERE database_name IN ('master', 'msdb', 'model')
GROUP BY database_name;

-- Alert ถ้าไม่มี backup มากกว่า 48 ชั่วโมง
IF EXISTS (
    SELECT 1 
    FROM msdb.dbo.backupset
    WHERE database_name = 'master'
    HAVING DATEDIFF(HOUR, MAX(backup_finish_date), GETDATE()) > 48
)
BEGIN
    -- Send alert
    EXEC msdb.dbo.sp_send_dbmail
        @recipients = 'dba@company.com',
        @subject = 'URGENT: master database backup overdue!',
        @body = 'master database has not been backed up for over 48 hours.';
END
```

## 🔍 Troubleshooting

### ปัญหาที่พบบ่อย - master Restore

#### Problem 1: "Only the SA can restore master"
```
Error: Msg 3110, Only members of sysadmin role can restore master

Solution:
  • ต้องใช้ login ที่เป็น sysadmin
  • ใช้ Windows Authentication ที่เป็น local administrator
  • ใช้ SA account (ถ้า enable ไว้)
```

#### Problem 2: "Cannot restore master - server must be in single-user mode"
```
Error: Master database cannot be restored while server is multi-user

Solution:
  1. Stop SQL Server
  2. Start with -m parameter (single-user mode)
  3. Restore through sqlcmd
  
  Commands:
    Stop-Service MSSQLSERVER
    sqlservr.exe -m
    sqlcmd -E -Q "RESTORE DATABASE master FROM DISK='...' WITH REPLACE"
```

#### Problem 3: "SQL Server won't start after master restore"
```
Symptoms: SQL Server service fails to start

Possible Causes:
  1. Backup file เก่าเกินไป (incompatible version)
  2. Backup file เสียหาย
  3. Disk space ไม่พอ
  4. File paths ไม่ถูกต้อง

Solutions:
  1. ดู ERRORLOG: C:\Program Files\...\MSSQL\LOG\ERRORLOG
  2. ลอง restore จาก backup อื่น
  3. Rebuild master database (last resort):
     setup.exe /ACTION=REBUILDDATABASE
```

#### Problem 4: "User databases ไม่ปรากฏหลัง restore master"
```
Situation: หลัง restore master แล้ว user databases หาย

Reason: Backup เก่าเกินไป (ไม่มี metadata ของ databases ที่สร้างภายหลัง)

Solution:
  • Attach user databases กลับเข้ามา:
    CREATE DATABASE [YourDB] ON (FILENAME='path\to\mdf') FOR ATTACH;
  • หรือ restore จาก backup ใหม่กว่า
```

### ปัญหาที่พบบ่อย - msdb Restore

#### Problem 1: "Cannot restore msdb - in use"
```
Error: Database is in use

Solution:
  1. Stop SQL Server Agent
  2. Kill connections: ALTER DATABASE msdb SET SINGLE_USER WITH ROLLBACK IMMEDIATE
  3. Restore
  4. Set back: ALTER DATABASE msdb SET MULTI_USER
```

#### Problem 2: "SQL Agent jobs ไม่ทำงานหลัง restore"
```
Symptoms: Jobs restored แต่ไม่ execute

Solution:
  1. Restart SQL Server Agent
  2. ตรวจสอบ job owners ว่ายังมีอยู่
  3. ตรวจสอบ schedules ว่า enabled
  4. ดู job history สำหรับ errors
```

## 📚 แนวทางปฏิบัติขั้นสูง

### 1. Export Logins (สำรอง master metadata)

```sql
-- Script ออก logins สำหรับสำรองนอกจาก backup
-- ใช้ sp_help_revlogin (download from Microsoft)

-- หรือ manual script:
SELECT 
    'CREATE LOGIN [' + name + '] ' +
    CASE 
        WHEN type = 'S' THEN 'WITH PASSWORD = 0x' + 
            CONVERT(VARCHAR(MAX), LOGINPROPERTY(name, 'PasswordHash'), 2) +
            ' HASHED'
        WHEN type = 'U' THEN 'FROM WINDOWS'
    END + ';' AS LoginScript
FROM sys.server_principals
WHERE type IN ('S', 'U')
    AND name NOT IN ('sa', 'guest')
    AND name NOT LIKE '##%';
```

### 2. Backup to Multiple Locations

```sql
-- Backup master ไปหลายที่พร้อมกัน
BACKUP DATABASE [master]
TO DISK = 'D:\SystemDB_Backups\master_backup.bak',
   DISK = '\\BackupServer\SystemDB\master_backup.bak'
WITH 
    FORMAT, 
    COMPRESSION,
    CHECKSUM;
```

### 3. Automated Verification

```powershell
# PowerShell script สำหรับ verify backups ทุกวัน
$databases = @('master', 'msdb', 'model')

foreach ($db in $databases) {
    $result = sqlcmd -S "localhost" -E -Q "RESTORE VERIFYONLY FROM DISK = 'D:\SystemDB_Backups\$db_backup.bak'" -h -1
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ $db backup is valid" -ForegroundColor Green
    } else {
        Write-Host "❌ $db backup is INVALID!" -ForegroundColor Red
        # Send alert
    }
}
```

### 4. Disaster Recovery Documentation

```markdown
# System Database Recovery Procedure

## Emergency Contacts
- DBA Team:  +66-xxx-xxxx
- IT Support: +66-xxx-xxxx

## Backup Locations
- Primary:   D:\SystemDB_Backups\
- Secondary: \\BackupServer\SystemDB\
- Offsite:   Azure Blob Container XYZ

## Recovery Steps
1. [ ] Stop SQL Server
2. [ ] Start in single-user mode
3. [ ] Restore master
4. [ ] Wait for restart
5. [ ] Restore msdb
6. [ ] Restore model
7. [ ] Verify all systems

## Estimated RTO: 15-30 minutes
```

## ⚙️ ข้อกำหนดเบื้องต้น

### Software
- SQL Server 2014+
- sqlcmd command-line tool
- PowerShell 5.0+ (สำหรับ automation)
- Administrator privileges

### Permissions
- Windows Administrator (สำหรับ start/stop services)
- sysadmin role ใน SQL Server

### Disk Space
- Backup files: ~50-500 MB (ขึ้นกับขนาด databases)
- Temp space: อย่างน้อย 1 GB

## 📖 แหล่งข้อมูลเพิ่มเติม

### Microsoft Documentation
- [Back Up and Restore System Databases](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/back-up-and-restore-of-system-databases-sql-server)
- [Restore the master Database](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/restore-the-master-database-transact-sql)
- [Rebuild System Databases](https://docs.microsoft.com/en-us/sql/database-engine/install-windows/rebuild-system-databases)

### Related Labs
- **generic_backup/** - เรียนรู้พื้นฐาน backup/restore ก่อน
- **backup_restore_with_encryption/** - Encrypt system database backups

## 🎓 Key Takeaways

1. **master = CRITICAL** - ต้อง backup บ่อยและเก็บหลายที่
2. **master restore ซับซ้อน** - ต้องใช้ single-user mode + sqlcmd
3. **msdb + model restore ง่ายกว่า** - แต่ต้อง stop Agent
4. **Test regularly** - ทดสอบ restore เป็นประจำ
5. **Document procedures** - มีเอกสารไว้สำหรับกรณีฉุกเฉิน

## ⚠️ คำเตือนสำคัญ

```
🔴 CRITICAL:
   • master backup เป็นสิ่งสำคัญที่สุด
   • ไม่มี master backup = ไม่สามารถกู้คืนได้
   • เก็บ master backup ไว้หลายที่เสมอ

🟠 IMPORTANT:
   • Test restore procedures ใน non-production
   • อย่า restore master ใน production โดยไม่มีแผนสำรอง
   • มี documented recovery procedures

🟡 RECOMMENDED:
   • Export logins เป็น scripts นอกจาก backup
   • Export SQL Agent jobs เป็น scripts
   • ทำ full server documentation
```

---

**Author:** SQL Server Backup/Restore Lab  
**Level:** Intermediate to Advanced  
**Estimated Time:** 30-45 นาที  
**License:** MIT

