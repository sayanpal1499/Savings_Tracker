# Savings Tracker & Calculator (365-Day & Custom Plans)

A fully offline Flutter mobile & desktop app for managing **multiple independent savings plans**—from the classic **365-Day Savings Challenge** (₹1 on Day 1 up to ₹365 on Day 365 = **₹66,795**) to fully custom goals of any duration—with smart tile allocation, missed-day catch-up, withdrawal impact tracking, and background hourly reminders.

## Features

### 1. Multiple Savings Plans
- **Dashboard Plan Selector**: Lists all saved plans at the top of the Dashboard with a **round selection radio button**, showing each plan's name, saved/goal progress, percentage, and duration.
- Switching plans updates the Dashboard, **Grid**, and **Tracker** views to the selected plan without erasing any previous logs.
- **Edit & Delete**: Rename any plan while keeping all of its logs intact, or delete a plan with confirmation (at least one plan is always kept).
- **Add Plans Anytime**: Creating a new custom or classic plan adds it alongside your existing plans instead of overwriting them.

### 2. Smart Savings Allocation (Preview & Confirm)
- Every deposit shows a preview dialog and saves only after confirmation.
- **Exact Match**: If an unused tile equals the amount `A`, marks that tile for today.
- **Already Used / Off-Chart Amount**: Prompts *"You have already saved ₹A"* or *"₹A is not on your chart"* with:
  - **Split (goal stays the same)**: Picks two different unused tiles summing to `A` with the smallest possible difference (e.g., `₹365 → ₹182 today + ₹183 tomorrow`), automatically disabled if no valid pair exists or tomorrow is covered/outside the plan.
  - **Additional (goal increases)**: Marks the largest unused tile `≤ A` for today and adds the remainder to **extra savings**.
  - **Add All to Extra**: Available when no unused tile is `≤ A` or when today is already covered (*"Add More Today"*).

