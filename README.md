# 🧺 GreenWashCo — Vendor Management App

[![Flutter Version](https://img.shields.io/badge/Flutter-3.10%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart Version](https://img.shields.io/badge/Dart-3.0%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![State Management](https://img.shields.io/badge/State_Management-Riverpod-00BCD4)](https://riverpod.dev)
[![Networking](https://img.shields.io/badge/Networking-Dio_%26_Socket.io-orange)](https://pub.dev/packages/dio)
[![License](https://img.shields.io/badge/License-Proprietary-red)](#)

**GreenWashCo Vendor App** is an enterprise-grade, real-time mobile application engineered for laundry, dry cleaning, and garment care businesses. It empowers vendors, facility managers, and hub supervisors to manage the complete lifecycle of customer orders—from pickup scheduling and barcode garment tagging to multi-stage laundry processing, capacity thresholding, delivery fleet tracking, and automated invoicing.

---

## 🌟 Key Features

### 👕 Garment Tagging & Workflow Processing Board
- **Live Processing Board:** Interactive stage tracker for garments (`Received` ➔ `Washing` ➔ `Drying` ➔ `Ironing / Steaming` ➔ `Quality Check` ➔ `Packed` ➔ `Dispatched`).
- **Garment Scanner:** High-speed barcode/QR scanner integration for individual clothing items and wash bundles.
- **Bag Tracker:** Physical garment bag assignment and custody tracking to prevent loss or mix-ups.

### ⚙️ Plant Capacity & Service Configuration
- **Dynamic Capacity Manager:** Monitor live wash load (kg/day), washer/dryer machine availability, and bottleneck prevention.
- **Custom Service & Garment Pricing:** Manage pricing models across service tiers (Wash & Fold, Premium Dry Clean, Steam Ironing, Express Delivery, Heavy Bedding).

### 🚚 Logistics & Fleet Dispatch
- **Rider Management:** Live assignment of pickup and delivery tasks to field riders.
- **Real-Time GPS Tracking:** Bi-directional live location tracking via WebSockets and Google Maps integration.
- **Background Tracking:** Powered by `flutter_foreground_task` ensuring persistent location telemetry even when the device is locked.

### 📊 Business Analytics, Invoicing & CRM
- **Interactive Dashboards:** Visual metrics for daily revenue, pending orders, and processing throughput using `fl_chart`.
- **Thermal & PDF Invoicing:** Instant on-device PDF generation and wireless receipt printing via `pdf` and `printing`.
- **Customer CRM:** Unified customer history, order frequency, delivery instructions, and review management.

### 🔔 Real-Time Alerts & Security
- **FCM Push Notifications:** Custom background isolate handlers with high-importance sound channels for incoming orders and urgent updates.
- **Secure Token Storage:** Sensitive credentials stored using encrypted hardware keystore (`flutter_secure_storage`).

---

## 🏗️ Architecture & Tech Stack

```
lib/
├── core/
│   ├── api/             # API endpoints and contract definitions
│   ├── constants/       # App-wide colors, strings, typography
│   ├── network/         # Dio HTTP client, JWT interceptors, logging
│   ├── notifications/   # FCM background handler & local notification channels
│   ├── socket/          # Socket.io live connection manager
│   ├── storage/         # Secure storage & SharedPreferences wrappers
│   ├── theme/           # Material 3 light & dark design systems
│   └── widgets/         # Reusable UI components & loaders
├── src/
│   └── features/
│       ├── auth/                 # Vendor login, phone OTP & onboarding
│       ├── capacity_manager/     # Wash load & daily machine capacity
│       ├── customers/            # Customer CRM & order profiles
│       ├── dashboard/            # Executive KPI & status view
│       ├── garment_bag_tracker/  # Bag barcode tracking
│       ├── garment_scanner/      # Camera tag/QR scanner
│       ├── notifications/        # Notification inbox
│       ├── orders/               # Order lifecycle & itemized manifests
│       ├── processing_board/     # Kanban garment processing board
│       ├── profile/              # Store info, working hours, business settings
│       ├── reviews/              # Customer ratings & feedback
│       ├── riders/               # Fleet tracking & Google Maps navigation
│       ├── sales/                # Revenue graphs & transaction reports
│       └── services/             # Dynamic catalog & garment pricing
└── main.dart                     # App bootstrap & isolate configuration
```

### Core Technologies
- **UI Framework:** [Flutter](https://flutter.dev) (Dart 3.x)
- **State Management:** [Riverpod](https://riverpod.dev) (`flutter_riverpod` + `StateNotifier`)
- **Networking:** [Dio](https://pub.dev/packages/dio) with custom interceptors & [Socket.io Client](https://pub.dev/packages/socket_io_client)
- **Maps & Navigation:** [Google Maps Flutter](https://pub.dev/packages/google_maps_flutter) & [Geolocator](https://pub.dev/packages/geolocator)
- **Background Processing:** [flutter_foreground_task](https://pub.dev/packages/flutter_foreground_task)
- **Cloud & Messaging:** Firebase Core, Firebase Auth, Firebase Cloud Messaging (FCM)
- **Document & Print Generation:** [pdf](https://pub.dev/packages/pdf) & [printing](https://pub.dev/packages/printing)

---

## 🚀 Getting Started

### Prerequisites
- **Flutter SDK:** `>= 3.10.1` ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Dart SDK:** `>= 3.0.0`
- **Android Studio** / **Xcode** for mobile deployment
- **Google Maps API Key** (configured for Android & iOS)

### Installation

1. **Clone the Repository:**
   ```bash
   git clone https://github.com/your-org/greenwashco-vendor-app.git
   cd greenwashco-vendor-app
   ```

2. **Install Dependencies:**
   ```bash
   flutter pub get
   ```

3. **Configure Environment Variables:**
   Copy the `.env.example` file and configure your backend endpoints and credentials:
   ```bash
   cp .env.example .env
   ```
   Edit `.env`:
   ```env
   API_BASE_URL=https://api.greenwashco.com/api
   SOCKET_BASE_URL=https://api.greenwashco.com
   RAZORPAY_KEY_ID=your_razorpay_key
   ```

4. **Launch Application:**
   ```bash
   flutter run
   ```

---

## 📦 Production Builds

### Android Release APK:
```bash
flutter build apk --release
```

### Android App Bundle (Play Store):
```bash
flutter build appbundle --release
```

### iOS Release (Xcode):
```bash
flutter build ipa --release
```

---

## 🛡️ License & Contact
Proprietary & Confidential. Designed and developed for **GreenWashCo Ecosystem**.
