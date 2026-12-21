# Pseudo TSU property database + test QR codes

A stand-in for the university's property records, so the app and our API can be built
and tested before we get the real TSU source. **Everything here is fake data.**

```
pseudo-tsu-property-db/
  data/fake_properties.csv     the 20 fake items (edit this to add more)
  sql/01_create_schema.sql     creates the TsuPropertyDb database: tables, view, lookup procedure
  sql/02_seed_fake_data.sql    inserts the fake items (generated from the CSV)
  qr-codes/PN-xxxx-xxxx.png    one QR per item
  qr-codes/qr-sheet.pdf        printable labels, 12 per A4 page
  tools/generate.py            rebuilds the seed SQL + QRs from the CSV
```

## The idea

```
 QR sticker            Flutter app            our ASP.NET API                  
 "TSU-3SJDRPECB6" ---> reads the text  --->   GET /api/properties/TSU-3SJDRPECB6
                                                 |  1. look it up in TsuPropertyDb   (pseudo TSU source, read-only)
                                                 |  2. save it into QrInventoryDb    (our database: Items + Scans)
                                                 v
                                          shows Property No, Description, Serial No,
                                          Property Owner, End-User, Location
```

**The QR holds only a unique code**, like `TSU-3SJDRPECB6`, not the item details. Why:

- Details change (end-user moves, item transferred to another room). With only an ID in
  the QR, the sticker never needs reprinting: you update the database instead.
- Smaller QR, scans faster and from further away.
- Nobody can make a fake sticker with made-up details: an unknown code just returns nothing.
- The code is random (not `0001`, `0002`), so someone can't guess other items' codes.

It works like a lookup key, not a password: it's printed on the item, so anyone can read
it. Real protection comes from the API requiring a login (the JWT step planned for later).

## Tables

| Table | What it holds |
|---|---|
| `Offices` | Property owner: college or office (CCS, Registrar, Library...) |
| `EndUsers` | Accountable employee, their position, and their office |
| `Locations` | Building + room |
| `Properties` | One row per item: `QrCode` (unique), `PropertyNo` (unique), Description, `SerialNo` (unique when present, empty for tables/chairs), owner, end-user, location, date acquired, unit cost, condition |

Plus:

- `vw_PropertyLookup`: joins everything into the flat shape the app shows.
- `usp_GetPropertyByQr`: the "pseudo API". `EXEC dbo.usp_GetPropertyByQr 'TSU-3SJDRPECB6';`
  returns one row, or nothing for an unknown code. Ignores extra spaces and lowercase.

## Setting it up in SSMS (free, on Windows)

Use **SQL Server Express LocalDB**, the same free engine the sample backend uses. It runs
only when something connects to it, uses Windows login (no password to store on the
shared PC), and you manage it with SSMS like any SQL Server.

1. If you don't have it: install **SQL Server 2022 Express** (choose *Download Media* →
   *LocalDB*), or Visual Studio's *ASP.NET and web development* workload, which includes it.
2. Open SSMS → Connect → Server name: `(localdb)\MSSQLLocalDB` → Authentication:
   *Windows Authentication* → Connect.
   (If you installed full Express instead, the server name is `.\SQLEXPRESS`.)
3. *File → Open → File* → `sql/01_create_schema.sql` → **Execute** (F5).
4. Open `sql/02_seed_fake_data.sql` → **Execute**.
5. New Query, try:
   ```sql
   USE TsuPropertyDb;
   SELECT * FROM dbo.vw_PropertyLookup;
   EXEC dbo.usp_GetPropertyByQr 'TSU-3SJDRPECB6';
   ```

Both scripts are safe to re-run; the first one drops and recreates `TsuPropertyDb`.

Other temporary options if LocalDB is a problem:

- **SQL Server Express** (full instance): same scripts, server `.\SQLEXPRESS`. Use it if the
  API must be reached by other PCs, since LocalDB only accepts connections from the same PC.
- **SQL Server in Docker** (`mcr.microsoft.com/mssql/server:2022-latest`): if you have Docker.
  The scripts were tested on this.
- **Azure SQL Database free offer**: a cloud database reachable from anywhere, for when
  the phone needs to test without your PC. Needs an Azure account and a password, which
  must stay in `dotnet user-secrets`, never in the repo.

## Testing QR scanning

- Open `qr-codes/qr-sheet.pdf` on the PC screen and scan it with your phone's camera:
  it should show text like `TSU-3SJDRPECB6`.
- Or print it, cut out the labels and stick them on things to rehearse a real walk-around.

## Adding or changing fake items

1. Add a row to `data/fake_properties.csv` and leave `qr_code` empty.
2. Run:
   ```bash
   pip install "qrcode[pil]" reportlab
   python tools/generate.py
   ```
   New rows get a new random code (written back into the CSV so it never changes),
   and the seed SQL, PNGs and PDF are rebuilt.
3. Re-run both SQL scripts in SSMS.

Don't put real TSU data in this CSV: the repo is for fake data only.
