# t-pay

A lightweight, local-only Flutter pre-payment tracking layer for UPI payments (Google Pay / Any UPI app) with zero authentication.

## Features
- **Fast Pre-Payment Entry**: Enter amount, pick a category (`Food`, `Needs`, `Gift`, `Misc`, or custom categories via `+ Add`), scan a UPI QR code or pick a recent payee, and tap **Save & Pay** to log locally and open Google Pay / UPI with details pre-filled.
- **Custom Categories**: Add categories with custom icons and badge colors, or manage/delete categories while keeping historical transaction labels intact.
- **Analytics Dashboard**: Interactive category donut chart, spend trend bar chart, **Total Paid** summary, and time slicers (`1D`, `1W`, `1M`, `All`).
- **Accidental-Delete Protection**: Wiping local data requires opening the confirmation sheet and dragging the **Slide right to delete all data** slider across the full track.
- **Monochrome Dark UI**: Black-and-white dark interface with color accents reserved for category badges, status indicators, and charts.

## Tech Stack
- **Framework**: Flutter (Material 3)
- **Local Database**: SQLite (`sqflite` on Android/iOS, `sqflite_common_ffi` on Windows/Linux & tests)
- **Charts**: `fl_chart`
- **UPI & QR**: `mobile_scanner`, `android_intent_plus`, `url_launcher`

## Running & Building

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows        # Desktop preview
flutter build apk --release   # Android APK (requires Android SDK)
```
