# QrInventoryDb: our database (where scans are saved)

`TsuPropertyDb` (in [`../pseudo-tsu-property-db`](../pseudo-tsu-property-db)) says **what** each QR is.
`QrInventoryDb` is **ours**: it records which items were **found**, by whom, when and where.

```
QR "TSU-3SJDRPECB6"
   -> look it up in TsuPropertyDb        (source, read-only)
   -> save into QrInventoryDb
        Items  one row per item, created the first time anyone scans it (Status = Found)
        Scans  one row for EVERY scan: user, item, time, GPS, device
```

## Tables

| Table | Columns | Notes |
|---|---|---|
| `Users` | Id, FullName, Email (unique), PasswordHash, Role (Staff/Admin), IsActive, CreatedAt | PasswordHash stays empty until login is built |
| `Items` | Id, **QrCode** (unique), **PropertyNo** (unique), Description, SerialNo, PropertyOwner, EndUser, Location, Status, FirstFoundByUserId, FirstFoundAt, LastScannedAt | Details are a copy from the source, refreshed on every scan. SerialNo may be empty (chairs, tables) but is unique when present |
| `Scans` | Id, UserId, ItemId, ScannedAt, Latitude, Longitude, DeviceInfo, IsFirstFind | A user's history = their Scans |

Same design as the ER diagram and the sample backend, with two changes:

- **QrCode** added: it's what the sticker holds, so it's how we find the item.
- **PropertyNo** added, and **SerialNo** is now optional, because some property has no serial number.

Views and procedures:

- `usp_RecordScan`: the whole "scan" step: checks the user, looks up the code in
  `TsuPropertyDb`, creates or refreshes the item, adds the scan, returns the result with `IsNewItem`.
  Unknown code → error 50001, nothing saved.
- `usp_GetMyScanHistory @UserId`: My Scan History screen.
- `vw_CentralLog`: Central Log screen (every found item, first finder, scan count).
- `vw_ScanHistory`: every scan with its item and user.

Times are stored in UTC (`SYSUTCDATETIME()`); the app converts to Philippine time when showing them.

## Setting it up in SSMS

Set up `TsuPropertyDb` first (see its README), on the **same server**, e.g. `(localdb)\MSSQLLocalDB`.
Then open and Execute, in order:

1. `sql/01_create_schema.sql`: creates QrInventoryDb (re-running it **wipes all scans**)
2. `sql/02_scan_procedures.sql`
3. `sql/03_seed_test_users.sql`: two fake users, Id 1 (Staff) and Id 2 (Admin)
4. `sql/04_try_it.sql`: scans a few items, shows an unknown-code error on purpose,
   then shows history, the central log, and which items haven't been found yet

## How the API will use it

The ASP.NET backend's `POST /api/scans` can simply run `usp_RecordScan`, or do the same steps
with EF Core. Column names match the sample backend (`Id`, `UserId`, `ItemId`...), so its
entities only need `QrCode` and `PropertyNo` added and `SerialNo` made optional.

Since this script creates the tables, the backend should **not** also create them with
`dotnet ef database update`. Pick one; for a database you manage in SSMS, these scripts are simpler.
