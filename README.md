# <img src="assets/images/logo.png" alt="t-pay logo" width="38" align="center" /> &nbsp;t-pay

A local-first Flutter pre-payment tracking layer for UPI transactions. `t-pay` captures payment intent (amount, category, payee, optional note) in an on-device SQLite ledger **before** dispatching a pre-filled `upi://pay` deep link or Android package intent to Google Pay or any installed UPI PSP—eliminating authentication latency while keeping spend analytics strictly private on-device.

---

## System Architecture & Execution Flow

```mermaid
flowchart TD
    A["User Opens t-pay (Zero Auth)"] --> B["PayScreen: Amount + Category + Payee"]
    B --> C{"Payee Input Mode"}
    C -- "Scan QR" --> D["QrScannerScreen (ML Kit / Manual Desktop Parser)"]
    C -- "Recent Payee / Manual" --> E["UpiService.isValidVpa() + sanitizeText()"]
    D --> F["UpiService.parseQrPayload()"]
    F --> E
    E --> G["TPayController.recordAndPay()"]
    G --> H[("SQLite (t_pay.db)<br/>status = 'initiated'<br/>category snapshot saved")]
    H --> I{"Target Platform"}
    I -- "Android (GPay)" --> J["AndroidIntent<br/>com.google.android.apps.nbu.paisa.user"]
    I -- "Android Fallback / iOS" --> K["url_launcher<br/>upi://pay or tez://upi/pay"]
    J --> L["External UPI App (User Enters PIN)"]
    K --> L
    L --> M["Optional Post-Pay Status Update<br/>(Paid / Failed)"]
    M --> H
    H --> N["DashboardScreen<br/>1D / 1W / 1M / All Slicers"]
    N --> O["CategoryDonutChart + SpendTrendChart"]
    N --> P["Danger Zone -> SlideToConfirm (>= 90% Drag) -> wipeAllData()"]
```

---

## Tech Stack & Design Decisions

| Layer | Technology | Implementation Details |
| :--- | :--- | :--- |
| **UI Framework** | Flutter (Material 3, Dart `^3.12.1`) | Monochrome `#050507` obsidian canvas with `BackdropFilter` glassmorphic cards (`GlassSurface`) and dual-shadow neumorphic controls (`NeoSurface`). Color is constrained to category badges, status tags, and data visualizations. |
| **State Management** | `ChangeNotifier` (`TPayController`) | Single reactive controller coordinating DB queries, slicer aggregations, category selection, and UPI dispatch without external boilerplate. |
| **Local Persistence** | `sqflite` / `sqflite_common_ffi` | Embedded SQLite (`t_pay.db`) on Android/iOS (`sqflite`) and Windows/Linux (`sqflite_common_ffi`, stored under `%LOCALAPPDATA%\t-pay\t_pay.db`). Zero network calls or auth tokens. |
| **UPI & QR Engine** | `android_intent_plus`, `url_launcher`, `mobile_scanner` | Parses NPCI `upi://pay` / `tez://upi/pay` QR payloads, builds compliant `upi://pay` URIs with `am` formatted to 2 decimals, and launches Google Pay directly on Android with chooser fallback. |
| **Data Visualization** | `fl_chart`, `intl` | Interactive touch-enabled category donut chart, time-bucketed spend bar chart, and `en_IN` (`₹`) currency formatting. |
| **CI / Delivery** | GitHub Actions (`release-apk.yml`) | Runs `flutter analyze`, `flutter test`, and builds `t-pay.apk` on push to `main`, publishing to GitHub Releases. |

---

## Database Schema & Relational Invariants

SQLite runs with `PRAGMA foreign_keys = ON`. Deleting a category never corrupts historical analytics because each transaction snapshots `category_name` and `category_color_value` at write time.

| Table | Column | Type / Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| **`categories`** | `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Unique category identifier |
| | `name` | `TEXT NOT NULL UNIQUE COLLATE NOCASE` | Case-insensitive unique label (`Food`, `Needs`, `Gift`, `Misc`, custom) |
| | `icon_key` | `TEXT NOT NULL` | Constant icon map key (release tree-shaking safe) |
| | `color_value` | `INTEGER NOT NULL` | ARGB badge & chart slice color |
| | `is_default` | `INTEGER NOT NULL DEFAULT 0` | Starter category ordering flag |
| | `created_at` | `INTEGER NOT NULL` | Epoch milliseconds |
| **`transactions`** | `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Unique transaction identifier |
| | `amount` | `REAL NOT NULL` | Validated finite amount (`0 < amount <= 1000000`) |
| | `category_id` | `INTEGER NULL REFERENCES categories(id) ON DELETE SET NULL` | Nullable link preserving history after category deletion |
| | `category_name` | `TEXT NOT NULL` | Denormalized category label snapshot |
| | `category_color_value` | `INTEGER NOT NULL` | Denormalized category color snapshot |
| | `payee_vpa` | `TEXT NULL` | Validated UPI Virtual Payment Address |
| | `payee_name` | `TEXT NULL` | Sanitized merchant/recipient display name |
| | `note` | `TEXT NULL` | Optional payment note (max 50 chars) |
| | `upi_app` | `TEXT NOT NULL DEFAULT 'gpay'` | Target launcher (`gpay` or `chooser`) |
| | `status` | `TEXT NOT NULL DEFAULT 'initiated'` | `initiated`, `completed`, or `failed` |
| | `created_at` | `INTEGER NOT NULL` | Indexed (`DESC`) epoch milliseconds for slicer queries |

