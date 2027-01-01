# 365-Day Savings Tracker & Calculator

A Flutter mobile & desktop app for tracking the **365-Day Savings Challenge** (save ₹1 on Day 1 up to ₹365 on Day 365 for a total goal of **₹66,795**), featuring an interactive daily check-in panel, a GitHub-style contribution heatmap, a 1–365 bingo grid, a withdrawal tracker with live impact preview, and a goal savings calculator.

## Features

- **Savings Dashboard**
  - **Hero Summary**: Net available savings, total goal (`₹66,795` default), remaining amount, days completed (`X / 365`), animated progress bar, and active daily streak.
  - **Interactive "Today" Panel**: Prompts *"How much did you save today?"* with custom `₹` input, quick-add chips (`+₹50`, `+₹100`, `+₹200`, `+₹500`), optional notes, and a one-tap target check-in.
  - **Daily Track Heatmap**: 53-week × 7-day contribution heatmap color-coded by daily savings intensity. Tap any cell to inspect or edit that day.
  - **Monthly Breakdown & Chart**: Target vs. saved bar chart and monthly progress breakdown across all 12 months.
- **Withdraw / Use Savings (with Live Impact Preview)**
  - Record money taken from accumulated savings with a **category** (`Emergency`, `Medical`, `Bills`, `Shopping`, `Travel`, `Other`) and a required **reason**.
  - Live **Impact Preview** shows available balance change, goal progress % drop, remaining-to-goal increase, and equivalent challenge days before confirming.
  - Recent withdrawals and total withdrawn appear in the **Withdrawals & Impact** card.
- **Past-Day Record Lock**
  - Once a calendar day has passed, its record is locked in the repository and UI (read-only detail sheet and lock indicators in the Grid and Tracker).
- **1–365 Savings Grid**
  - Compact bingo-style board (`₹1` to `₹365`) with `All`, `Saved`, and `Left` filters. Tap to toggle or long-press to customize amount and notes.
- **Daily Tracker**
  - Sequential Day 1–365 checklist with month and status filters, cumulative totals, and notes.
- **Savings Calculator & Challenge Customizer**
  - **Goal Savings Calculator**: Compute required daily, weekly, and monthly savings for any target amount and timeframe (1–36 months).
  - **Challenge Plan Customizer**: Switch between Ascending (`₹1→₹365`), Descending (`₹365→₹1`), or Fixed Daily amounts, adjust multipliers (`0.5x`, `1x`, `2x`, `5x`), or set a custom start date.
- **Themes & Motion**
  - **Emerald Dark** (default) and **Mint Light** themes with an AppBar theme toggle, staggered card entrances, animated currency counters, and tactile press feedback.

## Project Structure

```text
lib/
├── data/
│   ├── repositories/
│   │   └── savings_repository.dart      # Single source of truth & past-day lock
│   └── services/
│       └── local_storage_service.dart   # SharedPreferences persistence
├── domain/
│   └── models/
│       ├── challenge_config.dart        # Ascending / Descending / Fixed config
│       ├── savings_day.dart             # Per-day model & isPastDay()
│       ├── savings_summary.dart         # Stats & monthly summaries
│       └── savings_withdrawal.dart      # Withdrawal record model
└── ui/
    ├── core/
    │   ├── theme/app_theme.dart         # Emerald Dark & Mint Light palettes
    │   ├── utils/formatters.dart        # INR & date formatting
    │   └── widgets/
    │       ├── day_detail_sheet.dart    # Edit / read-only day modal
    │       └── motion_primitives.dart   # Stagger, counters, bouncy tap, glass card
    └── features/
        ├── calculator/views/            # Goal & challenge calculator
        ├── dashboard/                   # Hero, Today panel, heatmap, withdrawals, chart
        ├── grid/views/                  # 1–365 bingo grid
        ├── savings/view_models/         # ChangeNotifier ViewModel
        └── tracker/views/               # Day 1–365 checklist
```

## Getting Started

### Prerequisites
- Flutter SDK (`3.41.7` or compatible) & Dart (`3.11.5` or compatible)

### Run & Test

```powershell
# Install dependencies
flutter pub get

# Static analysis & tests
flutter analyze
flutter test

# Run on connected device or desktop
flutter run

# Build Android release APK
flutter build apk --release

# Install release APK onto a connected Android phone
flutter install
```
