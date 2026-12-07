# 🏭 FactoryOne — Industrial Enterprise Management Suite

> A modern, robust, role-based Sales & Inventory Management mobile application built with **Flutter**, **GetX**, and **Dio**. FactoryOne empowers enterprise teams—from field sales officers and warehouse staff to managers and administrators—with real-time stock visibility, order processing, collection tracking, inter-warehouse transfers, approval workflows, and system audit logging.

---

## 🌟 Key Features & Capabilities

### 🔐 1. Authentication & Role-Based Access Control (RBAC)
- **JWT-Based Authentication**: Secure login and register workflows backed by `flutter_secure_storage`.
- **Automatic 401 Session Handling**: Instant token cleanup and automatic redirect to login upon session expiration or token invalidation.
- **Server Cold-Start Handling (`server_wakeup.dart`)**: Background ping/health-check mechanism with status indicators during backend spin-up (e.g., Render free tier).
- **Demo Account Shortcuts**: Local quick-login options controlled securely via `demo.env.json` (`DEMO_PASSWORD`).

![Login & Authentication Screen](./assets/Images/login_signup_screen.webp)

---

### 📊 2. Executive & Role-Specific Dashboards
- **Tailored Dashboards**: Displays modules and KPI cards customized specifically for the logged-in user's role.
- **Interactive Analytics**: Powered by `fl_chart` for visual KPI representations.
- **Real-Time KPI Cards**:
  - Total Outstanding Balance vs. Officer Collectable Amount.
  - Low Stock Alerts & Inventory Threshold Warnings.
  - Sales & Collection Summaries with date range filtering.

![Role-Based Dashboard Screen](assets/Images/dashboard_screen.png)

---

### 👥 3. Customer & Credit Management
- **Customer Directory**: Track total outstanding balance, available credit limit, and status.
- **Dues Breakdown**: Clear distinction between an individual sales officer's collectable dues vs. company-wide total dues.
- **Customer Ledger**: View complete financial transaction history per customer.
- **Quick Order Creation**: One-tap shortcut to launch sales order creation pre-filled with customer details.

![Customer Management Screen Placeholder](./assets/Images/customer_management_screen.webp)

---

### 🛒 4. Sales Orders & Order Fulfillment
- **Multi-Item Order Creation**: Select products with live warehouse availability checks.
- **Financial Precision**: Built with the `decimal` package to avoid floating-point inaccuracies, with formatted Bangladeshi Taka (`৳ 2,600,000.00`).
- **Order Lifecycle**: `Draft` ➔ `Confirmed` ➔ `Cancelled`.
- **Instant Payment Processing**: Confirm orders with optional immediate payment recording.

![Sales Orders & Ledger Screen](./assets/Images/sales_orders_screen.webp)

---

### 💰 5. Collections & Payment Ledger
- **Single & Multi-Order Payments**: Collect payments for specific orders or process batch payments across multiple open orders.
- **Payment Safety & Idempotency**: Built-in retry safety with unique `request_id` generation to prevent duplicate payment submissions.
- **Sheet Locking**: Non-closable bottom sheets during submission to safeguard financial transactions.
- **Payment Methods**: Support for Cash, Cheque, Bank Transfer, and bKash, with transaction reference logging.

![Collections & Receipts Screen Placeholder](./assets/Images/collections_screen.webp)

---

### 📦 6. Stock Balances & Real-Time Availability
- **Multi-Warehouse Support**: View stock inventory across multiple warehouses.
- **Real-Time Availability Lookup**: Check item stock availability prior to placing orders.
- **Stock Movement History**: Detailed logs for `IN`, `OUT`, `ADJUSTMENT`, and `TRANSFER` operations.
- **Stock Receiving & Adjustments**: Receive fresh stock into warehouses or adjust stock quantities with mandatory reason codes and shortage alerts.

![Stock Balances & Availability Screen Placeholder](./assets/Images/stock_balances_screen.webp)

---

### 🚚 7. Inter-Warehouse Stock Transfers
- **Transfer Requests**: Request inventory movements between source and destination warehouses.
- **Multi-State Workflow**: `Pending` ➔ `Approved` / `Rejected` ➔ `In-Transit` ➔ `Received` / `Cancelled`.
- **Permission-Gated Approvals**: Managers and admins can approve or reject transfer requests directly.

![Inventory Transfers Screen Placeholder](./assets/Images/inventory_transfers_screen.webp)

---

### ✅ 8. Operational Approvals Inbox
- **Centralized Approval Hub**: Review pending requests for stock transfers, leave applications, and credit limit adjustments.
- **Actionable Decision Sheets**: Approve or reject with custom supervisor notes and remarks.

![Approvals Inbox Screen Placeholder](./assets/Images/approvals_inbox_screen.webp)

---

### 📅 9. Leave Management
- **Employee Leave Requests**: Apply for Annual, Sick, Casual, or Unpaid leave with date selection and reason details.
- **Status Tracking**: Track approval progress (`Pending`, `Approved`, `Rejected`).

![Leave Management Screen Placeholder](./assets/Images/leave_management_screen.webp)

---

### 🛡️ 10. User Management & Admin Tools (Admin Only)
- **Pending Registration Approvals**: Review and approve newly registered user accounts.
- **Role Assignment & Status Control**: Change user roles dynamically or activate/deactivate user access.
- **System Audit Trail**: Complete security log tracking user operations, API endpoints, IP addresses, timestamps, and request/response diffs.

