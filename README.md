# 🚂 Ticket Manager Pro (PRAJA AGENCY)

> A production-ready, enterprise-grade Flutter SaaS application for IRCTC ticket agents to manage ticket bookings, customer accounts, and finances.

<div align="center">

[![Flutter Version](https://img.shields.io/badge/Flutter-%3E%3D%203.8.0-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart Version](https://img.shields.io/badge/Dart-%3E%3D%203.8.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Core%20%26%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

</div>

---

## 📖 Table of Contents

- [Core Features](#-core-features)
- [System Architecture](#-system-architecture)
- [Database Schema](#-database-schema)
- [Getting Started](#-getting-started)
- [Environment Configurations](#-environment-configurations)
- [Deployment & Build](#-deployment--build)
- [Testing](#-testing)
- [Folder Structure](#-folder-structure)
- [License](#-license)

---

## ✨ Core Features

### 📅 Ticket & PNR Management
- **Smart PNR Tracking**: Add, search, and monitor IRCTC passenger name records (PNRs).
- **Payment Lifecycle**: Categorize tickets by payment statuses (e.g., Pending, Paid) to prevent revenue leakage.
- **Exporting Options**: Generate reports and invoices directly in PDF or Excel sheets for tax and accounting audits.

### 👥 Customer Accounts & Ledger (Khata)
- **Unified Customer Hub**: Maintain customer directories with complete historical logs.
- **Dual-Entry Ledger**: Calculate outstanding debt, advances, and transaction histories in a secure Khata system.

### 💳 Wallet & Balance Tracking
- **Multi-Account Wallet**: Manage multiple IRCTC login IDs and their associated wallet balances.
- **Transaction Logs**: Record deposits, ticket deductions, and refunds automatically.

### 📊 Real-Time Financial Analytics
- **Live Profit Engine**: Dashboard visualization of total sales, total costs, net profit margins, and wallet balances.
- **Interactive Graphs**: FL Chart integration showing weekly/monthly revenue trends.

---

## 🛠️ System Architecture

Ticket Manager Pro utilizes a Clean Architecture variant combining the Service Locator pattern for dependency injection and ChangeNotifier Provider for reactive state management.

```mermaid
graph TD
    UI[Flutter UI Screens] -->|Listens & Dispatches| Prov[AppProvider & Controllers]
    Prov -->|Accesses| Services[Services Layer: Database, Firestore, Auth]
    Services -->|SQLite Local Storage| SQLite[(Local SQLite DB)]
    Services -->|Hive Key-Value Cache| Hive[(Local Hive Cache)]
    Services -->|Firestore Cloud Sync| Firebase[Firebase Firestore]
```

### Key Technical Specs:
* **State Management**: `flutter_riverpod` & `provider`
* **Local Persistence**: `sqflite` (relational structural data) & `hive` (fast key-value settings caching)
* **Cloud Sync**: `cloud_firestore` (real-time cross-device sync)
* **Design Guidelines**: OLED-optimized Dark Mode (#0D0D12 background) with haptic animations and shimmer loading skeletons.

---

## 🗄️ Database Schema

### SQLite Data Models
The application relies on SQLite to structure relational entities. Here is the structure of key tables:

| Table Name | Primary Key | Description |
| :--- | :--- | :--- |
| `customers` | `id` (TEXT) | Customer identity, phone, outstanding ledger balance. |
| `tickets` | `id` (TEXT) | PNR, travel date, boarding station, destination, transaction total, customer ID. |
| `wallet_transactions` | `id` (TEXT) | ID of the wallet used, transaction type, amount, timestamps. |
| `ledger_entries` | `id` (TEXT) | Ledger transaction history linking customers to ticket transactions. |

---

## 🚀 Getting Started

### Prerequisites
* Flutter SDK >= 3.8.0
* Dart SDK >= 3.8.0
* Java JDK (for Android) or Xcode (for iOS/macOS)

### Local Development Setup

1. **Clone the repository:**
   ```bash
   git clone https://github.com/itShubhamPrajapati/PRAJA-AGENCY.git
   cd PRAJA-AGENCY
   ```

2. **Fetch Dependencies:**
   ```bash
   flutter pub get
   ```

3. **Set Up Firebase:**
   Create a project in the Firebase Console, download your config files, and initialize using FlutterFire CLI:
   ```bash
   flutterfire configure
   ```

4. **Launch Local Server (Web):**
   ```bash
   flutter run -d web-server --web-hostname=localhost --web-port=8080
   ```

5. **Run on Emulator/Device:**
   ```bash
   flutter run
   ```

---

## ⚙️ Environment Configurations

Create a `.env` file in the root directory:

```env
API_KEY=your_production_api_key
FIREBASE_PROJECT_ID=praja-agency
```

---

## 📦 Deployment & Build

### Android (APK & App Bundle)
```bash
# Build a fat APK
flutter build apk --release

# Build an optimized Android App Bundle (AAB)
flutter build appbundle --release
```

### iOS (App Store)
```bash
# Build for App Store release
flutter build ios --release
```

### Web (Production Bundle)
```bash
# Compile to Web JS/CanvasKit
flutter build web --release
```

---

## 🧪 Testing

Execute test suites using:
```bash
# Run unit and widget tests
flutter test

# Run tests and generate coverage metrics
flutter test --coverage
```

---

## 📁 Folder Structure

The code follows standard Flutter Clean Architecture folder patterns:

```
lib/
├── controllers/       # Business logic controllers
├── models/            # Domain models (Ticket, Customer, Transaction, etc.)
├── providers/         # Global state providers (AppProvider)
├── screens/           # UI Screens (Dashboard, Tickets, Customers, Wallet, Settings)
├── services/          # Infrastructure Services (Database, Cloud Firestore, Logger)
├── utils/             # Styling, Themes, Design Tokens, Formatters
└── widgets/           # Global reusable UI components (Cards, Inputs, Alerts)
```

---

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
