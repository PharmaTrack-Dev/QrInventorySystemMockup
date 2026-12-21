/* =====================================================================
   01_create_schema.sql
   QrInventoryDb  -  OUR app's database: where scans are saved.

   The pseudo TSU database (TsuPropertyDb) is the SOURCE: it says what
   each QR code is. This database is OURS: it records which items have
   been FOUND, by whom, when and where.

       QR "TSU-..." --> look up in TsuPropertyDb --> save in QrInventoryDb
                                                      Items  (one row per item found)
                                                      Scans  (one row per scan)

   Tables (same as the ER diagram / sample backend, plus QrCode and
   PropertyNo):
     Users  - people who use the app
     Items  - each property item that has been found at least once
     Scans  - every scan: who, which item, when, GPS, device

   Column names follow the sample backend (Id, UserId, ItemId...) so the
   ASP.NET/EF Core code can map to these tables directly.

   How to run (SSMS): connect to (localdb)\MSSQLLocalDB, open this file,
   Execute (F5). Then run 02_scan_procedures.sql and 03_seed_test_users.sql.
   Safe to re-run: it drops and recreates QrInventoryDb (all scans lost!).
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE master;
GO

IF DB_ID(N'QrInventoryDb') IS NOT NULL
BEGIN
    ALTER DATABASE QrInventoryDb SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE QrInventoryDb;
END
GO

CREATE DATABASE QrInventoryDb;
GO

USE QrInventoryDb;
GO

/* ---------------------------------------------------------------------
   Users
   PasswordHash stays NULL until login (JWT) is added. Never store a
   real password, only a hash made by ASP.NET's PasswordHasher.
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Users
(
    Id              INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Users PRIMARY KEY,
    FullName        NVARCHAR(150) NOT NULL,
    Email           NVARCHAR(200) NOT NULL CONSTRAINT UQ_Users_Email UNIQUE,
    PasswordHash    NVARCHAR(500) NULL,
    Role            NVARCHAR(30)  NOT NULL CONSTRAINT DF_Users_Role DEFAULT (N'Staff')
                    CONSTRAINT CK_Users_Role CHECK (Role IN (N'Staff', N'Admin')),
    IsActive        BIT           NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
    CreatedAt       DATETIME2(0)  NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME())
);
GO

/* ---------------------------------------------------------------------
   Items
   A row is created the FIRST time anyone scans the item. The details
   (PropertyNo ... Location) are a COPY of what TsuPropertyDb said at the
   last scan, so the central log still works if the source is offline.

   QrCode      what the sticker holds; the key we look items up by.
   PropertyNo  unique, from the source.
   SerialNo    can be NULL (tables, chairs); unique when present.
   Status      'Found' for now. Room to grow: 'Missing', 'For Disposal'.
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Items
(
    Id                  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Items PRIMARY KEY,
    QrCode              VARCHAR(20)   NOT NULL CONSTRAINT UQ_Items_QrCode UNIQUE,
    PropertyNo          NVARCHAR(30)  NOT NULL CONSTRAINT UQ_Items_PropertyNo UNIQUE,
    Description         NVARCHAR(300) NOT NULL,
    SerialNo            NVARCHAR(60)  NULL,
    PropertyOwner       NVARCHAR(150) NOT NULL,
    EndUser             NVARCHAR(150) NOT NULL,
    Location            NVARCHAR(200) NOT NULL,
    Status              NVARCHAR(30)  NOT NULL CONSTRAINT DF_Items_Status DEFAULT (N'Found')
                        CONSTRAINT CK_Items_Status CHECK (Status IN (N'Found', N'Missing', N'For Disposal')),
    FirstFoundByUserId  INT NOT NULL
        CONSTRAINT FK_Items_Users_FirstFoundBy REFERENCES dbo.Users(Id),
    FirstFoundAt        DATETIME2(0)  NOT NULL CONSTRAINT DF_Items_FirstFoundAt DEFAULT (SYSUTCDATETIME()),
    LastScannedAt       DATETIME2(0)  NOT NULL CONSTRAINT DF_Items_LastScannedAt DEFAULT (SYSUTCDATETIME())
);
GO

CREATE UNIQUE INDEX UX_Items_SerialNo
    ON dbo.Items(SerialNo)
    WHERE SerialNo IS NOT NULL;
GO

/* ---------------------------------------------------------------------
   Scans
   One row EVERY time a QR is scanned, even for items already found.
   A user's history = their Scans. GPS is optional (no fix / no
   permission). Lat/long as DECIMAL(9,6) = about 10 cm precision.
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Scans
(
    Id          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Scans PRIMARY KEY,
    UserId      INT NOT NULL CONSTRAINT FK_Scans_Users REFERENCES dbo.Users(Id),
    ItemId      INT NOT NULL CONSTRAINT FK_Scans_Items REFERENCES dbo.Items(Id),
    ScannedAt   DATETIME2(0)  NOT NULL CONSTRAINT DF_Scans_ScannedAt DEFAULT (SYSUTCDATETIME()),
    Latitude    DECIMAL(9,6)  NULL CONSTRAINT CK_Scans_Latitude  CHECK (Latitude  BETWEEN -90  AND 90),
    Longitude   DECIMAL(9,6)  NULL CONSTRAINT CK_Scans_Longitude CHECK (Longitude BETWEEN -180 AND 180),
    DeviceInfo  NVARCHAR(200) NULL,
    IsFirstFind BIT           NOT NULL CONSTRAINT DF_Scans_IsFirstFind DEFAULT (0)
);
GO

-- Fast "my history" (newest first) and "scans of this item" lookups.
CREATE INDEX IX_Scans_UserId_ScannedAt ON dbo.Scans(UserId, ScannedAt DESC);
CREATE INDEX IX_Scans_ItemId_ScannedAt ON dbo.Scans(ItemId, ScannedAt DESC);
GO

/* ---------------------------------------------------------------------
   vw_CentralLog  -  every found item, who found it first, scan count.
   Matches the Central Log screen.
   --------------------------------------------------------------------- */
CREATE VIEW dbo.vw_CentralLog
AS
SELECT
    i.Id            AS ItemId,
    i.QrCode,
    i.PropertyNo,
    i.Description,
    i.SerialNo,
    i.PropertyOwner,
    i.EndUser,
    i.Location,
    i.Status,
    u.FullName      AS FirstFoundBy,
    i.FirstFoundAt,
    i.LastScannedAt,
    (SELECT COUNT(*) FROM dbo.Scans s WHERE s.ItemId = i.Id) AS ScanCount
FROM dbo.Items i
JOIN dbo.Users u ON u.Id = i.FirstFoundByUserId;
GO

/* ---------------------------------------------------------------------
   vw_ScanHistory  -  every scan with its item and user.
   Filter by UserId for the My Scan History screen.
   --------------------------------------------------------------------- */
CREATE VIEW dbo.vw_ScanHistory
AS
SELECT
    s.Id            AS ScanId,
    s.UserId,
    u.FullName      AS ScannedBy,
    s.ScannedAt,
    s.IsFirstFind,
    s.Latitude,
    s.Longitude,
    s.DeviceInfo,
    i.Id            AS ItemId,
    i.QrCode,
    i.PropertyNo,
    i.Description,
    i.SerialNo,
    i.PropertyOwner,
    i.EndUser,
    i.Location,
    i.Status
FROM dbo.Scans s
JOIN dbo.Users u ON u.Id = s.UserId
JOIN dbo.Items i ON i.Id = s.ItemId;
GO

PRINT 'QrInventoryDb schema created. Now run 02_scan_procedures.sql';
GO