![User Management & Audit Log Screen Placeholder](./assets/Images/audit_log_screen.webp)

---

## 👥 Role & Permissions Matrix

FactoryOne enforces strict role-based module availability and permissions across 7 distinct user roles:

| Module / Feature | Admin | Manager | Sales Officer | Warehouse Officer | HR Officer | Transporter | Employee |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Customers** | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Sales Orders** | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Collections** | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **Stock Availability** | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ |
| **Stock Balances & Movements** | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ❌ |
| **Receive / Adjust Stock** | ✅ | ❌ | ❌ | ✅ | ❌ | ❌ | ❌ |
| **Products Catalog** | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ❌ |
| **Stock Transfers** | ✅ | ✅ | ❌ | ✅ | ❌ | ❌ | ❌ |
| **Approvals Inbox** | ✅ | ✅ | ❌ | ❌ | ✅ | ❌ | ❌ |
| **Leave Management** | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **User Management** | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| **System Audit Log** | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |

---

## 🏗️ Architecture & Project Structure

FactoryOne follows a clean, feature-driven architecture powered by **GetX** for dependency injection, route management, and state management.

```
lib/
├── app_pages.dart                 # Central GetX routing & page bindings definition
├── app_routes.dart                # Route path constants
├── main.dart                      # App entry point & initialization
├── core/                          # Shared core modules & utilities
│   ├── api/                       # ApiClient (Dio), Interceptors, ApiException
│   ├── constants/                 # AppConfig, AppRoles, Permissions, RoleModules
│   ├── theme/                     # FactoryOne Material 3 Light & Dark themes
│   ├── utils/                     # SecureTokenStorage, ServerWakeup, PaymentRequest, Formatters
│   └── widgets/                   # Reusable UI widgets (AppCard, MoneyText, PagedList, StatusChip, etc.)
└── features/                      # Feature modules (Domain-driven structure)
    ├── adjustments/               # Stock Adjustments (Views, Controllers, Repos, Models, Sheets)
    ├── approvals/                 # Approvals Inbox & Decision View
    ├── audit/                     # System Audit Log (Admin)
    ├── auth/                      # Login, Register, Splash & Demo Accounts
    ├── availability/              # Stock Availability Lookup
    ├── collections/               # Customer Payments, Multi-Order Receipts, Ledger
    ├── customers/                 # Customer List, Detail, Form & Credit Limits
    ├── dashboard/                 # Role-tailored Dashboards & KPI Summaries
    ├── leave/                     # Employee Leave Management & Sheets
    ├── notifications/             # System Notifications & Routing
    ├── orders/                    # Sales Order Creation, List, Details & Payment Payload
    ├── products/                  # Product Catalog & Form
    ├── stock/                     # Stock Balances, Movements & Receiving
    ├── transfers/                 # Inter-Warehouse Stock Transfers
    └── users/                     # User Management & Role Assignment (Admin)
```

### Technical Stack & Key Libraries

- **Framework**: [Flutter SDK ^3.14.0](https://flutter.dev/) (Dart 3.x)
- **State Management & DI**: [`get`](https://pub.dev/packages/get) (^4.7.3)
- **HTTP Client**: [`dio`](https://pub.dev/packages/dio) (^5.11.1)
- **Secure Storage**: [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) (^11.2.0) & [`get_storage`](https://pub.dev/packages/get_storage) (^2.1.1)
- **Financial Precision**: [`decimal`](https://pub.dev/packages/decimal) (^2.3.3) & [`intl`](https://pub.dev/packages/intl) (^0.20.3)
- **Charts & Visualization**: [`fl_chart`](https://pub.dev/packages/fl_chart) (^1.3.1)

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK**: `^3.14.0` or higher ([Installation Guide](https://docs.flutter.dev/get-started/learn-flutter))
- **Dart SDK**: `^3.14.0`
- **Android Studio / VS Code**: With Flutter & Dart plugins installed
- **Android SDK / Emulator**: Target API level 21+

### Installation & Setup

1. **Clone the repository**:
   ```sh
   git clone https://github.com/your-org/factoryone.git
   cd factoryone
   ```

2. **Install Flutter dependencies**:
   ```sh
   flutter pub get
   ```

3. **Configure Local Environment & Demo Accounts** *(Optional)*:
   Copy the demo environment template file:
   ```sh
   cp demo.env.example.json demo.env.json
   ```
   Modify `demo.env.json` with your custom `DEMO_PASSWORD` if needed. Note that `demo.env.json` is ignored by Git to keep credentials secure.

4. **Run the Application**:

   - **Standard Run (Default Remote API Backend)**:
     ```sh
     flutter run
     ```

   - **Run with Local Demo Accounts Enabled**:
     ```sh
     flutter run --dart-define-from-file=demo.env.json
     ```

   - **Run against a Custom API Base URL**:
     ```sh
     flutter run --dart-define=API_BASE_URL=https://your-api-domain.com/api/v1
     ```

---

## 🧪 Testing & Verification

FactoryOne includes an extensive test suite covering unit logic, repositories, controller bindings, and UI widget flows.

### Run All Tests

```sh
flutter test
```

### Code Quality & Static Analysis

```sh
flutter analyze
```

---

## 📦 Building for Production

### Build Android APK

```sh
flutter build apk --release
```

### Build Android App Bundle (AAB)

```sh
flutter build appbundle --release
```

---

## 📄 License

This project is proprietary software for internal enterprise operations. All rights reserved.
