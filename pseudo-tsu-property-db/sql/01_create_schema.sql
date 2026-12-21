/* =====================================================================
   01_create_schema.sql
   Pseudo "TSU property records" database  -  FAKE DATA ONLY

   This stands in for the university's own property records (the source
   we will later get from TSU). Our app's database (QrInventoryDb) is a
   SEPARATE database: the app scans a QR, our API looks the QR code up
   here, and copies the details into QrInventoryDb as "found".

   How to run (SSMS):
     1. Connect to (localdb)\MSSQLLocalDB  or  .\SQLEXPRESS
     2. Open this file, press Execute (F5)
     3. Then open 02_seed_fake_data.sql and Execute it

   Safe to re-run: it drops and recreates the TsuPropertyDb database.
   ===================================================================== */

-- Needed for the filtered unique index below (SSMS turns these on by
-- default, sqlcmd does not).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE master;
GO

IF DB_ID(N'TsuPropertyDb') IS NOT NULL
BEGIN
    ALTER DATABASE TsuPropertyDb SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TsuPropertyDb;
END
GO

CREATE DATABASE TsuPropertyDb;
GO

USE TsuPropertyDb;
GO

/* ---------------------------------------------------------------------
   Offices  -  the office or college that OWNS the property
   (the "Property Owner" field), e.g. CCS, Registrar, Library.
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Offices
(
    OfficeId    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Offices PRIMARY KEY,
    OfficeCode  NVARCHAR(20)  NOT NULL CONSTRAINT UQ_Offices_OfficeCode UNIQUE,
    OfficeName  NVARCHAR(150) NOT NULL
);
GO

/* ---------------------------------------------------------------------
   EndUsers  -  the employee accountable for the item (the "End-User").
   --------------------------------------------------------------------- */
CREATE TABLE dbo.EndUsers
(
    EndUserId   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_EndUsers PRIMARY KEY,
    FullName    NVARCHAR(150) NOT NULL,
    Position    NVARCHAR(100) NULL,
    OfficeId    INT NOT NULL
        CONSTRAINT FK_EndUsers_Offices REFERENCES dbo.Offices(OfficeId),
    CONSTRAINT UQ_EndUsers_Name_Office UNIQUE (FullName, OfficeId)
);
GO

/* ---------------------------------------------------------------------
   Locations  -  where the item is supposed to be (building + room).
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Locations
(
    LocationId  INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Locations PRIMARY KEY,
    Building    NVARCHAR(100) NOT NULL,
    Room        NVARCHAR(100) NOT NULL,
    CONSTRAINT UQ_Locations_Building_Room UNIQUE (Building, Room)
);
GO

/* ---------------------------------------------------------------------
   Properties  -  one row per physical item, one QR sticker per row.

   QrCode      What the QR sticker holds, e.g. TSU-7K3M9QX2PD.
               Random (not 0001, 0002...) so nobody can guess the next
               item's code. It is the ONLY thing printed in the QR.
   PropertyNo  The university's property number (unique).
   SerialNo    Manufacturer serial. Some items (tables, chairs) have
               none, so it can be NULL; when present it must be unique.
   --------------------------------------------------------------------- */
CREATE TABLE dbo.Properties
(
    PropertyId      INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Properties PRIMARY KEY,
    QrCode          VARCHAR(20)   NOT NULL CONSTRAINT UQ_Properties_QrCode UNIQUE,
    PropertyNo      NVARCHAR(30)  NOT NULL CONSTRAINT UQ_Properties_PropertyNo UNIQUE,
    Description     NVARCHAR(300) NOT NULL,
    SerialNo        NVARCHAR(60)  NULL,
    OwnerOfficeId   INT NOT NULL
        CONSTRAINT FK_Properties_Offices REFERENCES dbo.Offices(OfficeId),
    EndUserId       INT NOT NULL
        CONSTRAINT FK_Properties_EndUsers REFERENCES dbo.EndUsers(EndUserId),
    LocationId      INT NOT NULL
        CONSTRAINT FK_Properties_Locations REFERENCES dbo.Locations(LocationId),
    DateAcquired    DATE          NULL,
    UnitCost        DECIMAL(12,2) NULL,
    ItemCondition   NVARCHAR(30)  NOT NULL CONSTRAINT DF_Properties_Condition DEFAULT (N'Serviceable'),
    CreatedAt       DATETIME2(0)  NOT NULL CONSTRAINT DF_Properties_CreatedAt DEFAULT (SYSUTCDATETIME())
);
GO

-- Unique serial numbers, but only among rows that have one (NULLs allowed).
CREATE UNIQUE INDEX UX_Properties_SerialNo
    ON dbo.Properties(SerialNo)
    WHERE SerialNo IS NOT NULL;
GO

/* ---------------------------------------------------------------------
   vw_PropertyLookup  -  the flat shape the app needs.
   Joins the lookup tables so a caller gets plain text fields:
   Property No, Description, Serial No, Owner, End-User, Location.
   --------------------------------------------------------------------- */
CREATE VIEW dbo.vw_PropertyLookup
AS
SELECT
    p.QrCode,
    p.PropertyNo,
    p.Description,
    p.SerialNo,
    o.OfficeCode                    AS OwnerOfficeCode,
    o.OfficeName                    AS PropertyOwner,
    e.FullName                      AS EndUser,
    e.Position                      AS EndUserPosition,
    l.Building + N', ' + l.Room     AS Location,
    p.DateAcquired,
    p.UnitCost,
    p.ItemCondition
FROM dbo.Properties p
JOIN dbo.Offices   o ON o.OfficeId   = p.OwnerOfficeId
JOIN dbo.EndUsers  e ON e.EndUserId  = p.EndUserId
JOIN dbo.Locations l ON l.LocationId = p.LocationId;
GO

/* ---------------------------------------------------------------------
   usp_GetPropertyByQr  -  "the pseudo API".
   Give it the text read from a QR; get back one row, or no rows if the
   code is unknown.

       EXEC dbo.usp_GetPropertyByQr @QrCode = 'TSU-XXXXXXXXXX';
   --------------------------------------------------------------------- */
CREATE PROCEDURE dbo.usp_GetPropertyByQr
    @QrCode VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_PropertyLookup
    WHERE QrCode = UPPER(LTRIM(RTRIM(@QrCode)));
END
GO

/* ---------------------------------------------------------------------
   Read-only login for our API (optional, for later).
   Our ASP.NET API should only READ this database. When you set it up
   on a real server, create a login with db_datareader only, e.g.:

     CREATE LOGIN qr_api_reader WITH PASSWORD = '<choose one, keep it out of git>';
     CREATE USER  qr_api_reader FOR LOGIN qr_api_reader;
     ALTER ROLE db_datareader ADD MEMBER qr_api_reader;
     GRANT EXECUTE ON dbo.usp_GetPropertyByQr TO qr_api_reader;

   With LocalDB + Windows login you can skip this.
   --------------------------------------------------------------------- */
PRINT 'TsuPropertyDb schema created. Now run 02_seed_fake_data.sql';
GO
