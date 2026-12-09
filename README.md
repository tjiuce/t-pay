# <img src="assets/images/logo.png" alt="t-pay logo" width="38" align="center" /> &nbsp;t-pay

A local-first Flutter pre-payment tracker for UPI payments. `t-pay` records your amount, category, and payee inside an on-device SQLite database before opening Google Pay or another installed UPI app with those details pre-filled. There is no login screen, no cloud backend, and no telemetry.

---

## How It Works

```mermaid
flowchart TD
    A["Open t-pay (No Login)"] --> B["PayScreen: Amount + Category + Payee"]
    B --> C{"How Payee Is Added"}
    C -- "Scan QR" --> D["QrScannerScreen (Camera / Mobile)"]
    C -- "Upload QR" --> E["Gallery Picker + ML Kit QR Decode"]
    C -- "Manual / Recent Payee" --> F["UpiService.isValidVpa() + sanitizeText()"]
    D --> G["UpiService.parseQrPayload()"]
    E --> G
    G --> F
    F --> H["TPayController.recordAndPay()"]
    H --> I[("SQLite (t_pay.db)<br/>status = 'initiated'<br/>category snapshot saved")]
    I --> J{"Target Platform"}
    J -- "Android (GPay)" --> K["AndroidIntent<br/>com.google.android.apps.nbu.paisa.user"]
    J -- "Android Fallback / iOS" --> L["url_launcher<br/>upi://pay or tez://upi/pay"]
    K --> M["External UPI App (User Enters PIN)"]
    L --> M
    M --> N["Optional Post-Pay Status Update<br/>(Paid / Failed)"]
    N --> I
    I --> O["DashboardScreen<br/>1D / 1W / 1M / All Slicers"]
    O --> P["CategoryDonutChart + SpendTrendChart"]
    O --> Q["Danger Zone: SlideToConfirm (>= 90% Drag) -> wipeAllData()"]
```

---

## Architecture & Tech Stack

| Layer | Technology | Notes |
| :--- | :--- | :--- |
| **UI** | Flutter (Material 3, Dart `^3.12.1`) | Pitch-black `#000000` background with frosted black-transparent glass containers (`GlassSurface`), soft-shadow controls (`NeoSurface`), white typography, and Plasma/Viridis accents on icons, badges, and charts. |
| **State** | `ChangeNotifier` (`TPayController`) | Keeps category selection, active time slicer, recent payees, and chart aggregations in sync with SQLite. |
| **Storage** | `sqflite` / `sqflite_common_ffi` | Embedded SQLite (`t_pay.db`) on Android/iOS (`sqflite`) and Windows/Linux (`sqflite_common_ffi` under `%LOCALAPPDATA%\t-pay\t_pay.db`). |
| **UPI & QR** | `android_intent_plus`, `url_launcher`, `mobile_scanner`, `image_picker` | Scans live camera QRs, decodes uploaded QR screenshots from gallery, builds raw-`@` `upi://pay` strings, and opens Google Pay or the system UPI chooser. |
| **Charts** | `fl_chart`, `intl` | Touch-interactive category donut chart, time-bucketed spend bar chart, and `en_IN` (`₹`) formatting. |
| **CI** | GitHub Actions (`release-apk.yml`) | Runs `flutter analyze`, `flutter test`, and builds `t-pay.apk` on push to `main`, publishing to GitHub Releases. |

---

## Database Schema

SQLite runs with `PRAGMA foreign_keys = ON`. Each transaction saves a snapshot of `category_name` and `category_color_value` so deleting a category does not break historical charts or entries.

