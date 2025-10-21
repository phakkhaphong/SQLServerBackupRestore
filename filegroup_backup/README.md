# FileGroup Backup Strategy - สำหรับ Large Databases

คู่มือและสคริปต์สำหรับเรียนรู้ FileGroup Backup Strategy ซึ่งเป็นเทคนิคสำหรับ backup และ restore large databases อย่างมีประสิทธิภาพ

## 🎯 ภาพรวมของ Lab

Lab นี้มุ่งเน้นที่ **FileGroup Backup Strategy** ซึ่งเป็นเทคนิคขั้นสูงที่ออกแบบมาเพื่อจัดการการสำรองและกู้คืนฐานข้อมูล SQL Server ขนาดใหญ่มาก (ระดับ Terabytes หรือมากกว่า) อย่างมีประสิทธิภาพ โดยมีหลักการสำคัญดังนี้:

*   **การแบ่งกลุ่มไฟล์ (Filegroup Segmentation)**: แบ่งฐานข้อมูลออกเป็นกลุ่มไฟล์ (filegroups) ตามลักษณะการใช้งานของข้อมูล เช่น ข้อมูลปัจจุบัน ข้อมูลประวัติ หรือข้อมูลที่เก็บถาวร
*   **การสำรองข้อมูลแยกส่วน (Individual Filegroup Backup)**: ทำการสำรองข้อมูลแต่ละ filegroup แยกกัน ทำให้สามารถลดขนาดและเวลาในการสำรองข้อมูลลงได้อย่างมาก
*   **การกู้คืนแบบ Piecemeal (Piecemeal Restore)**: กู้คืนฐานข้อมูลทีละ filegroup ซึ่งช่วยให้ส่วนที่สำคัญที่สุดของฐานข้อมูลสามารถกลับมาออนไลน์และใช้งานได้รวดเร็วขึ้นอย่างเห็นได้ชัด ลด Recovery Time Objective (RTO) ลงอย่างมาก

## 📋 Disaster Recovery Scenarios

Lab นี้แบ่งเป็น **2 scenarios ที่แยกกันชัดเจน** แต่ละ scenario มี backup และ restore scripts เป็นคู่กัน:

| Feature | Scenario A 🔥 | Scenario B 💥 |
|---------|--------------|--------------|
| **สถานการณ์** | บาง filegroup เสียหาย | Database ทั้งหมดสูญหาย |
| **Scripts** | Steps 02 + 03 (2 files) | Steps 04 + 05 (2 files) |
| **Backup Type** | Individual Filegroup | Partial Backup |
| **Restore Type** | Individual Restore | Piecemeal Restore |
| **RTO** | 3-5 นาที | 3 นาที (online) |
| **Complexity** | ⭐⭐ กลาง | ⭐⭐⭐ สูง |

---

Lab นี้ครอบคลุม 2 scenarios หลัก:

### 🔥 Scenario 1: บาง Filegroup เสียหาย (Partial Failure)
```
สถานการณ์: Disk failure ใน filegroup เดียว

❌ เสียหาย: FG_Current (100 MB)
✅ ปกติ:    PRIMARY, FG_History, FG_Archive

กลยุทธ์:
  Step_02: Backup filegroups แยกกัน
  Step_03: Restore เฉพาะ FG_Current

ผลลัพธ์:
  ⏱️ RTO: 3-5 นาที (restore เฉพาะที่เสียหาย)
  💰 ประหยัดเวลา 70%
```

### 💥 Scenario 2: Database ทั้งหมดสูญหาย (Complete Disaster)
```
สถานการณ์: Server failure, ไฟล์ทั้งหมดสูญหาย

❌ เสียหาย: PRIMARY, FG_Current, FG_History, FG_Archive

กลยุทธ์:
  Step_04: สร้าง Partial Backup (ประจำวัน)
  Step_05: Piecemeal Restore (ทีละ filegroup)

ผลลัพธ์:
  Phase 1: ⏱️ 3 นาที → ✅ Database ONLINE! (critical data)
  Phase 2: ⏱️ +5 นาที → Historical data (background)
  Phase 3: ⏱️ +3 นาที → Archive data (optional)
  
  ⏰ RTO: 3 นาที! (80% เร็วกว่า traditional restore)
```

