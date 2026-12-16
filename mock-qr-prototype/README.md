# Mock QR Scanner (clickable prototype)

A **pretend** version of the TSU QR inventory app, built with Flutter, so we
can see the screens and flow before building the real thing.

- Tapping **SCAN** opens a fake camera view with a moving scan line.
- After ~2.5 seconds it "detects" a QR code. Really it picks a **random item
  from generated fake data**. No camera, no internet, no backend.
- The item card shows Property No, Description, Serial No, End User,
  Location and Property Owner. **Save / Mark as Found** records a scan.
- **My Scan History** shows only your scans. **Central Log** shows every scan
  by every (fake) user: who, when and where (fake GPS).
- All data lives in memory, so it resets when you restart the app.

All names, numbers and locations are placeholders. Nothing is real TSU data.

![screens](docs/screenshots/overview.png)

## Run it

You need the Flutter SDK (https://docs.flutter.dev/get-started/install).

```bash
cd mock-qr-prototype
flutter pub get
flutter run -d chrome      # opens in Chrome, no emulator needed
```

Also works on an Android phone with USB debugging: `flutter run`.

## Where things are

| File | What it does |
|---|---|
| `lib/main.dart` | App start, theme |
| `lib/models/property_item.dart` | The item + `toQrText()` / `fromQrText()` (same `Key=Value|...` format as the C# console prototype) |
| `lib/models/scan_record.dart` | One scan: user, item, time, GPS, device (the `Scans` table) |
| `lib/models/app_user.dart` | A user (the `Users` table) |
| `lib/data/fake_data.dart` | Generates 30 fake items and 4 fake users |
| `lib/data/mock_repository.dart` | In-memory "database". Method names match the real API endpoints |
| `lib/screens/home_screen.dart` | Home: stats, SCAN button, links |
| `lib/screens/scanner_screen.dart` | Fake camera with frame + animated scan line |
| `lib/screens/item_detail_screen.dart` | Item card + Save / Mark as Found |
| `lib/screens/history_screen.dart` | My Scan History |
| `lib/screens/central_log_screen.dart` | Central Log with search |
| `lib/widgets/scan_tile.dart` | One row in the two lists |

## Turning the mock into the real app (later)

1. **Camera:** replace the fake timer in `scanner_screen.dart` with a QR
   package such as `mobile_scanner`. Its detect callback gives you the QR
   text; pass it to `PropertyItem.fromQrText()` exactly like now.
2. **Backend:** replace `MockRepository` with a class that calls the
   ASP.NET API (`POST /api/scans`, `GET /api/scans/mine`, `GET /api/items`)
   using the `http` package. Screens don't need to change much because the
   method names already match.
3. **GPS:** use the `geolocator` package instead of `FakeData.fakeGps()`.
4. **Login:** replace `FakeData.currentUser` with the logged-in user.

## Notes

- `web/flutter_bootstrap.js` loads CanvasKit from the app's own folder
  instead of Google's CDN, so the web build works on locked-down networks.
- Newer Flutter versions (3.47+) show an info hint that
  `package:flutter/material.dart` is deprecated in favour of `material_ui`.
  It still works; we kept the classic import so older Flutter installs
  (like on lab PCs) can run it too.
