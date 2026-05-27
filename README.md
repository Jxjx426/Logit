# 📉 Logit

[![Flutter](https://img.shields.io/badge/Flutter-Modern_UI-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-Strong_Type-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> 🏃‍♂️ **"Run an extra 5km today to earn that Matcha Latte; save a few bucks, and watch your cortisol drop naturally."**
>
> **Logit** is a modern self-discipline and lifestyle management mobile application designed for young adults dealing with everyday stress. By seamlessly integrating **Rational Expense Tracking** with **Cardio Running Logs**, the app provides cross-functional witty feedback to encourage users to offset stress, manage personal finances, and sweat it out—ultimately dropping bodily cortisol levels.

---

## ✨ Key Features

- **💰 Finance Ledger:** A minimalist cashflow journal utilizing clean list architectures, localized currency formatting, and category-specific iconography (Food, Transport, Shopping, etc.) for rapid manual entry.
- **🏃‍♂️ Cardio Logs:** A beautifully organized grid/row card layout tailored for runners to inspect crucial training metrics such as distance, duration, average heart rate, and calculated pace.
- **🎨 Modern Dark Aesthetic:** An elegant Material 3 dark-themed interface accented with high-contrast Mint Green (representing financial rationality) and Neon Orange (representing athletic energy).

---

## 🛠️ Tech Stack & Architecture

- **Framework:** Flutter (Latest Stable Version) - Enabling native cross-platform UI engineering for Android & iOS from a single codebase.
- **Language:** Dart - A strongly-typed, object-oriented language optimized for client-side performance and smooth rendering.
- **Design Pattern:** Object-Oriented Design (OOD) principles with full modular decoupling of screens, data states, and presentation components.

### 📂 Directory Structure
```text
lib/
├── main.dart               # App entry point, global themes, and Main Shell navigation
├── screens/                # Core presentation views
│   ├── home_screen.dart    # Page 1: Central Dashboard View
│   ├── finance_screen.dart # Page 2: Transaction Ledger View (Under Dev)
│   └── running_screen.dart # Page 3: Running Logs View (Under Dev)
├── models/                 # Data structural classes
│   ├── transaction.dart 
│   └── run_log.dart 
├── widgets/                # Reusable UI components
├── theme/                  # Global design systems & color palettes
```

---

## 🚀 Getting Started
This project is a clean and modular starting point for a high-performance Flutter application.

### 📋 Prerequisites
Flutter SDK installed on your local machine.

An initialized IDE environment (VS Code / Android Studio / IntelliJ IDEA).

### 💻 Local Installation & Setup
1. Clone the repository:

```bash
git clone https://github.com/JingXian/logit.git

cd logit
```
2. Fetch dependencies:
```bash
flutter pub get
```

3. Launch the application (Chrome / Emulator):

```bash
flutter run
```

---

## 📅 Break Development Roadmap
- **[x] Phase 1 (Core Shell):** Global Material 3 Dark Theme integration, structural BottomNavigationBar setup, and complete HomeScreen frontend interface.

- **[ ] Phase 2 (Finance Module):** Bind mock transaction data streams to dynamic ListViews and implement a showModalBottomSheet modal form for input entry.

- **[ ] Phase 3 (Running Module):** Design metrics-driven log cards and implement real-time background algorithms to calculate average pace based on distance and duration variables.

- **[ ] Phase 4 (Data Persistence):** Introduce local storage / lightweight relational databases to ensure session data persistence across application restarts.

---

## 👥 Developer
**Chiu Jing Xian**- Software Engineering Student at Asia Pacific University (APU)

Feel free to drop a Star 🌟 or submit a Pull Request to help squash some cortisol!