## 💡 เมื่อไรควรพิจารณาใช้ FileGroup Backup Strategy

การนำ FileGroup Backup Strategy มาใช้จะให้ประโยชน์สูงสุดในสถานการณ์เฉพาะทางดังนี้:

### ✅ ควรใช้เมื่อ:

*   **ฐานข้อมูลขนาดใหญ่มาก**: เหมาะสำหรับฐานข้อมูลที่มีขนาดใหญ่กว่า 500 GB ขึ้นไป ซึ่งการสำรองข้อมูลทั้งหมดใช้เวลานานและใช้ทรัพยากรมาก
*   **ช่วงเวลาสำรองข้อมูลจำกัด (Limited Backup Window)**: เมื่อไม่สามารถทำการสำรองข้อมูลทั้งหมดได้ภายในช่วงเวลาที่กำหนด การสำรองแยก filegroup ช่วยลดเวลาในการสำรองข้อมูลรายวัน
*   **ข้อมูลประวัติที่ไม่เปลี่ยนแปลง (Static Historical Data)**: หากมีข้อมูลจำนวนมากที่เป็นแบบอ่านอย่างเดียว (READ-ONLY) สามารถสำรองข้อมูลส่วนนี้เพียงครั้งเดียวและเก็บไว้ได้นาน
*   **ต้องการ RTO (Recovery Time Objective) ต่ำมาก**: ช่วยให้ส่วนที่สำคัญของฐานข้อมูลกลับมาออนไลน์ได้รวดเร็วที่สุดผ่าน Piecemeal Restore
*   **ข้อมูลมีการแบ่งตามวงจรชีวิต (Data Lifecycle Segmentation)**: เมื่อข้อมูลสามารถแบ่งกลุ่มได้อย่างชัดเจนตามวงจรชีวิต เช่น ข้อมูลปัจจุบัน ข้อมูลประวัติ หรือข้อมูลที่เก็บถาวร

### ❌ ไม่ควรใช้เมื่อ:

*   **ฐานข้อมูลขนาดเล็ก**: สำหรับฐานข้อมูลขนาดเล็ก (น้อยกว่า 100 GB) ความซับซ้อนที่เพิ่มขึ้นจากการจัดการ filegroup อาจไม่คุ้มค่า
*   **ข้อมูลมีการเปลี่ยนแปลงบ่อยทั่วทั้งฐานข้อมูล**: หากข้อมูลทั้งหมดมีการเปลี่ยนแปลงบ่อย การแบ่ง filegroup อาจไม่ช่วยลดเวลา backup ได้มากนัก
*   **ทีมงานขาดประสบการณ์**: การจัดการ filegroup และ Piecemeal Restore ต้องการความเข้าใจและประสบการณ์ทางเทคนิคในระดับหนึ่ง
*   **ไม่มีข้อกำหนด RTO ที่เข้มงวด**: หากสามารถยอมรับ RTO ที่นานขึ้นได้ การใช้กลยุทธ์ backup/restore แบบดั้งเดิมอาจเพียงพอ

## 📂 ไฟล์และลำดับการใช้งาน

ใน Lab นี้ คุณจะได้เรียนรู้และฝึกปฏิบัติเกี่ยวกับ:

