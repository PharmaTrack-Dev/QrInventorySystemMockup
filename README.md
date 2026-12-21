# QR Inventory System (mockup)

Prototypes for the TSU QR inventory app.

- [`mock-qr-prototype/`](mock-qr-prototype/) – clickable Flutter mock: fake
  scanner, item card, Save / Mark as Found, My Scan History, Central Log.
  Run with `flutter run -d chrome`. All data is fake and kept in memory.
- [`pseudo-tsu-property-db/`](pseudo-tsu-property-db/) – fake TSU property
  database for SQL Server (SSMS scripts) and one test QR per item. The QR holds
  only a random unique code; the details are looked up in the database.
- [`qr-inventory-db/`](qr-inventory-db/) – our own database (Users, Items,
  Scans) where scanned items are saved as found, with a scan procedure that
  pulls details from the pseudo TSU database.
