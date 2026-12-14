# StokFlow – Inventory Management (Flutter)

Implements PRD StokFlow v1.0: Dashboard, Item List (CRUD, real-time search, category/location filter),
Stock In, Stock Out, Move Stock, Adjust Stock, Stock History (filters + detail), SQLite (`stokflow.db`).

## Run
Requires Flutter 3.35+ (Dart 3.5+).
```bash
flutter create --platforms=android stokflow     # generates android/ etc.
# copy this archive's lib/ and pubspec.yaml over the generated project
cd stokflow && flutter pub get && flutter run
flutter build apk --release                     # APK deliverable
```

## Structure (PRD 7.4)
- `database/` SQLite schema + seed (categories, locations)
- `models/`, `repositories/`, `services/stock_service.dart` (all stock rules), `providers/stock_provider.dart`
- `pages/` 5 nav screens (Dashboard, Items, Stock In, Stock Out, History) + Move Stock / Adjust Stock (opened from Dashboard shortcuts)
- `widgets/` DashboardCard, ItemCard, StockStatusBadge, HistoryTile

## How the rules are enforced
- Positive qty, no negative stock, source != destination: validated in the form **and** in `StockService`.
- Balance update + transaction record run in ONE `db.transaction` -> rollback on any failure (NFR-07, TC-16).
- Items with history cannot be deleted. SKU is unique (checked + DB UNIQUE).
- Adjust: difference = physical - system; stores system, physical, difference, reason.
- Bonus included: dark mode (follows system), real-time search, Provider.

## Test cases (PRD 9.1) – quick manual script
1. Items > Add Item (SKU-001, min 5). Add same SKU again -> rejected (TC-03).
2. Stock In 20 to Main Warehouse. Stock Out 30 -> rejected (TC-07). Stock Out -3 -> rejected (TC-11).
3. Dashboard > Move Stock 8 to Rack A1 (same location rejected, TC-09); check totals unchanged (TC-08).
4. Dashboard > Adjust Stock, physical 3 -> diff shown, low-stock alert appears (TC-10, TC-14).
5. History: filter by type/item/date, tap for detail (TC-12). Restart app -> data persists (TC-15).

## Tampilan (Desain Gelap)

UI memakai desain "StokFlow Gelap": tema gelap dengan aksen oranye, header + navigasi bawah
(Dashboard · Barang · Catat · Riwayat · Lainnya), dashboard dengan grafik Pergerakan Stok
(7/14/30 hari) dan donut Kondisi Stok, serta daftar/form bergaya panel.

- Token warna & tema: `lib/theme.dart`
- Komponen bersama (Panel, Metric, ItemTile, HistoryTile, dll.): `lib/widgets/widgets.dart`
- Grafik: `lib/widgets/charts.dart`
- Navigasi & header halaman: `lib/pages/home_shell.dart`
- Logika bisnis, database, repository, dan service **tidak berubah** (hanya ditambah query
  `dailyFlow` untuk grafik).
