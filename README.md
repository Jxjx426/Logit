# 📉 Logit

[![Flutter](https://img.shields.io/badge/Flutter-Modern_UI-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-Strong_Type-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> 🏃‍♂️ **"Run an extra 5km today to earn that Matcha Latte; save a few bucks, and watch your cortisol drop naturally."**
<img src = "app_icon.png" width =200 height = 200 center>
> **Logit** is a modern self-discipline and lifestyle management mobile app for young adults dealing with everyday stress. It combines **expense tracking**, **running logs**, and **calorie/weight tracking** into one app, with witty cross-functional feedback to nudge users toward better financial habits, fitness, and lower stress.

---

## 🖼 Screenshots

### Finance Ledger
 <img src="./assets/finance_screenshot1.jpg" width="200" alt="Finance Page"/>
 <img src="./assets/finance_screenshot2.jpg" width="200" alt="Finance Input"/>

### Running Logs
 <img src="./assets/running_screenshot1.jpg" width="200" alt="Running Page"/>
 <img src="./assets/running_screenshot2.jpg" width="200" alt="Running Input"/>

### Calorie Tracker
 <img src="./assets/calories_screenshot1.jpg" width="200" alt="Calories Page"/>
 <img src="./assets/calories_screenshot2.jpg" width="200" alt="Calories Input"/>
 <img src="./assets/calories_screenshot3.jpg" width="200" alt="Calories History"/>

---

## iPhone Home Screen app

The web build keeps the Finance calendar and Calories journal. It stores records in IndexedDB on the device. The optional SnapCal button opens its external website. The Android app continues to use SQLite.

With Flutter and Python on PATH, run these commands from the project root on Windows.

```powershell
flutter pub get
python tool/build_pwa.py --base-href /logit/ --no-pub
```

## ✨ Key Features

- **💰 Finance Ledger** — Minimalist cashflow journal with category icons (Food, Transport, Shopping, etc.) for fast manual entry.
- **🏃‍♂️ Cardio Logs** — Card-based layout for runners to track distance, duration, average heart rate, and calculated pace.
- **🥗 Calorie Tracker & Weight Cycle** — Track daily meals (Breakfast, Lunch, Dinner, Snacks) and body weight over configurable 10-day cycles, with automatic period averages and progress metrics.
- **📸 SnapCal Integration** — Tap the camera button on the Calorie screen to analyze a meal photo with AI and get an instant calorie/nutrition estimate, embedded directly in-app.
- **🎨 Modern Dark Aesthetic** — Material 3 dark theme accented with Mint Green (financial rationality) and Neon Orange (athletic energy).

---

## 🛠️ Tech Stack & Architecture

- **Framework:** Flutter (latest stable) — native cross-platform UI for Android & iOS from one codebase
- **Language:** Dart
- **Design Pattern:** Modular OOD — screens, data models, and presentation components are fully decoupled

### 🎨 Theme System

All visual styling is centralized for consistency and easy customization:

- **Colors** — defined in `lib/theme/colors.dart` (`kBg`, `kCard`, `kPurple`, `kCyan`, `kPink`, `kGold`, `kBorder`, etc.)
- **Gradients** — pre-defined constants for AppBar, cards, and other UI elements
- **Reusable widgets** — in `lib/theme/widgets/cosmic_widgets.dart`: `CosmicIconBtn`, `CosmicTextField`, `CosmicInputField`, `StatCell`
- **Single import** — everything exported via `lib/theme/theme.dart`, so any screen just imports one file

To change the app's accent colors, edit the values in `lib/theme/colors.dart` — the change applies everywhere automatically.

### 📂 Directory Structure
```text
lib/
├── main.dart                        # App entry point, global theme, bottom nav shell
├── screens/
│   ├── calories_screen.dart         # Calorie log, weight tracking, SnapCal entry point
│   ├── finance_screen.dart          # Transaction ledger
│   ├── running_screen.dart          # Running logs
│   └── snapcal_screen.dart          # In-app WebView for SnapCal (AI calorie analysis)
├── models/
│   ├── calorie_record.dart
│   ├── transaction.dart
│   └── run_log.dart
├── database/
│   └── database_helper.dart         # SQLite persistence, multi-table setup
├── theme/
│   ├── colors.dart
│   ├── theme.dart
│   └── widgets/
│       └── cosmic_widgets.dart
```

---

## 🚀 Getting Started

### Prerequisites
- Flutter SDK installed
- An IDE (VS Code / Android Studio / IntelliJ IDEA)

### Local Setup
```bash
git clone https://github.com/JingXian/logit.git
cd logit
flutter pub get
flutter run
```

---

## 📅 Development Roadmap
- [x] Core shell — dark theme, bottom navigation, home screen
- [x] Theme refactor — centralized colors, gradients, reusable widgets
- [x] Finance module — transaction ledger, category filtering, calendar view
- [x] Running module — distance/duration/pace/heart-rate logging
- [x] Calorie & weight tracker — 10-day cycle tracking with history view
- [x] SnapCal integration — AI photo-based calorie analysis via in-app WebView
- [ ] Advanced analytics — cross-functional insights, stress correlation, achievement badges

---

## 💡 How to Use

### Finance Ledger
1. Go to the **Finance** tab
2. Tap **+** to add a transaction
3. Pick a category, enter title and amount
4. Transactions are grouped by day with quick calendar navigation

### Running Logs
1. Go to the **Running** tab
2. Tap **+** to log a run
3. Enter distance, duration, and average heart rate — pace is calculated automatically
4. View all runs as metric cards

### Calorie Tracker & Weight Monitor
1. Go to the **Calorie** tab
2. Fill in calories for each meal and tap **Save today's intake**
3. In the PWA, use **Save Weight** on Day 1 or edit that cycle’s Day 1 weight in **Cycle History**
4. Track progress via the cycle dot indicator
5. Tap the history icon for a breakdown of past 10-day cycles
6. Tap 📸 to open **SnapCal** and analyze a meal photo with AI — results aren't auto-filled into the tracker, just shown for reference

---

## 🗂️ Data Models

### Transaction
```dart
class Transaction {
  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime date;
}
```

### RunLog
```dart
class RunLog {
  final String id;
  final double distanceInKm;
  final int durationInSeconds;
  final String pace;
  final int avgHeartRate;
  final DateTime date;
}
```

### CalorieRecord
```dart
class CalorieRecord {
  final String id;
  final DateTime date;
  final double breakfast;
  final double lunch;
  final double dinner;
  final double snack;
  final double total;
  final double? weight;
}
```

---

## 🎨 Theme Colors

| Constant | Purpose | Hex |
|---|---|---|
| `kBg` | Main background | `#0D0D1A` |
| `kCard` | Card background | `#1A1A2E` |
| `kCard2` | Secondary card | `#16213E` |
| `kPurple` | Primary accent | `#B388FF` |
| `kCyan` | Secondary accent | `#80DEEA` |
| `kPink` | Highlight | `#F48FB1` |
| `kGold` | Success / positive | `#FFD54F` |
| `kBorder` | Border color | `#2A2A4A` |

---

## 🛠️ Development

```bash
flutter test       # run tests
flutter analyze    # static analysis
flutter build apk  # Android release build
flutter build ios  # iOS release build
```

---
**Chiu Jing Xian** — Software Engineering Student at Asia Pacific University (APU)
