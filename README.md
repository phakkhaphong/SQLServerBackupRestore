# SQLServerBackupRestore

[![SQL Server](https://img.shields.io/badge/SQL%20Server-2014%2B-red)](https://www.microsoft.com/sql-server/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Language: Thai](https://img.shields.io/badge/Language-ภาษาไทย-blue)](README.md)

## 📖 คำอธิบาย

รีโพสิทอรี่นี้รวบรวม **สคริปต์ตัวอย่าง**, **SQL Notebooks**, และ **เอกสารประกอบ** สำหรับการสำรองและกู้คืนฐานข้อมูลใน SQL Server พร้อมทั้งแนวทางปฏิบัติที่ดีที่สุด (Best Practices)

### สิ่งที่คุณจะได้เรียนรู้:
- 🔄 การทำ **Backup** และ **Restore** แบบต่าง ๆ
- 📝 การทำ **Tail-log Backup** สำหรับกรณี disaster recovery
- 🔐 การเข้ารหัส Backup ด้วย **Certificate** (Encrypted Backup)
- 💾 การกู้คืนในหลายสถานการณ์ (Point-in-time, Full Recovery)
- 🛡️ Best Practices สำหรับการจัดการ Certificate และ Security

## 📑 สารบัญ

- [คำอธิบาย](#-คำอธิบาย)
- [Quick Start](#-quick-start)
- [โครงสร้างโปรเจค](#โครงสร้างโปรเจค)
- [ข้อกำหนดเบื้องต้น](#ข้อกำหนดเบื้องต้น)
- [แนวทางการใช้งาน](#แนวทางการใช้งาน-เรียงลำดับตัวอย่าง)
- [ข้อควรระวังและคำแนะนำ](#ข้อควรระวังและคำแนะนำ)
- [แหล่งเรียนรู้เพิ่มเติม](#-แหล่งเรียนรู้เพิ่มเติม)
- [Features Highlights](#-features-highlights)

## 🚀 Quick Start

### สำหรับผู้เริ่มต้น - เรียนรู้ Backup & Restore พื้นฐาน

**แนะนำเริ่มที่นี่:** ทำความเข้าใจ backup types, disaster recovery และวิธีการ restore

```powershell
# เตรียม folders
New-Item -Path "D:\Adv" -ItemType Directory -Force
New-Item -Path "D:\Backups" -ItemType Directory -Force

# รันสคริปต์ตามลำดับ
cd "generic_backup"
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_01_Prepare_Database.sql"
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_02_Simulate_Backup_Schedule.sql"

# อ่านคู่มือเพิ่มเติม
# 📄 generic_backup/README.md - มีทุกอย่างที่ต้องรู้!
```

### สำหรับผู้ที่ต้องการเรียนรู้ Encrypted Backup

**ใช้ Notebook (แนะนำ):**
```powershell
# 1. ดาวน์โหลด Azure Data Studio จาก https://aka.ms/azuredatastudio
# 2. เปิดไฟล์ backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb
# 3. ทำตามขั้นตอนใน notebook
```

**ใช้ SQL Scripts:**
```powershell
cd "backup_restore_with_encryption"
sqlcmd -S "localhost" -E -i "CreateDMK_and_CertificateForEncryptBackup.sql"
sqlcmd -S "localhost" -E -i "EncryptBackup.sql"
```

**อ่านเอกสารเพิ่มเติม:**
- 📄 [Generic Backup README](generic_backup/README.md) - คู่มือ backup/restore พื้นฐานฉบับสมบูรณ์
- 📓 [Encrypted Backup Notebook](backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb) - แนะนำ encryption ทุกขั้นตอน
- 📄 [Encrypted Backup README](backup_restore_with_encryption/README.md) - คู่มือ encryption ฉบับสมบูรณ์

## โครงสร้างโปรเจค

### 📁 generic_backup/ — Backup & Restore พื้นฐานและ Disaster Recovery
**แนะนำสำหรับผู้เริ่มต้น** - เรียนรู้พื้นฐาน backup, restore และ disaster recovery

  - 📄 `README.md` — คู่มือฉบับสมบูรณ์พร้อม troubleshooting guide
  - `Step_01_Prepare_Database.sql` — เตรียม database, recovery model และ backup device
  - `Step_02_Simulate_Backup_Schedule.sql` — จำลอง full/differential/log backups และ crash scenario
  - `Step_03_Backup_TailLog_After_Crash.sql` — Backup tail-log หลัง disaster เกิดขึ้น
  - `Step_04_Restore_Without_TailLog.sql` — Restore แบบมีข้อมูลสูญหาย (เมื่อ log file เสียหาย)
  - `Step_05_Restore_With_TailLog.sql` — Restore แบบ zero data loss (แนะนำ)
  - `Step_06_Restore_With_TailLog_And_Undo.sql` — Restore แบบยืดหยุ่นสูงสุด (advanced)

### 📁 backup_restore_with_encryption/ — การเข้ารหัส Backup เพื่อความปลอดภัย
  - 📓 `SQL_Backup_Restore_with_Encryption.ipynb` — **Notebook พร้อมคำอธิบายรายละเอียดทุกขั้นตอน (แนะนำสำหรับผู้เริ่มต้น)**
  - 📄 `README.md` — คู่มือการใช้งานและ best practices สำหรับ encrypted backup
  - `CreateDMK_and_CertificateForEncryptBackup.sql` — สร้าง Database Master Key (DMK) และ Certificate ที่ใช้เข้ารหัสแบ็กอัพ
  - `EncryptBackup.sql` — ตัวอย่างการสำรองข้อมูลพร้อมตัวเลือกการเข้ารหัส
  - `RESTORECertificateOtherInstance.sql` — ตัวอย่างการส่ง Certificate ข้ามอินสแตนซ์และกู้คืน

## ข้อกำหนดเบื้องต้น

### สำหรับ SQL Scripts
- SQL Server เวอร์ชันที่รองรับการสำรอง/กู้คืนปกติ (ทดสอบบน SQL Server 2014/2016+ ขึ้นอยู่กับฟีเจอร์ที่ใช้)
- สิทธิ์ผู้ใช้: ต้องเป็นผู้ที่มีสิทธิ์เพียงพอสำหรับการสำรอง/กู้คืนและการจัดการคีย์/ใบรับรอง (เช่น sysadmin หรือ db_owner ขึ้นกับสคริปต์)
- SQL Server Management Studio (SSMS) หรือ sqlcmd
- สำรอง/ทดสอบเฉพาะบนสภาพแวดล้อมทดสอบก่อนนำไปใช้จริง — สคริปต์อาจเปลี่ยนแปลงข้อมูลหรือแทนที่ไฟล์แบ็กอัพ/ฐานข้อมูล

### สำหรับ Notebooks (Optional แต่แนะนำ)
- **Azure Data Studio** (แนะนำ) - รองรับ SQL Notebooks โดยตรง
- หรือ **Jupyter Notebook** with SQL kernel extension
- หรือ **Visual Studio Code** with Jupyter extension

## แนวทางการใช้งาน

หมายเหตุ: ก่อนรัน ให้สำรองข้อมูลที่สำคัญจริง ๆ และปรับพาธ/ชื่อตามสภาพแวดล้อมของคุณ

### 🎯 Learning Path แนะนำ

```
เริ่มต้นที่นี่ → Generic Backup Lab → Encrypted Backup Lab
     ↓                    ↓                      ↓
  พื้นฐาน            Disaster Recovery      Security + Encryption
```

### 📘 Lab 1: Generic Backup & Restore (แนะนำเริ่มที่นี่)

**เหมาะสำหรับ:** ผู้เริ่มต้น, ผู้ที่ต้องการทำความเข้าใจ backup/restore พื้นฐาน

**สิ่งที่จะได้เรียนรู้:**
- Full, Differential, Transaction Log Backups
- Tail-Log Backup (emergency backup)
- Disaster Recovery Scenarios
- Restore Strategies (3 วิธี)

**ขั้นตอนการใช้งาน:**

```powershell
# 1. เข้าไปใน folder
cd generic_backup

# 2. เตรียม database และ backup device
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_01_Prepare_Database.sql"

# 3. จำลอง backup schedule และ crash
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_02_Simulate_Backup_Schedule.sql"

# 4. จำลอง crash (manual) - ดู README.md ใน folder

# 5. Backup tail-log (หลัง crash)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_03_Backup_TailLog_After_Crash.sql"

# 6. Restore (เลือก 1 ใน 3)
# Option A: ไม่ใช้ tail-log (มีข้อมูลสูญหาย)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_04_Restore_Without_TailLog.sql"

# Option B: ใช้ tail-log (แนะนำ - zero data loss)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_05_Restore_With_TailLog.sql"

# Option C: แบบยืดหยุ่น (advanced)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "Step_06_Restore_With_TailLog_And_Undo.sql"
```

**อ่านเพิ่มเติม:** 📄 `generic_backup/README.md` - คู่มือฉบับสมบูรณ์ 50+ หน้า!

---

### 🔐 Lab 2: Encrypted Backup & Restore

**เหมาะสำหรับ:** ผู้ที่ต้องการความปลอดภัยสูง, Production environments

**สิ่งที่จะได้เรียนรู้:**
- การสร้าง Database Master Key (DMK)
- การสร้างและจัดการ Certificate
- การทำ Encrypted Backup
- การ Restore Certificate บน Instance อื่น

**แนวทางที่ 1: ใช้ Notebook (แนะนำสำหรับผู้เริ่มต้น)**

```powershell
# 1. เปิด Azure Data Studio
# 2. File > Open File
# 3. เลือก: backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb
# 4. ทำตามขั้นตอนใน notebook (มีคำอธิบายละเอียดทุกขั้นตอน)
```

**แนวทางที่ 2: ใช้ SQL Scripts โดยตรง**

```powershell
# 1. เข้าไปใน folder
cd backup_restore_with_encryption

# 2. สร้าง DMK และ Certificate
sqlcmd -S "localhost" -E -i "CreateDMK_and_CertificateForEncryptBackup.sql"

# 3. ทำ encrypted backup
sqlcmd -S "localhost" -E -i "EncryptBackup.sql"

# 4. (Optional) Restore certificate บน instance อื่น
sqlcmd -S "other_server" -E -i "RESTORECertificateOtherInstance.sql"
```

**อ่านเพิ่มเติม:** 
- 📓 `backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb` - Interactive learning
- 📄 `backup_restore_with_encryption/README.md` - คู่มือฉบับสมบูรณ์

## 💻 คำสั่งที่ใช้บ่อย

### การรันสคริปต์ด้วย sqlcmd

```powershell
# แบบ Integrated Authentication (Windows Authentication)
sqlcmd -S "localhost\SQLEXPRESS" -E -i "path\to\script.sql"

# แบบ SQL Authentication
sqlcmd -S "localhost\SQLEXPRESS" -U "sa" -P "YourPassword" -i "path\to\script.sql"

# Output ผลลัพธ์ไปยังไฟล์
sqlcmd -S "localhost\SQLEXPRESS" -E -i "script.sql" -o "output.txt"
```

### การตรวจสอบ Backup Files

```sql
-- ดูข้อมูลใน backup file
RESTORE HEADERONLY FROM DISK = 'D:\Backups\myDevice.bak';

-- ดูรายการไฟล์ใน backup
RESTORE FILELISTONLY FROM DISK = 'D:\Backups\myDevice.bak';

-- ตรวจสอบความถูกต้องของ backup
RESTORE VERIFYONLY FROM DISK = 'D:\Backups\myDevice.bak';
```

## ข้อควรระวังและคำแนะนำ

- รันสคริปต์เหล่านี้เฉพาะในสภาพแวดล้อมทดสอบ ก่อนนำไปใช้ใน production
- หากสคริปต์มีการอ้างอิงไฟล์แบ็กอัพหรือพาธ (เช่น C:\Backups\...), ปรับให้ตรงกับเครื่องของคุณ
- การจัดการคีย์และใบรับรองต้องระมัดระวัง — เก็บสำเนาใบรับรอง/คีย์ไว้ในที่ปลอดภัย หากหายจะไม่สามารถกู้คืนแบ็กอัพที่เข้ารหัสได้
- ตรวจสอบสิทธิ์ผู้ใช้ก่อนรัน (การสร้าง DMK/Certificate ต้องสิทธิ์ระดับฐานข้อมูลหรือเซิร์ฟเวอร์)

## 🎓 แหล่งเรียนรู้เพิ่มเติม

### Documentation ในโปรเจคนี้
- 📓 **[Encrypted Backup Notebook](backup_restore_with_encryption/SQL_Backup_Restore_with_Encryption.ipynb)** - คำแนะนำแบบ step-by-step พร้อมคำอธิบาย
- 📄 **[Encrypted Backup README](backup_restore_with_encryption/README.md)** - คู่มือครบถ้วนพร้อม best practices และ troubleshooting

### วิธีการเปิด Notebook
```powershell
# ติดตั้ง Azure Data Studio (แนะนำ)
# Download จาก: https://aka.ms/azuredatastudio

# หลังติดตั้งแล้ว
# File > Open File > เลือก SQL_Backup_Restore_with_Encryption.ipynb
```

## 💡 Features Highlights

### 📚 เนื้อหาที่ครอบคลุม
- ✅ **6 SQL Scripts** พร้อม comments ละเอียด (generic_backup)
- ✅ **3 SQL Scripts** สำหรับ encryption (backup_restore_with_encryption)
- ✅ **Interactive Notebook** พร้อมคำอธิบายทุกขั้นตอน
- ✅ **3 README files** รวม 100+ หน้า คำอธิบายละเอียด

### 🎓 การเรียนรู้
- ✅ เหมาะสำหรับผู้เริ่มต้นถึง advanced users
- ✅ มี learning path ที่ชัดเจน (Generic → Encrypted)
- ✅ Disaster recovery scenarios จริง 3 แบบ
- ✅ ตัวอย่าง production-ready backup strategies

### 🛠️ ความสมบูรณ์
- ✅ Best practices และ security recommendations
- ✅ Troubleshooting guide สำหรับปัญหาที่พบบ่อย
- ✅ Performance tips และ monitoring queries
- ✅ ตารางเปรียบเทียบ restore options

### 🌏 ภาษาไทย
- ✅ เอกสารครบถ้วนเป็นภาษาไทย
- ✅ Comments ในโค้ดเป็นภาษาไทย
- ✅ เข้าใจง่าย เหมาะสำหรับคนไทย

## 🚧 แก้ไข/ขยายโปรเจค

ถ้าต้องการให้เพิ่ม:
- ตัวอย่างสคริปต์สำหรับการตั้งค่าเงื่อนไขการกู้คืนแบบ point-in-time (log backups หลายชุด)
- สคริปต์อัตโนมัติสำหรับจัดการไฟล์แบ็กอัพ (PowerShell script) และตัวอย่างการ restore แบบอัตโนมัติ
- README ภาษาอังกฤษหรือเอกสารเชิงลึกเกี่ยวกับการเข้ารหัสแบ็กอัพ
- Notebook เพิ่มเติมสำหรับหัวข้ออื่น ๆ

แจ้งฉันได้ถ้าต้องการให้ผมเพิ่ม README ภาษาอังกฤษ หรือเพิ่มตัวอย่างคำสั่ง PowerShell สำหรับ automation

---
Author: phakkhaphong (project owner)
License: MIT
