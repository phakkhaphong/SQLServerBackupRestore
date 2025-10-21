# SQL Server Backup และ Restore แบบเข้ารหัส (Encryption)

This guide and accompanying scripts demonstrate how to perform encrypted backups and restores in SQL Server, enhancing data security for sensitive information. It covers the creation and management of Database Master Keys (DMK) and Certificates, as well as the process of transferring encrypted backups between SQL Server instances.

คู่มือและตัวอย่างสคริปต์สำหรับการทำ Backup และ Restore ฐานข้อมูล SQL Server โดยใช้การเข้ารหัส (Encryption) เพื่อความปลอดภัยของข้อมูล

## 📑 สารบัญ

- [เอกสารและไฟล์ในโฟลเดอร์นี้](#-เอกสารและไฟล์ในโฟลเดอร์นี้)
- [ภาพรวมของกระบวนการ](#-ภาพรวมของกระบวนการ)
- [วิธีการใช้งาน](#-วิธีการใช้งาน)
- [ข้อมูลสำคัญที่ต้องรู้](#-ข้อมูลสำคัญที่ต้องรู้)
- [ข้อกำหนดเบื้องต้น](#-ข้อกำหนดเบื้องต้น)
- [การปรับแต่งที่จำเป็น](#-การปรับแต่งที่จำเป็น)
- [แนวทางปฏิบัติที่ดี](#-แนวทางปฏิบัติที่ดี-best-practices)
- [การตรวจสอบและ Troubleshooting](#-การตรวจสอบและ-troubleshooting)
- [ตัวอย่างการใช้งานจริง](#-ตัวอย่างการใช้งานจริง)
- [แหล่งข้อมูลเพิ่มเติม](#-แหล่งข้อมูลเพิ่มเติม)

## 📚 เอกสารและไฟล์ในโฟลเดอร์นี้

### Notebook (แนะนำสำหรับผู้เริ่มต้น)

- **`SQL_Backup_Restore_with_Encryption.ipynb`** - Jupyter/SQL Notebook ที่มีคำอธิบายรายละเอียดพร้อมตัวอย่างโค้ด เหมาะสำหรับการเรียนรู้และทำความเข้าใจขั้นตอนทั้งหมด

### SQL Scripts

1. **`CreateDMK_and_CertificateForEncryptBackup.sql`**
   - สร้าง Database Master Key (DMK)
   - สร้าง Certificate สำหรับการเข้ารหัส
   - Backup Certificate และ Private Key ออกมาเป็นไฟล์

2. **`EncryptBackup.sql`**
   - ตัวอย่างการ Backup ฐานข้อมูลพร้อมการเข้ารหัสด้วย AES_256
   - ใช้ Certificate ที่สร้างจากขั้นตอนที่ 1

3. **`RESTORECertificateOtherInstance.sql`**
   - สคริปต์สำหรับ Restore Certificate บน SQL Server Instance อื่น
   - จำเป็นสำหรับการ Restore ฐานข้อมูลที่เข้ารหัสบนเครื่อง Server ใหม่

## 🎯 ภาพรวมของกระบวนการ (Process Overview)

การทำ Backup และ Restore แบบเข้ารหัสใน SQL Server มีขั้นตอนหลักที่สำคัญดังนี้:

```
┌─────────────────────────────────────────────────────────────┐
│  Step 1: สร้าง DMK และ Certificate (Server A)              │
│  - CREATE MASTER KEY                                        │
│  - CREATE CERTIFICATE                                       │
│  - BACKUP CERTIFICATE (export ไฟล์)                        │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  Step 2: Backup ฐานข้อมูลแบบเข้ารหัส (Server A)           │
│  - BACKUP DATABASE ... WITH ENCRYPTION                      │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  Step 3: Restore Certificate (Server B - Optional)         │
│  - Copy ไฟล์ certificate                                    │
│  - CREATE CERTIFICATE FROM FILE                             │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  Step 4: Restore Database (Server A หรือ B)                │
│  - RESTORE DATABASE ...                                     │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 วิธีการใช้งาน

### แนวทางที่ 1: ใช้ Notebook (แนะนำ)

เปิดไฟล์ `SQL_Backup_Restore_with_Encryption.ipynb` ใน:
- Azure Data Studio
- Jupyter Notebook with SQL kernel
- Visual Studio Code with Jupyter extension

Notebook จะแนะนำขั้นตอนทั้งหมดพร้อมคำอธิบายรายละเอียด

### แนวทางที่ 2: ใช้ SQL Scripts โดยตรง

#### ขั้นตอนที่ 1: สร้าง Certificate (รันบน Source Server)

```powershell
# เปลี่ยน <SERVER_NAME> และ path ให้เหมาะสม
sqlcmd -S "<SERVER_NAME>" -E -i "CreateDMK_and_CertificateForEncryptBackup.sql"
```

**สำคัญ:** 
- แก้ไข path `D:\CERT\` ในสคริปต์ให้ตรงกับระบบของคุณ
- เก็บไฟล์ certificate (.bak) ไว้ในที่ปลอดภัย

#### ขั้นตอนที่ 2: Backup ฐานข้อมูลแบบเข้ารหัส

```powershell
# แก้ไขชื่อ database และ backup path ในไฟล์ก่อน
sqlcmd -S "<SERVER_NAME>" -E -i "EncryptBackup.sql"
```

#### ขั้นตอนที่ 3: Restore Certificate (ถ้าต้องการ Restore บน Server อื่น)

```powershell
# 1. Copy ไฟล์ certificate ทั้งสองไปยัง destination server
# 2. รันสคริปต์บน destination server
sqlcmd -S "<DESTINATION_SERVER>" -E -i "RESTORECertificateOtherInstance.sql"
```

#### ขั้นตอนที่ 4: Restore Database

```sql
RESTORE DATABASE [YourDatabase]
FROM [YourBackupDevice]
WITH RECOVERY;
GO
```

## 🔑 ข้อมูลสำคัญที่ต้องรู้

### Encryption Algorithms ที่รองรับ

| Algorithm | ความปลอดภัย | ความเร็ว | แนะนำ |
|-----------|------------|----------|-------|
| AES_256 | สูงที่สุด | ปานกลาง | ⭐ แนะนำ |
| AES_192 | สูง | ปานกลาง | |
| AES_128 | ปานกลาง | เร็ว | |
| TRIPLE_DES_3KEY | ต่ำ | ช้า | ❌ ไม่แนะนำ |

### ไฟล์ที่ได้จากการ Backup Certificate

1. **BACKUP_Cert.bak** - Certificate file
2. **BACKUP_Cert_pk.bak** - Private Key file (encrypted)

**⚠️ คำเตือน:** ไฟล์ทั้งสองนี้สำคัญมาก! หากสูญหาย จะไม่สามารถ Restore ฐานข้อมูลที่เข้ารหัสได้

## 📋 ข้อกำหนดเบื้องต้น

- SQL Server 2014 หรือใหม่กว่า (สำหรับ Encrypted Backup feature)
- สิทธิ์ `sysadmin` หรือ `CONTROL SERVER` permission
- Disk space เพียงพอสำหรับ backup files และ certificate files

## ⚙️ การปรับแต่งที่จำเป็น

ก่อนรันสคริปต์ ให้แก้ไขค่าต่อไปนี้:

1. **Database Name**
   ```sql
   -- แก้จาก
   BACKUP DATABASE [AdventureWorks]
   -- เป็น
   BACKUP DATABASE [YourDatabaseName]
   ```

2. **Certificate Path**
   ```sql
   -- แก้จาก
   TO FILE= 'D:\CERT\BACKUP_Cert.bak'
   -- เป็น path ที่ต้องการ เช่น
   TO FILE= 'C:\MyCertificates\BACKUP_Cert.bak'
   ```

3. **Backup Device/Path**
   ```sql
   -- แก้ไข backup devices ตามต้องการ
   TO [Dev01], [Dev02], [Dev03]
   -- หรือใช้ path โดยตรง
   TO DISK = 'C:\Backups\MyDatabase.bak'
   ```

4. **Passwords**
   ```sql
   -- เปลี่ยนรหัสผ่านทั้ง DMK และ Certificate
   CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'YourStrongPassword123!';
   ENCRYPTION BY PASSWORD='YourCertificatePassword456!'
   ```

## 🛡️ แนวทางปฏิบัติที่ดี (Best Practices)

### ความปลอดภัย

✅ **ควรทำ:**
- ใช้รหัสผ่านที่แข็งแรง (ความยาวอย่างน้อย 12 ตัวอักษร, ผสมตัวพิมพ์ใหญ่-เล็ก, ตัวเลข, สัญลักษณ์)
- เก็บ certificate files แยกจาก backup files
- สำรอง certificate files ไว้หลายชุดในที่ปลอดภัย
- ใช้ AES_256 เพื่อความปลอดภัยสูงสุด
- จำกัดสิทธิ์การเข้าถึงไฟล์ certificate

❌ **ไม่ควรทำ:**
- เก็บรหัสผ่านไว้ในไฟล์ที่เข้าถึงได้ง่าย
- เก็บ certificate กับ backup ในที่เดียวกัน
- ใช้รหัสผ่านที่เดาง่าย
- แชร์ certificate ผ่าน email หรือช่องทางที่ไม่ปลอดภัย

### การจัดการ

- บันทึก certificate metadata (ชื่อ, วันที่สร้าง, วันหมดอายุ) ไว้ในเอกสาร
- ทดสอบการ restore เป็นประจำใน test environment
- มี documentation ชัดเจนสำหรับ disaster recovery procedure
- ตั้งค่า monitoring สำหรับ certificate expiration date

### Performance

- การเข้ารหัสจะใช้ CPU เพิ่มประมาณ 5-10%
- ขนาดไฟล์ backup จะใหญ่ขึ้นเล็กน้อย (ไม่เกิน 5%)
- Backup speed อาจช้าลงเล็กน้อยขึ้นอยู่กับขนาดฐานข้อมูล

## 🔍 การตรวจสอบและ Troubleshooting

### ตรวจสอบ Certificates ในระบบ

```sql
-- ดู certificates ทั้งหมด
SELECT 
    name, 
    certificate_id, 
    pvt_key_encryption_type_desc, 
    subject, 
    expiry_date,
    start_date
FROM sys.certificates
ORDER BY name;

-- ตรวจสอบ Master Key
SELECT 
    name,
    symmetric_key_id,
    key_length,
    algorithm_desc
FROM sys.symmetric_keys 
WHERE name = '##MS_DatabaseMasterKey##';
```

### ปัญหาที่พบบ่อยและวิธีแก้

1. **Error: "Cannot find the certificate"**
   - ตรวจสอบว่าได้สร้าง certificate แล้ว
   - ตรวจสอบชื่อ certificate ให้ตรงกัน

2. **Error: "The certificate's private key cannot be found"**
   - ต้อง restore certificate พร้อม private key
   - ตรวจสอบว่ามี Master Key ในระบบ

3. **Error: "Cannot open backup device"**
   - ตรวจสอบ path และสิทธิ์การเข้าถึง
   - ตรวจสอบว่า SQL Server service account มีสิทธิ์เขียนไฟล์

4. **Error: "Password does not meet complexity requirements"**
   - ใช้รหัสผ่านที่แข็งแรงขึ้น
   - ควรมีอย่างน้อย 8 ตัวอักษร ผสมตัวพิมพ์และสัญลักษณ์

## 📊 ตัวอย่างการใช้งานจริง

### Scenario 1: Backup ประจำวันแบบเข้ารหัส

```sql
-- Full Backup แบบเข้ารหัสทุกวัน
BACKUP DATABASE [ProductionDB] 
TO DISK = N'\\BackupServer\Backups\ProductionDB_Full.bak'
WITH 
    FORMAT, 
    INIT,
    COMPRESSION,
    STATS = 10,
    ENCRYPTION(ALGORITHM = AES_256, SERVER CERTIFICATE = [BACKUP_Cert]),
    DESCRIPTION = N'Full Backup - ' + CONVERT(NVARCHAR(20), GETDATE(), 120);
GO
```

### Scenario 2: Transaction Log Backup แบบเข้ารหัส

```sql
-- Log Backup แบบเข้ารหัสทุกชั่วโมง
BACKUP LOG [ProductionDB]
TO DISK = N'\\BackupServer\Logs\ProductionDB_Log.trn'
WITH 
    COMPRESSION,
    ENCRYPTION(ALGORITHM = AES_256, SERVER CERTIFICATE = [BACKUP_Cert]),
    DESCRIPTION = N'Log Backup - ' + CONVERT(NVARCHAR(20), GETDATE(), 120);
GO
```

### Scenario 3: Disaster Recovery - Restore บน Server ใหม่

```sql
-- 1. สร้าง Master Key บน new server
USE master;
CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'NewServerPassword123!';
GO

-- 2. Restore Certificate
CREATE CERTIFICATE BACKUP_cert 
FROM FILE='\\SecureLocation\BACKUP_Cert.bak'
WITH PRIVATE KEY 
(
    FILE='\\SecureLocation\BACKUP_Cert_pk.bak',
    DECRYPTION BY PASSWORD='OriginalCertPassword456!'
);
GO

-- 3. Restore Database
RESTORE DATABASE [ProductionDB]
FROM DISK = N'\\BackupServer\Backups\ProductionDB_Full.bak'
WITH 
    MOVE N'ProductionDB' TO N'D:\SQLData\ProductionDB.mdf',
    MOVE N'ProductionDB_log' TO N'D:\SQLData\ProductionDB_log.ldf',
    RECOVERY,
    STATS = 10;
GO
```

## 📖 แหล่งข้อมูลเพิ่มเติม

- [Microsoft Docs: Backup Encryption](https://docs.microsoft.com/en-us/sql/relational-databases/backup-restore/backup-encryption)
- [Microsoft Docs: Create Certificate](https://docs.microsoft.com/en-us/sql/t-sql/statements/create-certificate-transact-sql)
- [Microsoft Docs: Encrypted Backup Best Practices](https://docs.microsoft.com/en-us/sql/relational-databases/security/encryption/sql-server-encryption)

## 🤝 การสนับสนุน

หากพบปัญหาหรือมีคำถาม:
1. ตรวจสอบ SQL Server Error Log
2. อ่าน documentation ใน Notebook
3. ตรวจสอบ troubleshooting section ด้านบน

## 📝 License

MIT License - ดูรายละเอียดใน LICENSE file ที่ root ของ repository

---

**หมายเหตุ:** ทดสอบสคริปต์ทั้งหมดใน test environment ก่อนนำไปใช้ใน production environment เสมอ