### 3. Missed-Day Catch-Up, Balance & Pay Back
- Automatically runs when the app opens or resumes to process uncovered dates before today (idempotent; never creates records before a plan's start date).
- Uses **extra savings** to pay the largest matching unused tile (`Auto / Paid`); otherwise marks the smallest unused tile as **Owed** (`Auto / Owed`) and deducts from your balance.
- Shows a **Missed Days Covered** summary dialog listing covered dates, tiles, and the new balance.
- **Pay Back**: While balance is negative (shown in red on the Dashboard), a **Pay Back** button pays off the oldest owed records first.
- **Streak Rules**: Owed days break the streak; paid auto days keep it.

### 4. Custom Plans & Classic 365 Presets
- **Custom Plan Builder**: Configure Plan Name, Total Goal (`₹`, minimum `₹1/day`), Start Date, Duration (`1–36 months`), and Daily Style (**Equal**, **Rising**, or **Falling**), with live **Total**, **Min/Day**, and **Max/Day** previews before creating.
- **Classic 365-Day Presets**: Ascending (`₹1→₹365`), Descending (`₹365→₹1`), or Fixed Daily amounts with multipliers (`0.5x`, `1x`, `2x`, `5x`).
- **Goal Savings Calculator**: Calculate required daily, weekly, and monthly savings for any target and timeframe.

### 5. Dashboard, View-Only Grid & Daily Tracker
- **Dashboard**: Total saved, goal (`base + extra` when extra savings exist), balance (red if negative), interactive Today panel, contribution heatmap sized to the active plan length, Withdrawals & Impact card, and Monthly Breakdown chart.
- **Savings Grid (`N` Tiles)**: View-only chart with one tile per amount showing **Paid**, **Owed**, and **Unused** states and filter chips (`All`, `Paid`, `Owed`, `Unused`). Tap any tile to inspect details without risking accidental resets.
- **Daily Tracker**: One row per calendar date in the active plan displaying its assigned tile, source badge (`Manual`, `Split`, `Auto`), and status (`Paid`, `Owed`, `Covered` for future split days, or `Pending`).

### 6. Withdraw / Use Savings (with Live Impact Preview)
- Record withdrawals from accumulated savings with a category (`Emergency`, `Medical`, `Bills`, `Shopping`, `Travel`, `Other`) and a required reason.
- Live **Impact Preview** shows available balance change, goal progress `%` drop, remaining-to-goal increase, and equivalent challenge days before confirming.

### 7. Background Hourly Reminders
- Schedules local notifications every hour on Android/iOS using `flutter_local_notifications` + `timezone` (with boot receiver and exact-alarm support) so alerts trigger even when the app is closed.
- Automatically pauses remaining reminders for any covered day and re-syncs after every deposit, catch-up, or plan switch.

### 8. Design & Offline Storage
- **Emerald Dark** (default) and **Mint Light** themes with an AppBar toggle, staggered card entrances, animated currency counters, and tactile press feedback.
- **100% Offline**: All data is stored locally in `shared_preferences` (`int` paise for exact half-rupee precision) with automatic migration from earlier v1/v2 data while keeping old keys as backup.

## Project Structure

```text
lib/
├── data/
│   ├── repositories/
│   │   └── savings_repository.dart            # Multi-plan repository & v1/v2 migration
│   └── services/
│       ├── local_storage_service.dart         # SharedPreferences persistence (v3 multi-plan)
│       └── notification_service.dart          # Hourly local notifications & auto-pause
├── domain/
│   ├── models/
│   │   ├── challenge_config.dart              # Classic 365 preset configuration
│   │   ├── day_record.dart                    # Date -> tile record (paid/owed, manual/split/auto)
│   │   ├── multi_plan_store.dart              # Multi-plan store & activePlanId
│   │   ├── savings_day.dart                   # Per-date UI projection model
│   │   ├── savings_deposit.dart               # Real user deposit record (paise)
│   │   ├── savings_plan.dart                  # Plan metadata & PlanStyle enum
│   │   ├── savings_state.dart                 # Plan ledger & invariants (extra, balance, goal)
│   │   ├── savings_summary.dart               # Dashboard stats & monthly summaries
│   │   ├── savings_tile.dart                  # Amount tile identified by id (paise)
│   │   └── savings_withdrawal.dart            # Withdrawal record with fromExtraPaise
│   └── services/
│       └── savings_allocator.dart             # Pure Dart tile, split, additional, catch-up & payback logic
└── ui/
    ├── core/
    │   ├── theme/app_theme.dart               # Emerald Dark & Mint Light palettes
    │   ├── utils/formatters.dart              # INR & date formatting
    │   └── widgets/
    │       ├── catch_up_summary_dialog.dart   # Missed-day catch-up summary dialog
    │       ├── day_detail_sheet.dart          # View-only day detail modal
    │       ├── motion_primitives.dart         # Stagger, counters, bouncy tap, glass card
    │       └── reminders_sheet.dart           # Hourly reminder status & toggle sheet
    └── features/
        ├── calculator/views/                  # Custom Plan builder, Goal calculator, Classic presets
        ├── dashboard/
        │   ├── views/dashboard_screen.dart    # Plan selector, Hero, Today, Heatmap, Withdrawals, Chart
        │   └── widgets/
        │       ├── deposit_allocation_dialog.dart
        │       ├── monthly_breakdown_card.dart
        │       ├── pay_back_sheet.dart
        │       ├── plan_selector_card.dart
        │       ├── savings_heatmap_card.dart
        │       ├── today_savings_panel.dart
        │       ├── withdrawal_sheet.dart
        │       └── withdrawals_history_card.dart
        ├── grid/views/grid_screen.dart        # View-only N-tile chart (Paid/Owed/Unused)
        ├── savings/view_models/               # ChangeNotifier ViewModel
        └── tracker/views/                     # Per-date tracker with source & Covered badges
test/
├── allocator_test.dart                        # Unit & acceptance tests (Split, Additional, Catch-up, Custom Plans)
└── widget_test.dart                           # End-to-end widget & multi-plan UI tests
```

## Getting Started

### Prerequisites
- Flutter SDK (`3.41.7` or compatible) & Dart (`3.11.5` or compatible)

### Run, Test & Build

```powershell
# Install dependencies
flutter pub get

# Static analysis & all unit/widget tests
flutter analyze
flutter test

# Run on desktop or connected mobile device
flutter run

# Build Android release APK
flutter build apk --release

# Install release APK onto a connected Android phone
flutter install
```
