/* =====================================================================
   02_scan_procedures.sql
   The "save a scan" logic, in SQL, so you can test the whole flow in
   SSMS before the API exists. Run after 01_create_schema.sql.

   NOTE: usp_RecordScan reads the pseudo source TsuPropertyDb directly
   (both databases on the same server, e.g. (localdb)\MSSQLLocalDB).
   When TSU gives us their real API, the ASP.NET backend will call that
   API instead and only the "look it up in the source" step changes.
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE QrInventoryDb;
GO

/* ---------------------------------------------------------------------
   usp_RecordScan  -  what happens when the app scans a QR.

     1. Check the user exists and is active.          (error 50002 if not)
     2. Look the code up in TsuPropertyDb.             (error 50001 if unknown)
     3. Item not in our Items yet?  -> insert it, Status 'Found',
        FirstFoundBy = this user.   (IsNewItem = 1)
        Already there?              -> refresh its details from the
        source (end-user or location may have changed). (IsNewItem = 0)
     4. Always add a Scans row.
     5. Return the saved item + scan as one row.

   Steps 3 and 4 run in ONE transaction: either both are saved or
   neither. UPDLOCK/HOLDLOCK stops two phones that scan the same new
   item at the same moment from both inserting it.

   Example:
     EXEC dbo.usp_RecordScan
          @QrCode = 'TSU-3SJDRPECB6', @UserId = 1,
          @Latitude = 15.636500, @Longitude = 120.414700,
          @DeviceInfo = 'Android 14 test phone';
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_RecordScan
    @QrCode     VARCHAR(20),
    @UserId     INT,
    @Latitude   DECIMAL(9,6)  = NULL,
    @Longitude  DECIMAL(9,6)  = NULL,
    @DeviceInfo NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;   -- any error rolls the whole transaction back

    SET @QrCode = UPPER(LTRIM(RTRIM(@QrCode)));

    -- 1. user
    IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE Id = @UserId AND IsActive = 1)
        THROW 50002, 'Unknown or inactive user.', 1;

    -- 2. look up the source
    DECLARE @PropertyNo NVARCHAR(30), @Description NVARCHAR(300), @SerialNo NVARCHAR(60),
            @PropertyOwner NVARCHAR(150), @EndUser NVARCHAR(150), @Location NVARCHAR(200);

    SELECT @PropertyNo    = PropertyNo,
           @Description   = Description,
           @SerialNo      = SerialNo,
           @PropertyOwner = PropertyOwner,
           @EndUser       = EndUser,
           @Location      = Location
    FROM TsuPropertyDb.dbo.vw_PropertyLookup
    WHERE QrCode = @QrCode;

    IF @PropertyNo IS NULL
        THROW 50001, 'QR code not found in the property records.', 1;

    DECLARE @Now DATETIME2(0) = SYSUTCDATETIME();
    DECLARE @ItemId INT, @IsNewItem BIT = 0, @ScanId INT;

    BEGIN TRANSACTION;

        -- 3. find or create the item
        SELECT @ItemId = Id
        FROM dbo.Items WITH (UPDLOCK, HOLDLOCK)
        WHERE QrCode = @QrCode;

        IF @ItemId IS NULL
        BEGIN
            INSERT INTO dbo.Items (QrCode, PropertyNo, Description, SerialNo, PropertyOwner,
                                   EndUser, Location, Status, FirstFoundByUserId, FirstFoundAt, LastScannedAt)
            VALUES (@QrCode, @PropertyNo, @Description, @SerialNo, @PropertyOwner,
                    @EndUser, @Location, N'Found', @UserId, @Now, @Now);

            SET @ItemId = SCOPE_IDENTITY();
            SET @IsNewItem = 1;
        END
        ELSE
        BEGIN
            UPDATE dbo.Items
            SET PropertyNo    = @PropertyNo,
                Description   = @Description,
                SerialNo      = @SerialNo,
                PropertyOwner = @PropertyOwner,
                EndUser       = @EndUser,
                Location      = @Location,
                Status        = N'Found',
                LastScannedAt = @Now
            WHERE Id = @ItemId;
        END

        -- 4. always record the scan
        INSERT INTO dbo.Scans (UserId, ItemId, ScannedAt, Latitude, Longitude, DeviceInfo, IsFirstFind)
        VALUES (@UserId, @ItemId, @Now, @Latitude, @Longitude, @DeviceInfo, @IsNewItem);

        SET @ScanId = SCOPE_IDENTITY();

    COMMIT TRANSACTION;

    -- 5. reply
    SELECT @ScanId AS ScanId, @IsNewItem AS IsNewItem, c.*
    FROM dbo.vw_CentralLog c
    WHERE c.ItemId = @ItemId;
END
GO

/* ---------------------------------------------------------------------
   usp_GetMyScanHistory  -  the My Scan History screen.
       EXEC dbo.usp_GetMyScanHistory @UserId = 1;
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_GetMyScanHistory
    @UserId INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.vw_ScanHistory
    WHERE UserId = @UserId
    ORDER BY ScannedAt DESC, ScanId DESC;
END
GO

PRINT 'Scan procedures created. Now run 03_seed_test_users.sql';
GO