1.  **FileGroup Backup**: ทำความเข้าใจและใช้งานการสำรองข้อมูลแต่ละ Filegroup แยกกัน เพื่อลดขนาดและเวลาในการสำรองข้อมูล.
2.  **Partial Backup**: เรียนรู้การทำ Partial Backup ซึ่งจะสำรองเฉพาะ Primary Filegroup และ Filegroup ที่เป็น Read-Write เท่านั้น เหมาะสำหรับฐานข้อมูลขนาดใหญ่ที่มีข้อมูล Read-Only จำนวนมาก.
3.  **Individual Filegroup Restore**: ฝึกกู้คืนเฉพาะ Filegroup ที่เสียหาย เพื่อลดเวลาการกู้คืน (RTO) และไม่กระทบกับส่วนอื่นๆ ของฐานข้อมูล.
4.  **Piecemeal Restore**: ศึกษาเทคนิค Piecemeal Restore ที่ช่วยให้สามารถกู้คืนฐานข้อมูลทีละ Filegroup ทำให้ส่วนที่สำคัญที่สุดของฐานข้อมูลกลับมาออนไลน์ได้รวดเร็วที่สุด.

### Common Setup
| ลำดับ | ไฟล์ | วัตถุประสงค์ | ระยะเวลา |
|-------|------|-------------|---------|
| 1️⃣ | `Step_01_Create_Database_With_Filegroups.sql` | สร้าง database พร้อม 4 filegroups (ใช้ร่วมกัน) | ~3 นาที |

### 🔥 Scenario A: บาง Filegroup เสียหาย (Partial Failure)
| ลำดับ | ไฟล์ | วัตถุประสงค์ | ระยะเวลา |
|-------|------|-------------|---------|
| 2️⃣ | `Scenario_A_Step_02_Filegroup_Backup_Strategy.sql` | จำลอง filegroup backup ตามกำหนดเวลา | ~5 นาที |
| 3️⃣ | `Scenario_A_Step_03_Restore_Individual_Filegroup.sql` | **Restore เฉพาะ filegroup ที่เสียหาย** | ~3 นาที |

**Use Case:** Disk failure ใน filegroup เดียว, File corruption

### 💥 Scenario B: Database ทั้งหมดสูญหาย (Complete Disaster)
| ลำดับ | ไฟล์ | วัตถุประสงค์ | ระยะเวลา |
|-------|------|-------------|---------|
| 4️⃣ | `Scenario_B_Step_04_Partial_Backup.sql` | Partial Backup (PRIMARY + READ-WRITE) | ~3 นาที |
| 5️⃣ | `Scenario_B_Step_05_Piecemeal_Restore.sql` | Piecemeal Restore (ทีละ filegroup) | ~5 นาที |

**Use Case:** Server failure, Complete data loss, ต้องการ RTO ต่ำ

## 🗂️ Filegroup Structure

```
SalesDB
├── PRIMARY (50 MB)          - System tables, Lookup data
│   ├── Categories
│   └── Customers
│
├── FG_Current (100 MB) ✍️   - ข้อมูลปี 2024 (READ-WRITE)
│   └── Sales_2024
│
├── FG_History (200 MB) 🔒   - ข้อมูลปี 2022-2023 (READ-ONLY)
│   ├── Sales_2023
│   └── Sales_2022
│
└── FG_Archive (100 MB) 🔒   - ข้อมูลปี 2020-2021 (READ-ONLY)
    ├── Sales_2021
    └── Sales_2020
```

## 📅 Backup Strategy

### Daily Backups (จันทร์-เสาร์)
```
⏰ 22:00 น.  → Filegroup Backup (PRIMARY + FG_Current)
⏰ ทุกชั่วโมง → Transaction Log Backup
```

### Weekly Backups (อาทิตย์)
```
⏰ 22:00 น.  → Full Database Backup (ทุก filegroups)
```

### One-Time Backups (หลัง set READ-ONLY)
```
🔒 FG_History → Backup ครั้งเดียว → เก็บถาวร
🔒 FG_Archive → Backup ครั้งเดียว → เก็บถาวร
```

## 💰 ประโยชน์ที่ได้รับ

### 1. ลด Backup Time
```
❌ Traditional Full Backup: 450 MB ทุกวัน
✅ Filegroup Backup:        150 MB ทุกวัน
💚 ประหยัดเวลา: 67%
```

### 2. ลด Storage Cost
```
📅 สัปดาห์ละ:
❌ Traditional: 3,150 MB
✅ Filegroup:   1,050 MB + (300 MB one-time)
💚 ประหยัด storage: ~60%
```

