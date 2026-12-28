# 🛡️ HerGuard — Women's Safety Application

### Empowering Women Through Technology, Safety & Digital Assistance

HerGuard is a Flutter-based mobile application designed to provide women with accessible digital safety tools and emergency assistance features. The application focuses on personal safety, emergency support, journey monitoring, trusted contacts, and complaint management.

By integrating Flutter with Firebase services and location-based technologies, HerGuard aims to provide a centralized platform for safety-related assistance.

---

## 📌 Table of Contents

- [About the Project](#-about-the-project)
- [Objectives](#-project-objectives)
- [Key Features](#-key-features)
- [Technology Stack](#-technology-stack)
- [Application Architecture](#-project-structure)
- [Firebase Integration](#-firebase-integration)
- [Installation Guide](#-installation-guide)
- [Requirements](#-requirements)
- [Future Enhancements](#-future-enhancements)
- [Disclaimer](#-disclaimer)

---

## 📖 About the Project

HerGuard is an academic mobile application developed using Flutter and Dart.

The application brings multiple safety-related functionalities together in one platform. It is designed to help users access emergency assistance, manage trusted contacts, share journey-related location information, and submit complaints.

The project also includes a separate Officer Dashboard to support authorized officer access to relevant application functionality.

HerGuard follows a modular development approach, keeping its features organized into separate modules for better maintainability and future improvements.

---

## 🎯 Project Objectives

The main objectives of HerGuard are:

- To provide a centralized digital platform for women's safety.
- To make emergency assistance features easily accessible.
- To support journey monitoring and location sharing.
- To provide a system for managing trusted contacts.
- To facilitate complaint submission and tracking.
- To provide relevant safety information and helpline access.
- To implement role-based access for users and authorized officers.

---

## ✨ Key Features

### 1. User Authentication
- User registration and login.
- Firebase Authentication integration.
- Account-based access to application features.

### 2. SOS Emergency Assistance
- Dedicated SOS functionality.
- Designed to provide quick access to emergency assistance.
- Supports the application's emergency safety workflow.

### 3. Safe Journey
- Journey-related safety functionality.
- Location-based journey monitoring.
- Journey status management.

### 4. Live Location Sharing
- GPS-based location retrieval.
- Location updates using Geolocator.
- Firebase Realtime Database integration.
- Location-sharing access management for authorized viewers.

### 5. Trusted Contacts
- Manage trusted contacts.
- Contact-related safety functionality.
- Support for sharing journey information with authorized contacts.

### 6. Complaint Management
- Complaint submission interface.
- Complaint tracking functionality.
- Organized complaint-related information.

### 7. Safety Map
- Location-based map interface.
- Designed to support navigation and safety awareness.

### 8. Helplines
- Access to relevant emergency helpline information.

### 9. Officer Dashboard
- Separate officer interface.
- Designed for approved officer accounts.
- Provides access to officer-related application functionality.

### 10. Reports & Settings
- Dedicated reports module.
- Application settings and account-related options.

---

## 🧰 Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform UI development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database |
| Firebase Realtime Database | Live location data |
| Geolocator | GPS and location services |
| GoRouter | Application navigation |
| Flutter Bloc | State management support |
| Equatable | Value equality |
| Google Fonts | Typography |
| Android Studio | Development environment |
| Git & GitHub | Version control and source code hosting |

---

## 📂 Project Structure

The application follows a feature-based folder organization.

```text
her_guard/
│
├── android/
│   └── Android application configuration
│
├── assets/
│   └── Application assets
│
├── lib/
│   │
│   ├── core/
│   │   ├── constants/
│   │   ├── router/
│   │   ├── services/
│   │   └── theme/
│   │
│   ├── features/
│   │   ├── authentication/
│   │   ├── complaints/
│   │   ├── home/
│   │   ├── officer_dashboard/
│   │   ├── reports/
│   │   ├── safe_journey/
│   │   ├── sos/
│   │   ├── contacts/
│   │   ├── helplines/
│   │   ├── safety_map/
│   │   └── settings/
│   │
│   └── main.dart
│
├── firebase.json
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

---

## 🔥 Firebase Integration

HerGuard uses Firebase services for backend functionality.

### Firebase Authentication
Handles user authentication and account access.

### Cloud Firestore
Stores application-related data such as user and other feature information, according to the implemented database structure.

### Firebase Realtime Database
Supports real-time location data updates and journey-sharing functionality.

Firebase configuration is required to run the application with your own Firebase project.

---

## ⚙️ Installation Guide

Follow these steps to set up HerGuard locally.

### Step 1: Clone the Repository

```bash
git clone https://github.com/amnajalal092-oss/her_guard.git
```

### Step 2: Navigate to the Project Directory

```bash
cd her_guard
```

### Step 3: Install Dependencies

```bash
flutter pub get
```

### Step 4: Configure Firebase

- Create or select a Firebase project.
- Register the Android application using its application ID.
- Configure Firebase Authentication and the required database services.
- Add the appropriate Firebase Android configuration file.
- Generate Flutter Firebase configuration using FlutterFire CLI if required.

### Step 5: Connect an Android Device

Enable USB debugging on your Android device and connect it to your computer.

Check connected devices:

```bash
flutter devices
```

### Step 6: Run the Application

```bash
flutter run
```

---

## 💻 Requirements

To run the project, you need:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Firebase project
- Internet connection
- Android device or emulator

---

## 🚀 Future Enhancements

Potential improvements for future versions include:

- Enhanced emergency notification workflows.
- More comprehensive location-sharing controls.
- Improved map-based safety information.
- Additional accessibility features.
- Expanded reporting and analytics capabilities.
- More extensive testing and security improvements.

---

## 🔐 Security & Privacy

HerGuard is designed with user safety and privacy in mind.

- Authentication is handled through Firebase Authentication.
- Location sharing is intended to be restricted to authorized viewers.
- Firebase database security rules should be configured to enforce appropriate access permissions.
- Sensitive credentials and private service-account keys should never be committed to the repository.

---

## ⚠️ Disclaimer

HerGuard is an academic project developed for educational purposes. Its features are intended to support safety awareness and digital assistance.

The application does not replace official emergency services, law enforcement, or professional assistance. Users should contact relevant authorities in an actual emergency.

---

## 👩‍💻 Project Information

| Detail | Information |
|---|---|
| Project Name | HerGuard |
| Application Type | Mobile Application |
| Platform | Android |
| Framework | Flutter |
| Programming Language | Dart |
| Backend Services | Firebase |
| Development Environment | Android Studio |
| Project Category | Academic Semester Project |

---

## 📌 Repository

**GitHub Repository:**  
https://github.com/amnajalal092-oss/her_guard

---

### Developed as an Academic Project

**HerGuard — Safety, Support & Empowerment Through Technology.**
