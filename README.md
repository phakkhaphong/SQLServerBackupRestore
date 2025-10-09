# SQLServerBackupRestore

[![SQL Server](https://img.shields.io/badge/SQL%20Server-2014%2B-red)](https://www.microsoft.com/sql-server/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Language: Thai](https://img.shields.io/badge/Language-ภาษาไทย-blue)](README.md)

รีโพสิทอรี่รวบรวมสคริปต์และเอกสารสำหรับเรียนรู้ SQL Server Backup & Restore

**หัวข้อ:** Backup Types, Disaster Recovery, Tail-Log Backup, Encrypted Backup, Point-in-Time Recovery

## 📚 โครงสร้างโปรเจค

### 📁 [generic_backup/](generic_backup/) — Backup & Restore พื้นฐาน
**แนะนำเริ่มที่นี่สำหรับผู้เริ่มต้น**

เรียนรู้:
- Full, Differential และ Transaction Log Backups
- Disaster Recovery Scenarios (3 แบบ)
- Tail-Log Backup สำหรับกรณีฉุกเฉิน
- Restore Strategies: Without Tail-Log / With Tail-Log / Flexible Recovery

**ไฟล์:**
- 📄 [README.md](generic_backup/README.md) — คู่มือฉบับสมบูรณ์ (~600 บรรทัด)
- `Step_01_Prepare_Database.sql` — เตรียม database และ backup device
- `Step_02_Simulate_Backup_Schedule.sql` — จำลอง backup schedule และ crash
- `Step_03_Backup_TailLog_After_Crash.sql` — Emergency tail-log backup
- `Step_04_Restore_Without_TailLog.sql` — Restore (มีข้อมูลสูญหาย)
- `Step_05_Restore_With_TailLog.sql` — Restore (zero data loss) ⭐ แนะนำ
- `Step_06_Restore_With_TailLog_And_Undo.sql` — Restore (flexible mode)

---

### 🔐 [backup_restore_with_encryption/](backup_restore_with_encryption/) — Encrypted Backup
**สำหรับ Production Environments ที่ต้องการความปลอดภัยสูง**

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

### สำหรับผู้เริ่มต้น → เริ่มที่ Generic Backup

```powershell
cd generic_backup
# อ่าน README.md ก่อน แล้วรัน Step_01, Step_02, ...
```

### สำหรับ Encrypted Backup → ใช้ Notebook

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

แต่ละ folder มี README.md ฉบับสมบูรณ์ที่อธิบาย:
- ✅ ขั้นตอนการใช้งานละเอียด
- ✅ ตัวอย่างโค้ดและคำสั่ง
- ✅ Best Practices
- ✅ Troubleshooting
- ✅ ตารางเปรียบเทียบ Options

**สคริปต์ทั้งหมดมี comments ภาษาไทยละเอียด**

---

## 💡 Learning Path แนะนำ

```
1. generic_backup (พื้นฐาน) → 2. backup_restore_with_encryption (Security)
```

---

**Author:** phakkhaphong  
**License:** MIT