### 3. ลด Recovery Time (RTO)
```
❌ Traditional Restore: 15 นาที → Database ONLINE
✅ Piecemeal Restore:   3 นาที → Database ONLINE! (PRIMARY + Current)
                       +5 นาที → History ONLINE (background)
                       +3 นาที → Archive ONLINE (optional)

💚 ลด RTO: 80% (จาก 15 นาที → 3 นาที)
```

## 🚀 Quick Start

### ขั้นตอนที่ 1: สร้าง Database

```powershell
# สร้าง folders
New-Item -Path "D:\FileGroupDB\Data" -ItemType Directory -Force
New-Item -Path "D:\FileGroupDB\Backups" -ItemType Directory -Force

# รันสคริปต์
cd filegroup_backup
sqlcmd -S "localhost" -E -i "Step_01_Create_Database_With_Filegroups.sql"
```

**ผลลัพธ์:**
- Database SalesDB พร้อม 4 filegroups
- FG_History และ FG_Archive เป็น READ-ONLY
- ข้อมูลตัวอย่าง 2,100+ rows

---

### 🔥 Scenario A: บาง Filegroup เสียหาย

**ขั้นตอนที่ 2: Filegroup Backup Strategy**

```powershell
sqlcmd -S "localhost" -E -i "Scenario_A_Step_02_Filegroup_Backup_Strategy.sql"
```

**ผลลัพธ์:**
- Full backup (ทุก filegroups)
- Filegroup backups (แยกกัน)
- Differential filegroup backup
- Transaction log backups

**ขั้นตอนที่ 3: Restore Individual Filegroup**

```powershell
sqlcmd -S "localhost" -E -i "Scenario_A_Step_03_Restore_Individual_Filegroup.sql"
```

**ผลลัพธ์:**
- จำลอง FG_Current filegroup เสียหาย
- Restore เฉพาะ filegroup ที่เสียหาย
- Filegroups อื่นไม่ต้อง restore
- ⚡ RTO: 3-5 นาที

---

### 💥 Scenario B: Database ทั้งหมดสูญหาย

**ขั้นตอนที่ 4: Partial Backup**

```powershell
sqlcmd -S "localhost" -E -i "Scenario_B_Step_04_Partial_Backup.sql"
```

**ผลลัพธ์:**
- Partial backup (PRIMARY + FG_Current only)
- เปรียบเทียบกับ Full backup
- แสดง cost savings (67%)

**ขั้นตอนที่ 5: Piecemeal Restore**

```powershell
sqlcmd -S "localhost" -E -i "Scenario_B_Step_05_Piecemeal_Restore.sql"
```

**ผลลัพธ์:**
- Phase 1: PRIMARY + FG_Current online (~3 นาที) ✅
- Phase 2: FG_History online (background)
- Phase 3: FG_Archive online (optional)
- 🚀 RTO: 3 นาที! (ลด 80%)

## 📊 Backup Types เปรียบเทียบ

| Backup Type | เนื้อหา | ขนาด | เวลา | ใช้เมื่อ |
|-------------|---------|------|------|---------|
| **Full Backup** | ทุก filegroups | 450 MB | 10 นาที | สัปดาห์ละครั้ง |
| **Filegroup Backup** | 1 filegroup | 50-200 MB | 1-4 นาที | ทุกวัน (แยกกัน) |
| **Partial Backup** | PRIMARY + READ-WRITE | 150 MB | 3 นาที | ทุกวัน (รวมกัน) |
| **Differential** | ส่วนที่เปลี่ยนแปลง | 10-50 MB | 1 นาที | ระหว่างวัน |

## 🔄 Restore Strategies เปรียบเทียบ

### 1. Individual Filegroup Restore (บาง filegroup เสียหาย)
```
Scenario: เฉพาะ FG_Current เสียหาย
Solution: Restore FG_Current + transaction logs
⏱️ 3-5 นาที → ✅ Database ONLINE

RTO: 3-5 นาที
✓ ไม่ต้อง restore filegroups อื่น
✓ ประหยัดเวลา 70%
```

