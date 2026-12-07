# 🔧 Fixly – Home Services & Maintenance Platform

**Fixly** is a cross-platform mobile application developed using **Flutter** that connects customers with professional technicians for home maintenance and repair services.

The platform provides dedicated experiences for three types of users:
- 👤 **Customers:** Discover services and find nearby technicians.
- 🛠️ **Technicians:** Access a dedicated dashboard to manage their work.
- 🛡️ **Administrators:** Access a separate portal for platform administration.

Fixly supports both **Arabic and English**, with automatic RTL/LTR layout adaptation.

> Developed as part of the Digital Egypt Pioneers Initiative (DEPI) – Cross-Platform Mobile Development Track.

---

## 📌 Project Overview

Finding reliable technicians for home maintenance services can be difficult and time-consuming.

Fixly aims to simplify this process by providing a centralized mobile platform where customers can explore available services and discover nearby technicians.

The application focuses on delivering a simple, accessible, and user-friendly experience while providing separate interfaces for customers, technicians, and administrators.

---

## ✨ Key Features

### 👤 Customer Features
- Google Sign-In authentication.
- Browse the application home screen.
- Explore available maintenance services.
- Discover nearby technicians.
- Arabic and English language support.

### 🛠️ Technician Features
- Dedicated Technician Dashboard.
- Separate interface for technicians.
- Technician-specific home screen.

### 🛡️ Administrator Features
- Dedicated Admin Login screen.
- Separate administrative access through `/admin`.

### 🌍 General Features
- Full Arabic and English localization.
- Arabic as the default application language.
- Runtime language switching.
- Automatic RTL/LTR layout adaptation.
- Language-specific typography:
  - Cairo for Arabic.
  - Manrope for English.
- Modern Material 3 design system.
- Firebase integration.
- Automatic initialization and seeding of default technician data.

---

## 🏗️ Application Architecture

Fixly follows a modular Flutter application structure, separating the main application screens and services.

### High-Level Architecture

```text
                 Fixly Application
                         |
          +--------------+--------------+
          |              |              |
       Customer       Technician       Admin
          |              |              |
       Home Screen    Technician      Admin Login
          |            Dashboard          |
          |              |                |
       Nearby         Technician       Admin Portal
     Technicians       Features
          |
          +--------------+
                 |
            Flutter App
                 |
          Firebase Services
                 |
       Google Authentication
                 |
          Database Seeder
```

### Application Routes

| Route | Screen | User Type |
|---|---|---|
| `/` | Splash / Application Entry | All Users |
| `/home` | HomeScreen | Customer |
| `/nearby` | NearbyTechniciansScreen | Customer |
| `/technician` | TechnicianHomeScreen | Technician |
| `/admin` | AdminLoginScreen | Administrator |

---

## 🧰 Technology Stack

| Category | Technology |
|---|---|
| Framework | Flutter |
| Programming Language | Dart |
| UI Design | Material 3 |
| Backend Services | Firebase |
| Authentication | Google Sign-In |
| Localization | Flutter Localizations |
| Fonts | Google Fonts |
| Arabic Typography | Cairo |
| English Typography | Manrope |
| Environment Configuration | flutter_dotenv |
| Supported Platforms | Android & iOS |
| Development Tools | Android Studio / VS Code |

---

## 📁 Project Structure

```text
Fixly/
│
├── lib/
│   │
│   ├── main.dart
│   │
│   ├── firebase_options.dart
│   │
│   ├── Splash/
│   │
│   ├── admin/
│   │   └── Admin Login Screens
│   │
│   ├── core/
│   │   └── services/
│   │       └── database_seeder.dart
│   │
│   └── home/
│       │
│       ├── Customer Home Screens
│       │
│       └── Dashboard_Technician/
│           └── Technician Dashboard
│
├── assets/
│
├── .env
│
├── pubspec.yaml
│
└── README.md
```

---

## 🚀 Getting Started

Follow these steps to run Fixly locally.

### 1. Prerequisites

Make sure you have installed:

- Flutter SDK (Stable Channel).
- Dart SDK.
- Android Studio or Visual Studio Code.
- Android Emulator or Physical Android Device.
- A Firebase Project.

### 2. Clone the Repository

```bash
git clone https://github.com/mamariooo/Fixly.git

cd Fixly
```

### 3. Install Dependencies

```bash
flutter pub get
```

### 4. Configure Firebase

1. Create a project in Firebase Console.
2. Register your Android or iOS application.
3. Configure Firebase using FlutterFire CLI.

```bash
dart pub global activate flutterfire_cli

flutterfire configure
```

4. Enable Google Authentication from Firebase Authentication.
5. Configure the required SHA-1 fingerprint for Android.

### 5. Run the Application

```bash
flutter run
```

---

## 🌍 Localization & Language Support

Fixly supports two languages:

- 🇪🇬 Arabic (Default).
- 🇬🇧 English.

The application automatically adapts its layout direction and typography according to the selected language.

### Change Application Language

```dart
changeLanguage('en'); // Switch to English

changeLanguage('ar'); // Switch to Arabic
```

| Language | Layout Direction | Font |
|---|---|---|
| Arabic | RTL | Cairo |
| English | LTR | Manrope |

Language switching is supported at runtime without requiring an application restart.

---

## 🔥 Firebase Integration

Firebase is used as the application's backend service infrastructure.

Current integrations include:

- Firebase Core initialization.
- Google Sign-In authentication.
- Default technician data initialization through the database seeder.

### Firebase Configuration

The project uses `firebase_options.dart`, generated through FlutterFire CLI.

**Important:** Do not commit private credentials, API secrets, or `.env` files to a public repository.

---

## 🗺️ Future Improvements

The following features represent potential future development directions:

- [ ] Technician booking and appointment management.
- [ ] Real-time chat between customers and technicians.
- [ ] Online payment integration.
- [ ] Customer reviews and technician ratings.
- [ ] Technician availability management.
- [ ] Service request tracking.
- [ ] Push notifications.
- [ ] Advanced search and filtering.
- [ ] Enhanced administrator dashboard.

---

## 👨‍💻 Development

Fixly is developed using Flutter and Dart, following a cross-platform development approach.

Contributions and improvements are welcome.

When contributing:
1. Create a separate feature branch.
2. Follow the existing project structure.
3. Keep the code clean and maintainable.
4. Test your changes before submitting a pull request.

---

## 📄 License

No open-source license has been specified for this repository yet.

Please contact the project owner before redistributing or using the project commercially.

---

## 🎓 Project Information

| Information | Details |
|---|---|
| Project Name | Fixly |
| Project Type | Cross-Platform Mobile Application |
| Framework | Flutter |
| Language | Dart |
| Training Program | Digital Egypt Pioneers Initiative (DEPI) |
| Track | Cross-Platform Mobile Development |
| Repository | GitHub |

---

**Fixly – Making Home Maintenance Easier.** 🔧
