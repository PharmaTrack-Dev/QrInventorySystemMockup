/* =====================================================================
   04_try_it.sql  -  walk through the whole flow in SSMS.
   Needs TsuPropertyDb (pseudo-tsu-property-db) on the same server.
   Run it all (F5) or one block at a time. Step 4 shows a red error on
   purpose; the GO lines let the rest still run.
   ===================================================================== */

USE QrInventoryDb;
GO

-- 1. First scan of an item: IsNewItem = 1, FirstFoundBy = Test User
EXEC dbo.usp_RecordScan @QrCode = 'TSU-3SJDRPECB6', @UserId = 1,
     @Latitude = 15.636500, @Longitude = 120.414700, @DeviceInfo = N'Android test phone';
GO

-- 2. Same item scanned again by the admin: IsNewItem = 0, ScanCount = 2
EXEC dbo.usp_RecordScan @QrCode = 'tsu-3sjdrpecb6', @UserId = 2;
GO

-- 3. An item with no serial number (steel filing cabinet)
EXEC dbo.usp_RecordScan @QrCode = 'TSU-P5QJ80ZANW', @UserId = 1;
GO

-- 4. Unknown QR: error 50001, nothing is saved
EXEC dbo.usp_RecordScan @QrCode = 'TSU-NOTREAL000', @UserId = 1;
GO

-- 5. Screens
EXEC dbo.usp_GetMyScanHistory @UserId = 1;                 -- My Scan History
SELECT * FROM dbo.vw_CentralLog ORDER BY FirstFoundAt DESC; -- Central Log
GO

-- 6. Which property items have NOT been found yet?
SELECT p.QrCode, p.PropertyNo, p.Description, p.Location
FROM TsuPropertyDb.dbo.vw_PropertyLookup p
WHERE NOT EXISTS (SELECT 1 FROM dbo.Items i WHERE i.QrCode = p.QrCode)
ORDER BY p.PropertyNo;
GO