### 2. Traditional Full Restore (ทั้ง database เสียหาย)
```
Step 1: Restore full backup
⏱️ 10 นาที → ⌛ Database OFFLINE
⏱️ 15 นาที → ✅ Database ONLINE

RTO: 15 นาที
```

### 3. Piecemeal Restore (แนะนำสำหรับ Large DB)
```
Phase 1: Restore PRIMARY + FG_Current
⏱️ 3 นาที → ✅ Database ONLINE! (Users can work!)

Phase 2: Restore FG_History (background)
⏱️ +5 นาที → ✅ Historical data available

Phase 3: Restore FG_Archive (optional)
⏱️ +3 นาที → ✅ Complete!

RTO: 3 นาที! (80% faster)
```

## ⚙️ ข้อกำหนดเบื้องต้น

### Software
- SQL Server 2014+ (Enterprise หรือ Developer Edition แนะนำ)
- SSMS หรือ sqlcmd
- PowerShell (สำหรับสร้าง folders)

### Hardware
- Disk space: อย่างน้อย 2 GB
  - Data files: ~500 MB
  - Backup files: ~1.5 GB

### Permissions
- `sysadmin` server role หรือ
- `dbcreator` + `BACKUP DATABASE` permissions

## 🛡️ Best Practices

### การวางแผน Filegroup Strategy

1. **แบ่ง Filegroups ตาม Data Lifecycle**
   ```
   Current Data (ปัจจุบัน)     → FG_Current (READ-WRITE)
   Historical Data (1-3 ปี)    → FG_History (READ-ONLY)
   Archive Data (>3 ปี)        → FG_Archive (READ-ONLY)
   ```

2. **Set Filegroups เป็น READ-ONLY เมื่อเหมาะสม**
   - หลังจากปีปิด (year-end close)
   - ข้อมูลไม่มีการแก้ไขแล้ว
   - Backup แค่ครั้งเดียว แล้วใช้ซ้ำได้

3. **วางแผน File Placement**
   ```
   D:\SQL\Data\
   ├── Fast SSD → PRIMARY, FG_Current
   ├── Standard HDD → FG_History
   └── Slow Storage → FG_Archive
   ```

### การจัดการ Backup

1. **Backup Schedule**
   ```sql
   -- Daily: Partial backup
   BACKUP DATABASE SalesDB READ_WRITE_FILEGROUPS
   TO DISK = '...' WITH COMPRESSION;
   
   -- Hourly: Log backup
   BACKUP LOG SalesDB TO DISK = '...' WITH COMPRESSION;
   
   -- Weekly: Full backup
   BACKUP DATABASE SalesDB TO DISK = '...' WITH COMPRESSION;
   ```

2. **Backup Retention**
   - Full backups: 4 สัปดาห์
   - Filegroup backups: 1 สัปดาห์
   - Log backups: 7 วัน
   - READ-ONLY filegroup backups: ถาวร

3. **Monitoring**
   ```sql
   -- ตรวจสอบ backup history
   SELECT 
       database_name,
       type,
       backup_start_date,
       backup_size/1024/1024 AS SizeMB
   FROM msdb.dbo.backupset
   WHERE database_name = 'SalesDB'
   ORDER BY backup_start_date DESC;
   ```

### การจัดการ Restore

1. **ทดสอบ Restore เป็นประจำ**
   - Test full restore ทุกเดือน
   - Test piecemeal restore ทุกไตรมาส
   - Document procedures

2. **Automation**
   - สร้าง PowerShell scripts สำหรับ restore
   - Test automation ใน non-production environment
   - Document steps และ dependencies

3. **Disaster Recovery Plan**
   ```
   Priority 1: PRIMARY + FG_Current (critical - 3 min)
   Priority 2: FG_History (important - +5 min)
   Priority 3: FG_Archive (optional - +3 min)
   ```