| Table | Column | Type / Constraint | Purpose |
| :--- | :--- | :--- | :--- |
| **`categories`** | `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Primary key |
| | `name` | `TEXT NOT NULL UNIQUE COLLATE NOCASE` | Unique category name (`Food`, `Needs`, `Gift`, `Misc`, or custom) |
| | `icon_key` | `TEXT NOT NULL` | Key into a fixed Material `IconData` map (safe for icon tree-shaking) |
| | `color_value` | `INTEGER NOT NULL` | ARGB color for badges and chart slices |
| | `is_default` | `INTEGER NOT NULL DEFAULT 0` | Keeps starter categories ordered first |
| | `created_at` | `INTEGER NOT NULL` | Creation timestamp (epoch ms) |
| **`transactions`** | `id` | `INTEGER PRIMARY KEY AUTOINCREMENT` | Primary key |
| | `amount` | `REAL NOT NULL` | Validated amount (`0 < amount <= 1000000`) |
| | `category_id` | `INTEGER NULL REFERENCES categories(id) ON DELETE SET NULL` | Nullable FK so category deletion keeps history intact |
| | `category_name` | `TEXT NOT NULL` | Category label snapshot at payment time |
| | `category_color_value` | `INTEGER NOT NULL` | Category color snapshot at payment time |
| | `payee_vpa` | `TEXT NULL` | Validated UPI ID |
| | `payee_name` | `TEXT NULL` | Sanitized merchant or recipient name |
| | `note` | `TEXT NULL` | Optional short note (max 50 chars) |
| | `upi_app` | `TEXT NOT NULL DEFAULT 'gpay'` | Selected launcher (`gpay` or `chooser`) |
| | `status` | `TEXT NOT NULL DEFAULT 'initiated'` | `initiated`, `completed`, or `failed` |
| | `created_at` | `INTEGER NOT NULL` | Indexed (`DESC`) epoch ms for slicer filtering |

---

## Dashboard Slicers

Entries marked `failed` stay visible in the transaction list with strikethrough styling and are excluded from `totalPaid`, `averagePaid`, `categoryBreakdowns`, and `trendBuckets`.

| Slicer | Window (`startDate`) | Trend Chart Buckets |
| :--- | :--- | :--- |
| **`1D`** | `now - 24 hours` | 6 four-hour buckets (`0-4h` to `20-24h`) |
| **`1W`** | `now - 7 days` | 7 daily buckets (`Mon` to `Sun`) |
| **`1M`** | `now - 30 days` | 5 six-day buckets (`D1-6` to `D25-30`) |
| **`All`** | No lower bound | Up to the 6 most recent active months (`MMM YY`) |

---

## Security & Reliability Details

| Area | What Is Implemented |
| :--- | :--- |
| **UPI URI Encoding** | Builds the query string manually in `UpiService.buildPaymentUriString()` so `@` in `pa` stays unencoded (`shop@okicici`, not `%40`) and spaces encode as `%20` instead of `+`. |
| **Amount Pre-Fill Toggle** | Some UPI apps (including GPay) reject or flag `upi://pay` links carrying `am` for personal P2P IDs from third-party apps. A toggle lets users log the amount in `t-pay` and enter it inside the UPI app if needed. |
| **SQL Safety** | All `AppDatabase` reads and writes use parameterized `?` `whereArgs` bindings. |
| **Input Validation** | `UpiService` checks VPAs against `^[a-zA-Z0-9._-]{2,256}@[a-zA-Z0-9.-]{2,64}$`, rejects non-`upi`/`tez` schemes, strips ASCII control chars, restricts `mc` to 4 digits, and drops stale `sign` params when the user supplies an amount. |
| **Android Backup Disabled** | `android:allowBackup="false"` in `AndroidManifest.xml` prevents ADB or cloud backups from pulling `t_pay.db`. |
| **Accidental-Delete Guard** | `wipeAllData()` requires opening the confirmation sheet (showing exact row counts) and dragging `SlideToConfirm` to `>= 90%` width; releasing early animates back to `0%`. |

---

## Platform Support

| Target | Database | QR Input | UPI Launch |
| :--- | :--- | :--- | :--- |
| **Android** | `sqflite` (`t_pay.db`) | Live camera + gallery image (`mobile_scanner`, `image_picker`) | `AndroidIntent` (`com.google.android.apps.nbu.paisa.user`) + `upi://pay` fallback |
| **iOS** | `sqflite` (`t_pay.db`) | Live camera + gallery image | `tez://upi/pay` + `upi://pay` via `url_launcher` |
| **Windows Desktop** | `sqflite_common_ffi` (`%LOCALAPPDATA%\t-pay\t_pay.db`) | Manual QR string / sample QR | Local logging only |

---

## Installation

### Android (Direct APK)
1. Open the [Latest Release](https://github.com/tjiuce/t-pay/releases/latest) page on your phone.
2. Download `t-pay.apk`.
3. Open the file and tap **Install** (allow *Install unknown apps* if Android asks).

### Developer Setup
```bash
git clone https://github.com/tjiuce/t-pay.git
cd t-pay
flutter pub get
flutter analyze
flutter test
```

Build commands:
```bash
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
flutter build windows --release  # build/windows/x64/runner/Release/t_pay.exe
```

---

## File Layout

```text
lib/
├── main.dart                     # Entrypoint, Windows SQLite FFI setup, dark theme
├── data/app_database.dart        # SQLite schema, parameterized CRUD, starter categories
├── models/
│   ├── category_model.dart       # Category model, constant icon map, Plasma/Viridis palette
│   ├── time_range.dart           # 1D / 1W / 1M / All slicer windows
│   └── transaction_model.dart    # Transaction model, PaymentStatus, PayeeSummary
├── services/upi_service.dart     # QR parser, VPA/amount validation, UPI string builder & launcher
├── state/tpay_controller.dart    # App state and dashboard aggregations
├── screens/
│   ├── home_shell.dart           # Backdrop, frosted bottom NavigationBar, loading/error states
│   ├── pay_screen.dart           # Amount, horizontal categories, Scan/Upload QR, Pay CTA
│   └── dashboard_screen.dart     # Slicers, KPI card, charts, transaction list, Danger Zone
├── utils/currency_formatter.dart # en_IN ₹ formatting
└── widgets/
    ├── surface_styles.dart       # GlassSurface, NeoSurface, TPayBrandMark
    ├── category_chip_grid.dart   # Horizontal scrollable category strip
    ├── add_category_sheet.dart   # Add category bottom sheet
    ├── category_donut_chart.dart # Donut chart and category breakdown bars
    ├── spend_trend_chart.dart    # Viridis spend trend bar chart
    ├── qr_scanner_screen.dart    # Camera QR scanner, gallery QR decoder, desktop QR input
    └── slide_to_confirm.dart     # 90% threshold drag-to-delete slider
```
