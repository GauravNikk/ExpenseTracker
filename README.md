# AI-Powered Expense Tracker

A Flutter-based expense tracking app that helps users manage daily expenses, scan receipts, and understand their spending habits with AI-powered insights. The app is built using Clean Architecture and BLoC, with offline support and Firebase integration for a smooth cross-platform experience.


## UI Design i used from th refrece of Dribble and Mockup 
## Intead of Geminin Chat Gpt i used Local model


## ✨ Features

* Track daily expenses with categories, payment methods, notes, and dates.
* Scan receipts using Google ML Kit to automatically extract expense details.
* Generate spending summaries and insights using an on-device AI model.
* Ask questions about your expenses using chat or voice commands.
* View spending trends through interactive charts and analytics.
* Works offline with Hive and syncs data when needed.
* Secure sign-in using Firebase Authentication.
* Available on both Android and iOS.

## 🛠 Tech Stack

### State Management

* flutter_bloc

### AI & Machine Learning

* (Instead of gemini)Local AI model for basic expense analysis and generating human-readable insights
* google_mlkit_document_scanner
* google_mlkit_text_recognition

### Database & Storage

* Hive
* Firebase Realtime Database
* Firebase Storage

### Navigation & Dependency Injection

* go_router
* get_it

### Voice & Communication

* speech_to_text

### Charts & UI

* fl_chart
* flutter_screenutil
* lottie
* shimmer

### Networking

* dio
* http

## 🏛 Architecture

The project follows **Clean Architecture** with the **BLoC** pattern to keep the codebase organized and easy to maintain.

```text
lib/
├── core/
│   ├── constants/
│   ├── errors/
│   ├── services/
│   ├── theme/
│   └── utils/
│
├── data/
│   ├── datasources/
│   ├── models/
│   └── repositories/
│
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── usecases/
│
└── presentation/
    ├── blocs/
    ├── screens/
    └── widgets/
```

### Layer Overview

* **Core** – Shared utilities, themes, constants, helper classes, and error handling.
* **Domain** – Business logic including entities, repository contracts, and use cases.
* **Data** – Handles local storage (Hive), Firebase, APIs, and repository implementations.
* **Presentation** – UI built with Flutter using the BLoC pattern for state management.

## 📱 Platform Support

* ✅ Android
* ✅ iOS

## 🎯 Goal

The goal of this project is to make expense tracking simple and smarter by combining receipt scanning, offline support, and on-device AI-generated spending insights in a clean, scalable Flutter application.
