# 📦 Crates Management System

A comprehensive Flutter application for managing crate inventory, customer operations, expenses, reporting, and business analytics.

Designed for businesses that handle reusable crates and customer distribution workflows, the system provides a centralized platform for tracking inventory movement, customer balances, expenses, and operational performance through dashboards and reports.

---

## 🚀 Project Overview

**Crates Management System** is a business management solution built with Flutter that helps organizations monitor crate distribution, inventory levels, customer records, expenses, and operational statistics.

The application includes:

* Inventory management
* Customer management
* Expense tracking
* Analytics dashboard
* PDF report generation
* Backup & restore functionality
* Audit logging
* Multi-language support (Arabic & English)

The project follows a modular feature-based architecture with separation between presentation, domain, and data layers.

---

# 🛠 Tech Stack

### Framework

* Flutter
* Dart

### State Management

* flutter_bloc
* bloc

### Dependency Injection

* get_it

### Local Database

* SQLite (sqflite_common_ffi)

### Localization

* flutter_localizations
* intl

### Reporting & Documents

* pdf
* printing

### Charts & Analytics

* fl_chart

### File Management

* file_picker
* path_provider

### Networking & Cloud

* http
* googleapis
* googleapis_auth

### Utilities

* crypto
* path
* url_launcher

---

# 🏗 Architecture

The project follows a **Feature-Based Clean Architecture** approach.

```text
lib/
│
├── core/
│   ├── database/
│   ├── di/
│   ├── localization/
│   ├── routing/
│   ├── services/
│   └── utils/
│
├── features/
│   ├── auth/
│   ├── customers/
│   ├── dashboard/
│   ├── expenses/
│   ├── inventory/
│   └── ...
│
└── main.dart
```

### Layer Responsibilities

#### Presentation Layer

Responsible for:

* Screens
* Widgets
* Cubits
* States
* User interactions

#### Domain Layer

Responsible for:

* Entities
* Repository contracts
* Business rules

#### Data Layer

Responsible for:

* Local data sources
* Repository implementations
* Database operations

---

# ✨ Features

## 🔐 Authentication

* Secure login system
* User session handling

## 👥 Customer Management

* Add customers
* Edit customer information
* View customer details
* Customer activity tracking

## 📦 Inventory Management

* Track available crates
* Monitor stock levels
* Inventory updates
* Inventory statistics

## 💰 Expense Management

* Add expenses
* Categorize expenses
* Expense filtering
* Invoice support

## 📊 Dashboard & Analytics

* KPI cards
* Daily statistics
* Monthly reports
* Customer performance tracking
* Crate distribution charts

## 📄 PDF Reporting

* Generate printable reports
* Export operational data
* Business summaries

## ☁ Backup & Restore

* Backup application data
* Restore previous backups
* Google Drive integration support

## 📝 Audit Logs

* Track important actions
* Improve accountability
* Historical activity records

## 🌍 Localization

* Arabic support
* English support
* RTL-friendly experience

---

# 🧪 Testing

The project supports Flutter's testing framework.

Run tests using:

```bash
flutter test
```

Recommended future test coverage:

* Unit Tests
* Repository Tests
* Cubit Tests
* Widget Tests
* Integration Tests

---

# 📁 Folder Structure

```text
lib
│
├── core
│   ├── database
│   ├── di
│   ├── localization
│   ├── routing
│   ├── services
│   └── utils
│
├── features
│   ├── auth
│   │   ├── data
│   │   ├── domain
│   │   └── presentation
│   │
│   ├── customers
│   │   ├── data
│   │   ├── domain
│   │   └── presentation
│   │
│   ├── dashboard
│   │   └── presentation
│   │
│   ├── expenses
│   │   ├── data
│   │   ├── domain
│   │   └── presentation
│   │
│   ├── inventory
│   │   ├── data
│   │   ├── domain
│   │   └── presentation
│   │
│   └── ...
│
└── main.dart
```

---

# ▶ How to Run the Project

## 1. Clone the Repository

```bash
git clone https://github.com/your-username/crates_management_system.git
```

## 2. Navigate to the Project

```bash
cd crates_management_system
```

## 3. Install Dependencies

```bash
flutter pub get
```

## 4. Run the Application

```bash
flutter run
```

### Desktop

```bash
flutter run -d windows
```

### Android

```bash
flutter run -d android
```

### Web

```bash
flutter run -d chrome
```

---

# 🔮 Future Improvements

* Role-based access control
* Cloud synchronization
* Real-time notifications
* Advanced analytics dashboard
* Barcode/QR code support
* Multi-branch management
* Customer debt tracking
* Automated scheduled backups
* Dark mode support
* Full test coverage

---
## 📸 Screenshots

