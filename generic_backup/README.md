# SQL Server Backup และ Restore - Generic Scenarios

คู่มือและตัวอย่างสคริปต์สำหรับการทำ Backup และ Restore ฐานข้อมูล SQL Server ในสถานการณ์ทั่วไป พร้อมการจำลอง disaster recovery และการกู้คืนข้อมูลแบบต่างๆ

## 📑 สารบัญ

- [ภาพรวมของ Lab](#-ภาพรวมของ-lab)
- [ไฟล์และลำดับการใช้งาน](#-ไฟล์และลำดับการใช้งาน)
- [Backup Schedule ที่จำลอง](#-backup-schedule-ที่จำลอง)
- [Disaster Recovery Scenarios](#-disaster-recovery-scenarios)
- [ข้อกำหนดเบื้องต้น](#-ข้อกำหนดเบื้องต้น)
- [วิธีการใช้งาน](#-วิธีการใช้งาน)
- [ตารางเปรียบเทียบ Restore Options](#-ตารางเปรียบเทียบ-restore-options)
- [แนวทางปฏิบัติที่ดี](#-แนวทางปฏิบัติที่ดี-best-practices)
- [Troubleshooting](#-troubleshooting)

## 🎯 ภาพรวมของ Lab

Lab นี้จำลองสถานการณ์จริงของการทำ backup ตามตารางเวลา (schedule) และการเกิด disaster แล้วทำการกู้คืนด้วยวิธีต่างๆ

### สิ่งที่จะได้เรียนรู้:

ใน Lab นี้ คุณจะได้เรียนรู้และฝึกปฏิบัติเกี่ยวกับ:

1.  **ประเภทของการสำรองข้อมูล (Backup Types)**: ทำความเข้าใจและใช้งาน Full Backup, Differential Backup, Transaction Log Backup และ Tail-Log Backup (การสำรองข้อมูลฉุกเฉินเพื่อป้องกันข้อมูลสูญหาย)
2.  **กลยุทธ์การกู้คืน (Restore Strategies)**: ศึกษาความแตกต่างของการกู้คืนแบบมีข้อมูลสูญหาย (Without Tail-Log), การกู้คืนแบบไม่สูญหาย (Zero Data Loss with Tail-Log), และการกู้คืนแบบยืดหยุ่นด้วย NORECOVERY/STANDBY เพื่อการตรวจสอบหรือกู้คืนเพิ่มเติม
3.  **การกู้คืนจากภัยพิบัติ (Disaster Recovery)**: จัดการสถานการณ์ Database Crash, กู้คืน Transaction ที่ยังไม่ได้สำรอง และดำเนินการ Point-in-Time Recovery เพื่อนำฐานข้อมูลกลับสู่สถานะที่ต้องการก่อนเกิดปัญหา

## 📂 ไฟล์และลำดับการใช้งาน

### ขั้นตอนการเตรียมความพร้อม

| ลำดับ | ไฟล์ | วัตถุประสงค์ | รายละเอียด | ระยะเวลา |
|-------|------|-------------|-------------|---------|
| 1️⃣ | `Step_01_Prepare_Database.sql` | เตรียมฐานข้อมูล | สคริปต์สำหรับเตรียมฐานข้อมูล `AdventureWorks` และ Backup Device ที่จำเป็นสำหรับการทดลอง | ~2 นาที |
| 2️⃣ | `Step_02_Simulate_Backup_Schedule.sql` | จำลองสถานการณ์ | สคริปต์จำลองการทำ Backup ตามตารางเวลาและสถานการณ์ Database Crash | ~5 นาที |

### ขั้นตอนการกู้คืน (เลือก 1 จาก 4 ตัวเลือก)

| ลำดับ | ไฟล์ | วิธีการกู้คืน | รายละเอียด | ผลลัพธ์ |
|-------|------|--------------|-------------|---------|
| 3️⃣ | `Step_03_Backup_TailLog_After_Crash.sql` | Backup tail-log ฉุกเฉิน | สคริปต์สำหรับทำ Tail-Log Backup ในกรณีฉุกเฉิน เพื่อกู้คืนข้อมูลล่าสุดที่ยังไม่ได้สำรอง | ไฟล์ tail-log backup |
| 4️⃣A | `Step_04_Restore_Without_TailLog.sql` | Restore แบบข้อมูลสูญหาย | สคริปต์แสดงการกู้คืนฐานข้อมูลโดยไม่มี Tail-Log Backup ซึ่งจะทำให้ข้อมูลบางส่วนสูญหาย | ❌ มีข้อมูลสูญหาย |
| 4️⃣B | `Step_05_Restore_With_TailLog.sql` | Restore แบบไม่สูญเสียข้อมูล | สคริปต์แสดงการกู้คืนฐานข้อมูลด้วย Tail-Log Backup เพื่อให้ได้ Zero Data Loss (แนะนำ) | ✓ Zero data loss |
| 4️⃣C | `Step_06_Restore_With_TailLog_And_Undo.sql` | Restore แบบยืดหยุ่น | สคริปต์แสดงการกู้คืนฐานข้อมูลในโหมดที่ยืดหยุ่น (Flexible Recovery) เพื่อการตรวจสอบหรือกู้คืนเพิ่มเติม | ✓ Zero data loss + Flexible |

## 📅 Backup Schedule ที่จำลอง

Lab นี้จำลองตาราง backup schedule ที่ใช้จริงใน production environment:

```
📅 TIMELINE:

Saturday 22:00    ┌─────────────────────────────────────┐
                  │  Full Backup (File #1)              │
                  │  Baseline สำหรับทุก backup          │
                  └─────────────────────────────────────┘

Monday 09:00      📝 Transaction Log Backup (File #2)
Monday 10:00      📝 Transaction Log Backup (File #3)
Monday 11:00      📝 Transaction Log Backup (File #4)

Monday 22:00      ┌─────────────────────────────────────┐
                  │  Differential Backup (File #5)      │
                  └─────────────────────────────────────┘

Tuesday 09:00     📝 Transaction Log Backup (File #6)
Tuesday 10:00     📝 Transaction Log Backup (File #7)
Tuesday 11:00     📝 Transaction Log Backup (File #8)

Tuesday 22:00     ┌─────────────────────────────────────┐
                  │  Differential Backup (File #9)      │
                  │  + INSERT 'IT Auditor' record       │
                  └─────────────────────────────────────┘

Wednesday 09:00   📝 Transaction Log Backup (File #10)
Wednesday 10:00   📝 Transaction Log Backup (File #11) ⭐ Last scheduled backup

Wednesday 12:14   🔥 Critical UPDATE on Person.Person (NOT backed up yet!)

Wednesday 12:30   💥 DATABASE CRASH! (.mdf file lost)

Wednesday 12:35   🚨 Emergency: Tail-Log Backup (captures UPDATE at 12:14)
```

## 💥 Disaster Recovery Scenarios

### Scenario 1: Restore โดยไม่ใช้ Tail-Log (Step_04)

**สถานการณ์:** Transaction log file เสียหาย ไม่สามารถทำ tail-log backup ได้

**Restore Chain:**
```
Full (File #1) → Diff (File #9) → Log (File #10) → Log (File #11) ✓
```

**ผลลัพธ์:**
- ✓ Database กลับมาใช้งานได้
- ✓ มีข้อมูลถึง Wednesday 10:00
- ❌ สูญเสีย UPDATE ที่ทำเวลา 12:14
- ❌ สูญเสีย transactions ระหว่าง 10:00 - 12:30

**เหมาะสำหรับ:**
- Log file เสียหายหรือสูญหาย
- ยอมรับการสูญเสียข้อมูลบางส่วน
- ต้องการกู้คืนเร็วที่สุด

---

### Scenario 2: Restore พร้อม Tail-Log (Step_05)

**สถานการณ์:** Transaction log file ยังอยู่ สามารถ backup tail-log ได้

**Restore Chain:**
```
Full (File #1) → Diff (File #9) → Log (File #10) → Log (File #11) → Tail-Log ✓
```

**ผลลัพธ์:**
- ✓ Database กลับมาใช้งานได้
- ✓ มีข้อมูลถึง Wednesday 12:30 (ก่อน crash)
- ✓ กู้คืน UPDATE ที่ทำเวลา 12:14 ได้
- ✓ Zero data loss!

**เหมาะสำหรับ:**
- Production environment ที่ต้องการ zero data loss
- Log file ยังไม่เสียหาย
- Critical transactions ที่ต้องกู้คืนทุก transaction

---

### Scenario 3: Restore แบบยืดหยุ่น (Step_06)

**สถานการณ์:** ต้องการความยืดหยุ่นสูงสุด อาจต้อง restore เพิ่มเติมหรือตรวจสอบข้อมูล

**Restore Chain:**
```
Full (File #1) → Diff (File #9) → Log (File #10) → Log (File #11) → 
Tail-Log (NORECOVERY) → Final RECOVERY ✓
```

**ผลลัพธ์:**
- ✓ Zero data loss เหมือน Scenario 2
- ✓ สามารถ restore log เพิ่มได้ (ถ้าใช้ STANDBY)
- ✓ สามารถตรวจสอบข้อมูลก่อน final recovery
- ✓ ยืดหยุ่นสูงสุดสำหรับ point-in-time recovery

**เหมาะสำหรับ:**
- Complex disaster recovery scenarios
- ต้องการทดสอบหลาย recovery points
- การทำ forensic analysis
- Compliance และ audit requirements

## 📋 ข้อกำหนดเบื้องต้น

### Software Requirements
- SQL Server 2014 หรือใหม่กว่า
- SQL Server Management Studio (SSMS) หรือ Azure Data Studio
- Windows PowerShell (สำหรับสร้าง folders)

### Database Requirements
- AdventureWorks sample database backup file
- ที่เก็บไฟล์: `D:\Setupfiles\AdventureWorks.bak`
- หรือปรับ path ในสคริปต์ให้เหมาะสม

### Disk Space Requirements
- Database files: ~200 MB
- Backup files: ~100 MB
- Tail-log backup: ~10 MB
- ⚠️ แนะนำ: อย่างน้อย 1 GB disk space ว่าง

### Permissions Required
- `sysadmin` server role หรือ
- `db_owner` database role +
- `BACKUP DATABASE` และ `RESTORE DATABASE` permissions

## 🚀 วิธีการใช้งาน

### Quick Start (สำหรับผู้เริ่มต้น)

```powershell
# 1. เตรียม folders
New-Item -Path "D:\Adv" -ItemType Directory -Force
New-Item -Path "D:\Backups" -ItemType Directory -Force
New-Item -Path "D:\Setupfiles" -ItemType Directory -Force

# 2. Copy AdventureWorks backup file ไปที่ D:\Setupfiles\

# 3. รันสคริปต์ตามลำดับ
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_01_Prepare_Database.sql"
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_02_Simulate_Backup_Schedule.sql"

# 4. จำลอง crash (ทำ manual)
#    - Stop SQL Server Service
#    - Delete D:\Adv\AdventureWorks.mdf
#    - Start SQL Server Service

# 5. Backup tail-log
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_03_Backup_TailLog_After_Crash.sql"

# 6. Restore (เลือก 1 ใน 3)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_05_Restore_With_TailLog.sql"
```

### การใช้งานแบบละเอียด

#### STEP 1: เตรียม Database และ Backup Device

```sql
-- เปิดไฟล์ Step_01_Prepare_Database.sql ใน SSMS
-- กด F5 เพื่อ execute
```

**สิ่งที่เกิดขึ้น:**
1. ลบ AdventureWorks database เก่า (ถ้ามี)
2. Restore AdventureWorks จากไฟล์ backup
3. เปลี่ยน recovery model เป็น FULL
4. สร้าง backup device ชื่อ `myDevice`

**ตรวจสอบผลลัพธ์:**
```sql
SELECT name, recovery_model_desc 
FROM sys.databases 
WHERE name = 'AdventureWorks';
```

---

#### STEP 2: จำลอง Backup Schedule

```sql
-- เปิดไฟล์ Step_02_Simulate_Backup_Schedule.sql
-- กด F5 เพื่อ execute
-- ⏱️ ใช้เวลาประมาณ 1-2 นาที
```

**สิ่งที่เกิดขึ้น:**
1. ทำ Full Backup (Saturday 22:00)
2. ทำ Log Backups หลายครั้ง
3. ทำ Differential Backups
4. INSERT ข้อมูล 'IT Auditor'
5. UPDATE Person.Person table
6. แสดงคำแนะนำในการจำลอง crash

**Backup Files ที่ได้:**
- `D:\Backups\myDevice.bak` - มี 11 backup sets

---

#### STEP 3: จำลอง Database Crash

**⚠️ Manual Steps:**

```powershell
# 1. หยุด SQL Server Service
Stop-Service -Name "MSSQL$SQLEXPRESS"  # แก้ instance name ให้ถูกต้อง

# 2. ลบไฟล์ .mdf (จำลองการเสียหาย)
Remove-Item "D:\Adv\AdventureWorks.mdf" -Force

# 3. เริ่ม SQL Server Service
Start-Service -Name "MSSQL$SQLEXPRESS"
```

**ตรวจสอบสถานะ:**
```sql
SELECT name, state_desc 
FROM sys.databases 
WHERE name = 'AdventureWorks';
-- ควรแสดง: RECOVERY_PENDING
```

---

#### STEP 4: Backup Tail-Log (Emergency)

```sql
-- เปิดไฟล์ Step_03_Backup_TailLog_After_Crash.sql
-- กด F5 เพื่อ execute
```

**สิ่งที่เกิดขึ้น:**
1. ใช้ `WITH CONTINUE_AFTER_ERROR` เพื่อ backup แม้ database จะ crash
2. สร้างไฟล์ `D:\Backups\AdventureWorks_TailLog.bak`
3. Tail-log มี UPDATE ที่ทำเวลา 12:14

**ไฟล์ที่ได้:**
- `D:\Backups\AdventureWorks_TailLog.bak`

---

#### STEP 5: เลือกวิธี Restore

**ตัวเลือกที่ 1: Restore โดยไม่ใช้ Tail-Log** ❌
```sql
-- รัน: Step_04_Restore_Without_TailLog.sql
-- ผลลัพธ์: มีข้อมูลสูญหาย (UPDATE at 12:14)
-- ใช้เวลา: ~1-2 นาที
```

**ตัวเลือกที่ 2: Restore พร้อม Tail-Log** ✓ (แนะนำ)
```sql
-- รัน: Step_05_Restore_With_TailLog.sql
-- ผลลัพธ์: Zero data loss
-- ใช้เวลา: ~1-2 นาที
```

**ตัวเลือกที่ 3: Restore แบบยืดหยุ่น** ✓✓ (Advanced)
```sql
-- รัน: Step_06_Restore_With_TailLog_And_Undo.sql
-- ผลลัพธ์: Zero data loss + Maximum flexibility
-- ใช้เวลา: ~1-2 นาที
```

---

#### STEP 6: ตรวจสอบผลลัพธ์

```sql
-- ตรวจสอบสถานะ database
SELECT name, state_desc, recovery_model_desc
FROM sys.databases 
WHERE name = 'AdventureWorks';

-- ตรวจสอบว่ามี 'IT Auditor' record
USE AdventureWorks;
SELECT * FROM Person.ContactType 
WHERE Name = 'IT Auditor';

-- ตรวจสอบ ModifiedDate (ควรเป็นวันนี้ถ้าใช้ tail-log)
SELECT TOP 5 BusinessEntityID, FirstName, LastName, ModifiedDate
FROM Person.Person
ORDER BY BusinessEntityID;
```

## 📊 ตารางเปรียบเทียบ Restore Options

| Criteria | Step_04<br/>Without Tail-Log | Step_05<br/>With Tail-Log | Step_06<br/>With Undo |
|----------|------------------------------|---------------------------|----------------------|
| **Data Loss** | ❌ มี | ✓ ไม่มี | ✓ ไม่มี |
| **Speed** | ⭐⭐⭐ เร็วสุด | ⭐⭐ เร็ว | ⭐⭐ เร็ว |
| **Complexity** | ⭐ ง่าย | ⭐⭐ ปานกลาง | ⭐⭐⭐ ซับซ้อน |
| **Flexibility** | ⭐ จำกัด | ⭐⭐ ปานกลาง | ⭐⭐⭐ สูงสุด |
| **Requirements** | Backup files | Backup + Tail-log | Backup + Tail-log |
| **Use When** | Log file เสียหาย | Standard recovery | Complex scenarios |
| **Recovery Point** | Wed 10:00 | Wed 12:30 | Wed 12:30 |
| **Production Ready** | ⚠️ ระวัง | ✓ แนะนำ | ✓ Advanced users |

### Recovery Time Objective (RTO)
- **Step_04:** ~1-2 นาที
- **Step_05:** ~1-2 นาที (+ เวลาทำ tail-log backup)
- **Step_06:** ~1-2 นาที (+ เวลาทำ tail-log backup)

### Recovery Point Objective (RPO)
- **Step_04:** สูญเสียข้อมูล 2.5 ชั่วโมง (10:00 → 12:30)
- **Step_05:** Zero data loss (RPO = 0)
- **Step_06:** Zero data loss (RPO = 0)

## 🛡️ แนวทางปฏิบัติที่ดี (Best Practices)

### การวางแผน Backup

1. **Backup Strategy**
   - Full backup: สัปดาห์ละ 1 ครั้ง (วันเสาร์/อาทิตย์)
   - Differential backup: ทุกวันเวลา 22:00 น.
   - Transaction log backup: ทุก 15-60 นาที (ขึ้นกับความสำคัญ)

2. **Backup Retention**
   - Full backups: เก็บ 4 สัปดาห์
   - Differential backups: เก็บ 1 สัปดาห์
   - Transaction log backups: เก็บ 1 สัปดาห์

3. **Backup Location**
   - Primary: Local disk (เพื่อความเร็ว)
   - Secondary: Network share หรือ NAS
   - Offsite: Cloud storage (Azure Blob, AWS S3)

### การจัดเก็บไฟล์

```
Recommended Structure:
D:\Backups\
├── Full\
│   ├── AdventureWorks_Full_20241201_220000.bak
│   └── AdventureWorks_Full_20241208_220000.bak
├── Diff\
│   ├── AdventureWorks_Diff_20241209_220000.bak
│   └── AdventureWorks_Diff_20241210_220000.bak
├── Log\
│   ├── AdventureWorks_Log_20241210_090000.trn
│   ├── AdventureWorks_Log_20241210_100000.trn
│   └── AdventureWorks_Log_20241210_110000.trn
└── Emergency\
    └── AdventureWorks_TailLog_20241210_123500.bak
```

### Monitoring และ Alerts

```sql
-- ตรวจสอบ backup history
SELECT TOP 10
    database_name,
    type,
    backup_start_date,
    backup_finish_date,
    DATEDIFF(SECOND, backup_start_date, backup_finish_date) AS DurationSec,
    backup_size / 1024.0 / 1024.0 AS BackupSizeMB
FROM msdb.dbo.backupset
WHERE database_name = 'AdventureWorks'
ORDER BY backup_start_date DESC;

-- ตรวจสอบ transaction log ใช้ space เท่าไหร่
SELECT 
    name,
    log_reuse_wait_desc,
    (size * 8.0 / 1024) AS LogSizeMB,
    (FILEPROPERTY(name, 'SpaceUsed') * 8.0 / 1024) AS LogSpaceUsedMB
FROM sys.database_files
WHERE type_desc = 'LOG';
```

### Testing Restore

✓ **ทำอย่างสม่ำเสมอ:**
- ทดสอบ restore ทุกเดือน
- Verify backup integrity ด้วย `RESTORE VERIFYONLY`
- Document recovery procedures
- Train team members

✓ **Automated Testing:**
```sql
-- Verify backup file
RESTORE VERIFYONLY 
FROM DISK = 'D:\Backups\myDevice.bak';

-- Check backup set information
RESTORE HEADERONLY 
FROM DISK = 'D:\Backups\myDevice.bak';

-- List all backups in file
RESTORE FILELISTONLY 
FROM DISK = 'D:\Backups\myDevice.bak';
```

## 🔍 Troubleshooting

### ปัญหาที่พบบ่อยและวิธีแก้

#### Problem 1: "Cannot open backup device"

**Error:**
```
Msg 3201, Level 16, State 1
Cannot open backup device 'D:\Backups\myDevice.bak'. Operating system error 3.
```

**Solutions:**
1. ตรวจสอบว่า folder มีอยู่จริง
2. ตรวจสอบสิทธิ์ของ SQL Server service account
3. ตรวจสอบ path ให้ถูกต้อง

```powershell
# สร้าง folder และให้สิทธิ์
New-Item -Path "D:\Backups" -ItemType Directory -Force
icacls "D:\Backups" /grant "NT Service\MSSQLSERVER:(OI)(CI)F"
```

---

#### Problem 2: "The tail of the log has not been backed up"

**Error:**
```
Msg 4214, Level 16, State 1
BACKUP LOG cannot be performed because there is no current database backup.
```

**Solutions:**
1. ต้องทำ Full Backup ก่อน
2. ตรวจสอบ recovery model เป็น FULL
3. รัน Step_01 และ Step_02 ก่อน

```sql
-- ตรวจสอบ recovery model
SELECT name, recovery_model_desc 
FROM sys.databases 
WHERE name = 'AdventureWorks';

-- เปลี่ยนเป็น FULL
ALTER DATABASE AdventureWorks SET RECOVERY FULL;
```

---

#### Problem 3: "Database is in use"

**Error:**
```
Msg 3159, Level 16, State 1
The tail of the log was not backed up. Use BACKUP LOG WITH NORECOVERY.
```

**Solutions:**
1. Kill active connections
2. Set database to single user mode

```sql
-- Kill all connections
USE master;
ALTER DATABASE AdventureWorks SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

-- Restore ตามปกติ

-- คืน multi user mode
ALTER DATABASE AdventureWorks SET MULTI_USER;
```

---

#### Problem 4: "LSN chain is broken"

**Error:**
```
Msg 4305, Level 16, State 1
The log in this backup set begins at LSN xxx, which is too recent to apply.
```

**Solutions:**
1. ตรวจสอบว่า restore ตาม sequence ที่ถูกต้อง
2. ใช้ `RESTORE HEADERONLY` ดู LSN

```sql
-- ดู LSN ของทุก backup sets
RESTORE HEADERONLY 
FROM DISK = 'D:\Backups\myDevice.bak';

-- Restore ต้องตาม FirstLSN และ LastLSN sequence
```

---

#### Problem 5: "Incorrect sequence"

**Error:**
```
Msg 3136, Level 16, State 1
This differential backup cannot be restored because the database has not been restored to the correct point.
```

**Solutions:**
1. ต้อง restore full backup ก่อน differential
2. ตรวจสอบว่าใช้ differential ที่ตรงกับ full backup

```sql
-- Correct sequence:
-- 1. RESTORE DATABASE (Full) WITH NORECOVERY
-- 2. RESTORE DATABASE (Diff) WITH NORECOVERY
-- 3. RESTORE LOG ... WITH RECOVERY
```

## 📚 แหล่งข้อมูลเพิ่มเติม

### Microsoft Documentation
- [SQL Server Backup and Restore](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/back-up-and-restore-of-sql-server-databases)
- [Tail-Log Backups](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/tail-log-backups-sql-server)
- [Recovery Models](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/recovery-models-sql-server)
- [Restore and Recovery Overview](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/restore-and-recovery-overview-sql-server)

### Related Labs
- **backup_restore_with_encryption/** - การทำ encrypted backup สำหรับความปลอดภัยสูง

### Tools
- [SQL Server Management Studio (SSMS)](https://docs.microsoft.com/en-us/sql/ssms/download-sql-server-management-studio-ssms)
- [Azure Data Studio](https://docs.microsoft.com/en-us/sql/azure-data-studio/download-azure-data-studio)
- [dbatools PowerShell Module](https://dbatools.io/) - Backup/Restore automation

## 📝 Notes

- สคริปต์ทั้งหมดใช้ AdventureWorks sample database
- ปรับ paths ให้เหมาะสมกับระบบของคุณ
- ทดสอบใน test environment ก่อนใช้ใน production
- สคริปต์มี comments ภาษาไทยเพื่อความเข้าใจง่าย
- มี PRINT statements แสดงความคืบหน้าตลอดการทำงาน

## 🎓 Learning Path

### สำหรับผู้เริ่มต้น
1. อ่าน README นี้ทั้งหมด
2. รัน Step_01 และ Step_02 ตามลำดับ
3. ลองทำ Step_04 (ง่ายที่สุด) ก่อน
4. ทำซ้ำด้วย Step_05 (แนะนำสำหรับ production)

### สำหรับ Intermediate
1. ทดลองทั้ง 3 restore options
2. ศึกษาความแตกต่างของแต่ละวิธี
3. ลองทำ point-in-time recovery
4. ทดสอบ STANDBY mode ใน Step_06

### สำหรับ Advanced
1. สร้าง automation scripts ด้วย PowerShell
2. Integration กับ SQL Agent Jobs
3. ทดสอบ disaster recovery บน different servers
4. สร้าง monitoring และ alerting system

---

**สร้างโดย:** SQL Server Backup/Restore Lab
**License:** MIT
**Last Updated:** 2024