---

## Dashboard Aggregation & Time Slicers

Transactions with `status = 'failed'` are retained in the list (struck through) and excluded from `totalPaid`, `averagePaid`, `categoryBreakdowns`, and `trendBuckets`.

| Slicer | Window (`startDate`) | Trend Chart Buckets |
| :--- | :--- | :--- |
| **`1D`** | `now - 24 hours` | 6 four-hour intervals (`0-4h` … `20-24h`) |
| **`1W`** | `now - 7 days` | 7 daily buckets (`Mon` … `Sun`) |
| **`1M`** | `now - 30 days` | 5 six-day buckets (`D1-6` … `D25-30`) |
| **`All`** | Unbounded | Up to the 6 most recent active months (`MMM YY`) |

---

## Security & Data-Integrity Controls

| Surface | Control Implemented |
| :--- | :--- |
| **SQL Injection Prevention** | All `AppDatabase` queries use parameterized `?` `whereArgs` bindings; zero string interpolation of user inputs. |
| **VPA & URI Sanitization** | `UpiService` validates VPAs against `^[a-zA-Z0-9._-]{2,256}@[a-zA-Z0-9.-]{2,64}$`, rejects non-`upi`/`tez` schemes, strips ASCII control characters, bounds `mc` to 4 digits, and drops stale merchant `sign` parameters when constructing modified-amount URIs. |
| **Android Backup Hardening** | `android:allowBackup="false"` in `AndroidManifest.xml` prevents cloud/ADB extraction of the local SQLite database. |
| **Destructive Action Guard** | `wipeAllData()` requires opening the warning sheet (displaying exact transaction/category counts) and dragging `SlideToConfirm` to `>= 90%` track completion; early releases animate back to `0%`. |
| **Local-First Isolation** | Zero backend APIs, zero telemetry, zero credential storage. Multi-user deployment requires no shared database isolation because every device maintains its own SQLite file. |

---

## Platform Support Matrix

| Target | Persistence | QR Scanner | UPI App Dispatch |
| :--- | :--- | :--- | :--- |
| **Android** | `sqflite` (`t_pay.db`) | Live camera (`mobile_scanner`) | `AndroidIntent` (`com.google.android.apps.nbu.paisa.user`) + `upi://pay` fallback |
| **iOS** | `sqflite` (`t_pay.db`) | Live camera (`mobile_scanner`) | `tez://upi/pay` + `upi://pay` via `url_launcher` |
| **Windows Desktop** | `sqflite_common_ffi` (`%LOCALAPPDATA%\t-pay\t_pay.db`) | Manual QR payload / sample tester | Local logging only (UPI apps require mobile OS) |

---

## Installation

### For End Users (Android — No Setup Required)
1. Open the [**Latest Release**](https://github.com/tjiuce/t-pay/releases/latest) page on your Android phone.
2. Download **`t-pay.apk`**.
3. Open the downloaded file and tap **Install** (enable *Install unknown apps* if prompted).

### For Developers
```bash
git clone https://github.com/tjiuce/t-pay.git
cd t-pay
flutter pub get
flutter analyze
flutter test
```

Build targets:
```bash
flutter build apk --release      # Android APK -> build/app/outputs/flutter-apk/app-release.apk
flutter build windows --release  # Windows EXE -> build/windows/x64/runner/Release/t_pay.exe
```

---

## Project Structure

```text
lib/
├── main.dart                     # App entrypoint, desktop SQLite FFI setup, monochrome dark ThemeData
├── data/app_database.dart        # SQLite schema, parameterized CRUD, default category seeding
├── models/
│   ├── category_model.dart       # Category model, constant icon registry, badge color palette
│   ├── time_range.dart           # 1D / 1W / 1M / All slicer definitions
│   └── transaction_model.dart    # Transaction model, PaymentStatus enum, PayeeSummary
├── services/upi_service.dart     # QR parser, VPA/amount sanitization, UPI URI builder & launcher
├── state/tpay_controller.dart    # ChangeNotifier controller & chart/trend aggregations
├── screens/
│   ├── home_shell.dart           # Monochrome backdrop, frosted bottom NavigationBar, startup guard
│   ├── pay_screen.dart           # Amount, category chips, QR scan, payee & GPay launch CTA
│   └── dashboard_screen.dart     # Slicers, KPI card, charts, transaction list, Danger Zone
├── utils/currency_formatter.dart # en_IN ₹ formatting helper
└── widgets/
    ├── surface_styles.dart       # GlassSurface, NeoSurface, TPayBrandMark
    ├── category_chip_grid.dart   # Neumorphic category selector & edit/delete controls
    ├── add_category_sheet.dart   # Custom category creator modal
    ├── category_donut_chart.dart # Interactive fl_chart donut + breakdown bars
    ├── spend_trend_chart.dart    # Time-bucketed fl_chart bar chart
    ├── qr_scanner_screen.dart    # Camera QR scanner (mobile) & manual QR parser (desktop)
    └── slide_to_confirm.dart     # 90%-threshold drag-to-delete control
```
