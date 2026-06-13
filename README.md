# 📉 Logit

[![Flutter](https://img.shields.io/badge/Flutter-Modern_UI-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-Strong_Type-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> 🏃‍♂️ **"Run an extra 5km today to earn that Matcha Latte; save a few bucks, and watch your cortisol drop naturally."**
>
> **Logit** is a modern self-discipline and lifestyle management mobile application designed for young adults dealing with everyday stress. By seamlessly integrating **Rational Expense Tracking** with **Cardio Running Logs**, the app provides cross-functional witty feedback to encourage users to offset stress, manage personal finances, and sweat it out—ultimately dropping bodily cortisol levels.

---

## ✨ Key Features

- [cite_start]**💰 Finance Ledger:** A minimalist cashflow journal utilizing clean list architectures, localized currency formatting, and category-specific iconography (Food, Transport, Shopping, etc.) for rapid manual entry.
- [cite_start]**🏃‍♂️ Cardio Logs:** A beautifully organized grid/row card layout tailored for runners to inspect crucial training metrics such as distance, duration, average heart rate, and calculated pace.
- [cite_start]**🥗 Calorie Tracker & Weight Cycle:** Track daily meals (Breakfast, Lunch, Dinner, Snacks) and body weight over configurable 10-day cycles[cite: 3, 24, 25]. [cite_start]Provides automated multi-day period averages and progress metrics to establish sustainable nutritional pacing[cite: 35].
- **🎨 Modern Dark Aesthetic:** An elegant Material 3 dark-themed interface accented with high-contrast Mint Green (representing financial rationality) and Neon Orange (representing athletic energy).

---

## 🛠️ Tech Stack & Architecture

- **Framework:** Flutter (Latest Stable Version) - Enabling native cross-platform UI engineering for Android & iOS from a single codebase.
- **Language:** Dart - A strongly-typed, object-oriented language optimized for client-side performance and smooth rendering.
- **Design Pattern:** Object-Oriented Design (OOD) principles with full modular decoupling of screens, data states, and presentation components.

### 🎨 Theme Architecture
The app uses a **centralized theme system** for consistency and maintainability:

- **Color Palette:** All cosmic theme colors defined in `lib/theme/colors.dart` (kBg, kCard, kPurple, kCyan, kPink, kGold, kBorder, etc.)
- **Gradients:** Pre-defined gradient constants for AppBar, cards, and UI elements (kPrimaryGradient, kAppBarGradient, kCardGradient, etc.)
- **Reusable Widgets:** Custom UI components in `lib/theme/widgets/cosmic_widgets.dart`:
  - `CosmicIconBtn` - Themed icon button component
  - `CosmicTextField` - Text input with theme styling
  - `CosmicInputField` - Labeled input field for forms
  - `StatCell` - Statistics display component for metrics
- **Single Import:** All theme assets exported via `lib/theme/theme.dart` for clean imports across the app

### 📂 Directory Structure
```text
lib/
├── main.dart                        # App entry point, global themes, and Main Shell navigation
├── screens/                         # Core presentation views
│   ├── calories_screen.dart         # Page 1: Calorie Log & Weight Tracking Dashboard View
│   ├── finance_screen.dart          # Page 2: Transaction Ledger View
│   └── running_screen.dart          # Page 3: Running Logs View
├── models/                          # Data structural classes
│   ├── calorie_record.dart          # Calorie and weight logs
│   ├── transaction.dart             # Cashflow entry logs
│   └── run_log.dart                 # Cardio performance logs
├── database/                        # Local database & persistence
│   └── database_helper.dart         # SQLite persistence management & multi-table setup
├── theme/                           # Global design systems & color palettes
│   ├── colors.dart                  # All color constants & gradients
│   ├── theme.dart                   # Central theme export file
│   └── widgets/
│       └── cosmic_widgets.dart      # Reusable UI components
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

## 📅 Development Roadmap
- **[x] Phase 1 (Core Shell):** Global Material 3 Dark Theme integration, structural BottomNavigationBar setup, and complete HomeScreen frontend interface.

- **[x] Phase 1.5 (Theme Refactoring):** Extracted theme design to dedicated `lib/theme/` folder with centralized color constants, gradients, and reusable widgets for cleaner code organization.

- **[x] Phase 2 (Finance Module):** Dynamic transaction ledger with modal form input, category filtering, calendar view, and real-time balance calculations.

- **[x] Phase 3 (Running Module):** Metrics-driven run log cards displaying distance, duration, pace, and heart rate with persistent data storage.

- **[x] Phase 4 (Calorie & Weight Tracker):** Implementation of full meal tracking breakdown, local weight monitoring, and a cyclical 10-day breakdown logic with a historic dashboard overview sheet.

- **[ ] Phase 5 (Advanced Analytics):** Cross-functional insights dashboard combining finance & fitness data, stress correlation analysis, and achievement badges.


---

## 💡 How to Use

### Finance Ledger
1. Navigate to the **Finance** tab (second icon in bottom navigation)
2. Click the **+** button to add a transaction
3. Select a category (Food 🍔, Transport 🚌, Shopping 🛍️, or Others 📦)
4. Enter transaction title and amount
5. Transactions are organized by day with quick calendar navigation

### Running Logs
1. Navigate to the **Running** tab (third icon in bottom navigation)
2. Click the **+** button to log a run
3. Enter distance (km), duration (minutes), and average heart rate
4. The app automatically calculates your pace (/km)
5. View all runs with key metrics on beautiful metric cards

### Calorie Tracker & Weight Monitor
1. Navigate to the Calorie tab (first icon in bottom navigation).  
2. Input fields are readily accessible to quickly update calories for your meals (Breakfast, Lunch, Dinner, Snacks) along with current Weight (kg).  
3. Tap Save to update or create today's entry dynamically via the local repository.  
4. Track your cyclical habits via the Progress Dot Metrics indicator showing your progress in your current 10-day cycle.  
5. Tap the history indicator to slide up a clean Cycle History bottom sheet to inspect historical cycle trends, starting/ending weights, and daily average caloric intake over previous cycles. 

### Theme Customization
To modify colors globally, edit `lib/theme/colors.dart`:

```dart
// Example: Change primary accent color
const Color kPurple = Color(0xFFYourColorCode);

// The change applies everywhere automatically!
```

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
  final String pace;  // Calculated automatically
  final int avgHeartRate;
  final DateTime date;
}
```

### Calories Record
``` dart
class CalorieRecord {
  final String id;
  final DateTime date;
  final double breakfast;
  final double lunch;
  final double dinner;
  final double snack;
  final double total;
  final double? weight;

  CalorieRecord({
    required this.id,
    required this.date,
    required this.breakfast,
    required this.lunch,
    required this.dinner,
    required this.snack,
    required this.total,
    this.weight,
  });
}
```

---

## 🎨 Theme Colors & Components

### Available Colors
- **kBg** - Main background (#0D0D1A)
- **kCard** - Card background (#1A1A2E)
- **kCard2** - Secondary card (#16213E)
- **kPurple** - Primary accent (#B388FF)
- **kCyan** - Secondary accent (#80DEEA)
- **kPink** - Highlight color (#F48FB1)
- **kGold** - Success/positive (#FFD54F)
- **kBorder** - Border color (#2A2A4A)

### Reusable Widgets
```dart
// Icon button
CosmicIconBtn(
  icon: Icons.add,
  onTap: () { /* action */ },
)

// Text input
CosmicTextField(
  controller: textController,
  hint: 'Enter text',
)

// Labeled input field
CosmicInputField(
  controller: controller,
  label: 'Distance',
  emoji: '🔥',
  hint: '5.0',
)

// Metrics display
StatCell(
  emoji: '🔥',
  value: '5.2',
  unit: 'km',
  label: 'Distance',
  color: kCyan,
)
```

---

## 🛠️ Development & Contributing

### Code Structure Principles
- **Modular Design:** Separate concerns into screens, models, themes, and widgets
- **DRY Principle:** Reuse components and centralize configuration
- **Type Safety:** Leverage Dart's strong typing system
- **Clean Architecture:** Keep business logic separate from UI

### Running Tests
```bash
flutter test
```

### Code Analysis
```bash
flutter analyze
```

### Building for Production
```bash
# Android
flutter build apk

# iOS
flutter build ios
```

---
**Chiu Jing Xian**- Software Engineering Student at Asia Pacific University (APU)