## 🔍 Troubleshooting

### ปัญหาที่พบบ่อย

#### 1. "Filegroup cannot be backed up because it is read-only"
```sql
-- Solution: ใช้ READ_WRITE_FILEGROUPS สำหรับ partial backup
BACKUP DATABASE SalesDB READ_WRITE_FILEGROUPS
TO DISK = '...' WITH COMPRESSION;
```

#### 2. "Cannot restore filegroup - database not in restoring state"
```sql
-- Solution: Restore PRIMARY with PARTIAL first
RESTORE DATABASE SalesDB 
FILEGROUP = 'PRIMARY'
FROM DISK = '...' 
WITH PARTIAL, NORECOVERY;
```

#### 3. "Cannot restore log - log chain broken"
```sql
-- Solution: ต้องมี log backups ครบถ้วน
-- Restore logs ตามลำดับ LSN
```

#### 4. "Table cannot be accessed - filegroup is offline"
```sql
-- Solution: Restore filegroup ที่ขาดหายไป
RESTORE DATABASE SalesDB 
FILEGROUP = 'FG_History'
FROM DISK = '...' 
WITH NORECOVERY;

RESTORE LOG SalesDB FROM DISK = '...' WITH RECOVERY;
```

## 📚 แนวคิดเพิ่มเติม

### Partitioning vs Filegroups

**Filegroups** = Physical organization
- แบ่ง files ตาม storage location
- Backup/Restore flexibility
- Performance tuning

**Partitioning** = Logical organization  
- แบ่งข้อมูลในตารางตาม range
- Query performance
- Data management (sliding window)

**Best Practice:** ใช้ทั้งสอง!
```
Partition by Date → Place on Filegroups → Backup by Filegroup
```

### ตัวอย่าง Production Strategy

```
Large E-commerce Database (5 TB):

Filegroups:
├── PRIMARY (5 GB)           - System, Lookup
├── FG_Orders_2024 (500 GB)  - Current orders [READ-WRITE]
├── FG_Orders_2023 (400 GB)  - Last year [READ-ONLY]
├── FG_Orders_2022 (300 GB)  - Archive [READ-ONLY]
└── FG_Orders_2021 (200 GB)  - Archive [READ-ONLY]

Backup Strategy:
Daily:   PRIMARY + FG_Orders_2024 (505 GB) - 2 hours
Weekly:  Full backup (1.4 TB) - 6 hours
Once:    READ-ONLY filegroups - store forever

Traditional Full Backup: 5 TB ทุกวัน - 20 hours! ❌
Filegroup Strategy:      505 GB ทุกวัน - 2 hours ✅
Savings: 90% time, 90% storage
```

## 📖 แหล่งข้อมูลเพิ่มเติม

### Microsoft Documentation
- [File and Filegroup Backups](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/file-and-filegroup-backups-sql-server)
- [Piecemeal Restores](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/piecemeal-restores-sql-server)
- [Partial Backups](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/partial-backups-sql-server)

### Related Topics
- **generic_backup/** - เรียนรู้พื้นฐาน backup/restore ก่อน
- **backup_restore_with_encryption/** - เพิ่ม security ให้ filegroup backups

## 🎓 Learning Path

```
1. เริ่มจาก: generic_backup/ (พื้นฐาน)
2. เรียนรู้: filegroup_backup/ (ขั้นสูง - ตัวนี้)
3. ผสมกับ: backup_restore_with_encryption/ (security)
```

## 💡 Key Takeaways

1. **FileGroup Strategy ลด backup time และ storage มาก**
2. **READ-ONLY filegroups backup ครั้งเดียว**
3. **Partial backup = PRIMARY + READ-WRITE filegroups**
4. **Piecemeal restore ลด RTO อย่างมาก**
5. **เหมาะสำหรับ large databases (> 500 GB)**

---

**Author:** SQL Server Backup/Restore Lab  
**Level:** Advanced  
**Estimated Time:** 20-30 นาที  
**License:** MIT

