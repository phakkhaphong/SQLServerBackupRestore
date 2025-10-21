# SQLServerBackupRestore

[![SQL Server](https://img.shields.io/badge/SQL%20Server-2014%2B-red)](https://www.microsoft.com/sql-server/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Language: Thai](https://img.shields.io/badge/Language-ภาษาไทย-blue)](README.md)

This repository provides scripts and documentation for learning SQL Server Backup & Restore, from fundamental concepts to advanced strategies. It covers various backup types, disaster recovery scenarios, and security best practices.

รีโพสิทอรี่รวบรวมสคริปต์และเอกสารสำหรับเรียนรู้ SQL Server Backup & Restore ตั้งแต่ระดับพื้นฐานจนถึงขั้นสูง

**หัวข้อ:** Backup Types, Disaster Recovery, Tail-Log Backup, System Databases, FileGroup Strategy, Piecemeal Restore, Encrypted Backup, Point-in-Time Recovery

**4 Labs:** Generic Backup (Beginner) | System Databases (Critical) | FileGroup Strategy (Advanced) | Encrypted Backup (Security)

## 📚 โครงสร้างโปรเจค

### 📁 [generic_backup/](generic_backup/) — Backup & Restore พื้นฐาน
**🎯 แนะนำเริ่มที่นี่สำหรับผู้เริ่มต้น | Level: Beginner**

เรียนรู้:
- Full, Differential และ Transaction Log Backups
- Disaster Recovery Scenarios (3 แบบ)
- Tail-Log Backup สำหรับกรณีฉุกเฉิน
- Restore Strategies: Without Tail-Log / With Tail-Log / Flexible Recovery

**ไฟล์:**
- 📄 [README.md](generic_backup/README.md) — คู่มือฉบับสมบูรณ์ (~620 บรรทัด)
- `Step_01_Prepare_Database.sql` — เตรียม database และ backup device
- `Step_02_Simulate_Backup_Schedule.sql` — จำลอง backup schedule และ crash
- `Step_03_Backup_TailLog_After_Crash.sql` — Emergency tail-log backup
- `Step_04_Restore_Without_TailLog.sql` — Restore (มีข้อมูลสูญหาย)
- `Step_05_Restore_With_TailLog.sql` — Restore (zero data loss) ⭐ แนะนำ
- `Step_06_Restore_With_TailLog_And_Undo.sql` — Restore (flexible mode)

---

### 📁 [filegroup_backup/](filegroup_backup/) — FileGroup Backup Strategy
**🚀 สำหรับ Large Databases (TB ขึ้นไป) | Level: Advanced**

เรียนรู้:
- FileGroup Backup (backup แต่ละ filegroup แยกกัน)
- Partial Backup (PRIMARY + READ-WRITE filegroups only)
- Individual Filegroup Restore (restore เฉพาะที่เสียหาย)
- Piecemeal Restore (restore ทีละ filegroup - ลด RTO 80%)

**ไฟล์:**
- 📄 [README.md](filegroup_backup/README.md) — คู่มือฉบับสมบูรณ์ (~550 บรรทัด)
- `Step_01_Create_Database_With_Filegroups.sql` — Setup (ใช้ร่วมกัน)
- **Scenario A:** Partial Failure (2 scripts)
  - `Scenario_A_Step_02_Filegroup_Backup_Strategy.sql`
  - `Scenario_A_Step_03_Restore_Individual_Filegroup.sql`
- **Scenario B:** Complete Disaster (2 scripts)
  - `Scenario_B_Step_04_Partial_Backup.sql`
  - `Scenario_B_Step_05_Piecemeal_Restore.sql`

**2 Scenarios:**
- 🔥 Scenario A: บาง filegroup เสียหาย → Restore เฉพาะที่เสียหาย (RTO: 3-5 นาที)
- 💥 Scenario B: Database ทั้งหมดสูญหาย → Piecemeal restore (RTO: 3 นาที!)

---

### 📁 [system_databases_backup/](system_databases_backup/) — System Databases (master, msdb, model)
**🔴 CRITICAL - ฐานข้อมูลระบบที่สำคัญที่สุด | Level: Intermediate**

เรียนรู้:
- Backup master, msdb, model databases
- Restore master ใน Single-User Mode (-m)
- Restore model ด้วย Trace Flags (-T3608 -T3609) ⭐ Production method
- Restore msdb (Stop SQL Agent ก่อน)
- Disaster Recovery Scenarios (4 scenarios ครบถ้วน)

**ไฟล์:**
- 📄 [README.md](system_databases_backup/README.md) — คู่มือฉบับสมบูรณ์
- `Step_01_Backup_System_Databases.sql` — Backup master, msdb, model
- `Step_02_Restore_master_Database.sql` — Restore master (single-user -m) ⚠️
- `Step_03_Restore_msdb_Database.sql` — Restore msdb (Stop Agent ก่อน)
- `Step_04_Restore_model_Database_With_TraceFlags.sql` — Restore model (-T3608 -T3609) ⭐
- `Restore-Model-TraceFlags.ps1.txt` — PowerShell automation (Optional) 🤖

**Use Cases:**
- SQL Server ไม่ start ได้ (master เสียหาย) 🔴
- SQL Agent jobs หาย (msdb เสียหาย) 🟠
- Server migration / Hardware upgrade

---

### 🔐 [backup_restore_with_encryption/](backup_restore_with_encryption/) — Encrypted Backup
**🛡️ สำหรับ Production Security | Level: Intermediate**

เรียนรู้:
- Database Master Key (DMK) และ Certificate Management
- Encrypted Backup ด้วย AES-256
- Certificate Transfer ระหว่าง SQL Server Instances
- Best Practices สำหรับ Security

**ไฟล์:**
- 📓 [SQL_Backup_Restore_with_Encryption.ipynb](backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb) — **Interactive Notebook** (แนะนำ)
- 📄 [README.md](backup_restore_with_encryption/README.md) — คู่มือฉบับสมบูรณ์ (~330 บรรทัด)
- `CreateDMK_and_CertificateForEncryptBackup.sql` — สร้าง DMK และ Certificate
- `EncryptBackup.sql` — Encrypted backup example
- `RESTORECertificateOtherInstance.sql` — Restore certificate บน instance อื่น

---

## 🚀 Quick Start

### 1️⃣ สำหรับผู้เริ่มต้น → Generic Backup

```powershell
cd generic_backup
# อ่าน README.md ก่อน แล้วรัน Step_01, Step_02, ...
sqlcmd -S "localhost" -E -i "Step_01_Prepare_Database.sql"
```

### 2️⃣ สำหรับ Large Databases → FileGroup Strategy

```powershell
cd filegroup_backup
# อ่าน README.md ก่อน
sqlcmd -S "localhost" -E -i "Step_01_Create_Database_With_Filegroups.sql"

# เลือก Scenario:
# 🔥 Scenario A: Partial Failure → รัน Scenario_A_Step_02, _03
# 💥 Scenario B: Complete Disaster → รัน Scenario_B_Step_04, _05
```

### 3️⃣ สำหรับ System Databases → master, msdb, model

```powershell
cd system_databases_backup
# อ่าน README.md ก่อน - master restore ซับซ้อน!
sqlcmd -S "localhost" -E -i "Step_01_Backup_System_Databases.sql"
```

### 4️⃣ สำหรับ Security → Encrypted Backup

```powershell
# เปิด Azure Data Studio
# File > Open: backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb
```

---

## ⚙️ ข้อกำหนด

- SQL Server 2014+ 
- SSMS หรือ Azure Data Studio
- สิทธิ์ `sysadmin` หรือ `db_owner`
- Disk space ~500 MB

---

## 📖 เอกสารเพิ่มเติม

### README ในแต่ละ Folder

| Folder | README | บรรทัด | เนื้อหา | Scripts |
|--------|--------|--------|---------|---------|
| **generic_backup/** | [📄 README.md](generic_backup/README.md) | ~620 | Backup พื้นฐาน, Disaster Recovery, Tail-Log | 6 |
| **filegroup_backup/** | [📄 README.md](filegroup_backup/README.md) | ~550 | FileGroup Strategy (2 Scenarios) | 5 |
| **system_databases_backup/** | [📄 README.md](system_databases_backup/README.md) | ~600 | System DB: master, msdb, model | 4+1 🤖 |
| **backup_restore_with_encryption/** | [📄 README.md](backup_restore_with_encryption/README.md) | ~330 | Encrypted Backup, Certificate | 4 |

*หมายเหตุ: 🤖 = PowerShell automation script (.ps1.txt)*

**แต่ละ README มี:**
- ✅ ขั้นตอนการใช้งานละเอียด
- ✅ ตัวอย่างโค้ดและคำสั่ง
- ✅ Best Practices
- ✅ Troubleshooting
- ✅ ตารางเปรียบเทียบ Options
- ✅ Use Cases และ Scenarios

**สคริปต์ทั้งหมด (20 ไฟล์) มี comments ภาษาไทยละเอียด**

---

## 💡 Learning Path แนะนำ

```
Level 1: generic_backup/                    (พื้นฐาน - เริ่มที่นี่)
           ↓
Level 2: system_databases_backup/           (System DB - CRITICAL!)
           ↓
Level 3: filegroup_backup/                  (ขั้นสูง - Large Databases)
           ↓
Level 4: backup_restore_with_encryption/    (Security)
```

**สำหรับผู้เริ่มต้น:** เริ่มที่ `generic_backup/`  
**สำหรับ DBA ทุกคน:** ต้องเรียนรู้ `system_databases_backup/` (CRITICAL!)  
**สำหรับ DBA ที่ดูแล Large DB:** ดู `filegroup_backup/`  
**สำหรับ Production Environments:** ดู `backup_restore_with_encryption/`

---

**Author:** phakkhaphong  
**License:** MIT