### 🔐 تسجيل الدخول (Authentication)
| تسجيل الدخول | |
| :---: | :---: |
| ![Login](assets/screenshots/login.png) | |

### 📊 لوحة التحكم (Dashboard)
| لوحة التحكم 1 | لوحة التحكم 2 |
| :---: | :---: |
| ![Dash 1](assets/screenshots/dashboard1.png) | ![Dash 2](assets/screenshots/dashboard2.png) |
| **لوحة التحكم 3** | **لوحة التحكم 4** |
| ![Dash 3](assets/screenshots/dashboard3.png) | ![Dash 4](assets/screenshots/dashboard4.png) |

### 👥 إدارة العملاء (Customers)
| تفاصيل العميل 1 | تفاصيل العميل 2 |
| :---: | :---: |
| ![Cust 1](assets/screenshots/customer_details1.png) | ![Cust 2](assets/screenshots/customer_details2.png) |
| **تفاصيل العميل 3** | **تفاصيل العميل 4** |
| ![Cust 3](assets/screenshots/customer_details3.png) | ![Cust 4](assets/screenshots/customer_details4.png) |
| **تفاصيل العميل 5** | **تفاصيل العميل 6** |
| ![Cust 5](assets/screenshots/customer_details5.png) | ![Cust 6](assets/screenshots/customer_details6.png) |
| **تفاصيل العميل 7** | |
| ![Cust 7](assets/screenshots/customer_details7.png) | |

### 💰 المدفوعات (Payments)
| عملية دفع 1 | عملية دفع 2 |
| :---: | :---: |
| ![Pay 1](assets/screenshots/payment1.png) | ![Pay 2](assets/screenshots/payment2.png) |
| **عملية دفع 3** | **عملية دفع 4** |
| ![Pay 3](assets/screenshots/payment3.png) | ![Pay 4](assets/screenshots/payment4.png) |
| **عملية دفع 5** | **عملية دفع 6** |
| ![Pay 5](assets/screenshots/payment5.png) | ![Pay 6](assets/screenshots/payment6.png) |
| **عملية دفع 7** | |
| ![Pay 7](assets/screenshots/payment7.png) | |

### 📦 المخزون والفواتير (Inventory & Invoices)
| المخزون | الفواتير |
| :---: | :---: |
| ![Inv](assets/screenshots/inventory.png) | ![Invcs](assets/screenshots/invoices.png) |
| **مصروفات 1** | **مصروفات 2** |
| ![Exp 1](assets/screenshots/expenses1.png) | ![Exp 2](assets/screenshots/expenses2.png) |
| **مصروفات 3** | |
| ![Exp 3](assets/screenshots/expenses3.png) | |

### ⚙️ الإعدادات والوصول (Settings & Auth)
| إعدادات 1 | إعدادات 2 |
| :---: | :---: |
| ![Set 1](assets/screenshots/settings1.png) | ![Set 2](assets/screenshots/settings2.png) |
| **إعدادات 3** | **إعدادات 4** |
| ![Set 3](assets/screenshots/settings3.png) | ![Set 4](assets/screenshots/settings4.png) |

---

## 📱 عرض توضيحي للتطبيق (App Demo)

| الجزء | العرض | الجزء | العرض |
| :---: | :---: | :---: | :---: |
| **الجزء 1** | ![Demo 1](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(1).gif) | **الجزء 2** | ![Demo 2](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(2).gif) |
| **الجزء 3** | ![Demo 3](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(3).gif) | **الجزء 4** | ![Demo 4](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(4).gif) |
| **الجزء 5** | ![Demo 5](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(5).gif) | **الجزء 6** | ![Demo 6](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(6).gif) |
| **الجزء 7** | ![Demo 7](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(7).gif) | **الجزء 8** | ![Demo 8](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(8).gif) |
| **الجزء 9** | ![Demo 9](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(9).gif) | **الجزء 10** | ![Demo 10](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(10).gif) |
| **الجزء 11** | ![Demo 11](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(11).gif) | **الجزء 12** | ![Demo 12](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(12).gif) |
| **الجزء 13** | ![Demo 13](assets/gif/system_last_version-ezgif.com-video-to-gif-converter%20(13).gif) | **الجزء 14** | ![Demo 14](assets/gif/system_last_version-ezgif.com-video-to-gif-converter.gif) |

# 🤝 Contributing

Contributions, suggestions, and improvements are welcome.

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Open a pull request

---

# 📬 Social Links

### Developer

* GitHub: https://github.com/dinamaher248
* LinkedIn: https://www.linkedin.com/in/dinamaher292
* Portfolio: https://deft-stroopwafel-a855e7.netlify.app/

---

## ⭐ Support

If you find this project useful, consider giving it a star on GitHub. It helps the project grow and reach more developers.
