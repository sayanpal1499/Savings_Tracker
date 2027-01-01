import 'package:flutter/material.dart';

import 'data/repositories/savings_repository.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/widgets/catch_up_summary_dialog.dart';
import 'ui/core/widgets/reminders_sheet.dart';
import 'ui/features/calculator/views/calculator_screen.dart';
import 'ui/features/dashboard/views/dashboard_screen.dart';
import 'ui/features/grid/views/grid_screen.dart';
import 'ui/features/savings/view_models/savings_view_model.dart';
import 'ui/features/tracker/views/daily_tracker_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = SavingsRepository();
  final viewModel = SavingsViewModel(repository: repository)..initialize();
  runApp(SavingsTrackerApp(viewModel: viewModel));
}

/// Root widget for the 365-Day Savings Challenge & Calculator app.
class SavingsTrackerApp extends StatefulWidget {
  const SavingsTrackerApp({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<SavingsTrackerApp> createState() => _SavingsTrackerAppState();
}

class _SavingsTrackerAppState extends State<SavingsTrackerApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '365 Savings Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: HomeShell(
        viewModel: widget.viewModel,
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.viewModel,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final SavingsViewModel viewModel;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool _showingCatchUpDialog = false;

  static const _titles = [
    'Savings Dashboard',
    'Savings Grid',
    'Daily Tracker',
    'Savings Calculator',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.addListener(_checkCatchUpSummary);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkCatchUpSummary());
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_checkCatchUpSummary);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.viewModel.runCatchUp();
    }
  }

  void _checkCatchUpSummary() {
    if (!mounted || _showingCatchUpDialog) return;
    final summary = widget.viewModel.pendingCatchUpSummary;
    if (summary == null || !summary.hadMissedDays) return;

    _showingCatchUpDialog = true;
    widget.viewModel.clearCatchUpSummary();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showCatchUpSummaryDialog(
        context: context,
        result: summary,
        tileValuesById: widget.viewModel.tileValuesById,
      );
      _showingCatchUpDialog = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = widget.themeMode == ThemeMode.dark;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        return Scaffold(
          appBar: AppBar(
            title: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                _titles[_selectedIndex],
                key: ValueKey(_titles[_selectedIndex]),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            actions: [
              IconButton(
                key: const Key('reminders_bell_btn'),
                tooltip: vm.remindersEnabled
                    ? (vm.isTodayReminderPaused
                          ? 'Reminders paused for today'
                          : 'Hourly reminders active')
                    : 'Reminders off',
                onPressed: () => showRemindersSheet(
                  context: context,
                  viewModel: vm,
                ),
                icon: Icon(
                  !vm.remindersEnabled
                      ? Icons.notifications_off_outlined
                      : (vm.isTodayReminderPaused
                            ? Icons.notifications_paused_rounded
                            : Icons.notifications_active_rounded),
                  color: !vm.remindersEnabled
                      ? p.textSecondary
                      : (vm.isTodayReminderPaused
                            ? p.accentBright
                            : const Color(0xFFF59E0B)),
                ),
              ),
              IconButton(
                tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                onPressed: widget.onToggleTheme,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      RotationTransition(turns: anim, child: child),
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    key: ValueKey(isDark),
                    color: p.accentBright,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: vm.isLoading
              ? const Center(child: CircularProgressIndicator())
              : vm.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(vm.error!, textAlign: TextAlign.center),
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: KeyedSubtree(
                    key: ValueKey(_selectedIndex),
                    child: switch (_selectedIndex) {
                      0 => DashboardScreen(
                        viewModel: vm,
                        onNavigateToGrid: () =>
                            setState(() => _selectedIndex = 1),
                        onNavigateToCalculator: () =>
                            setState(() => _selectedIndex = 3),
                      ),
                      1 => GridScreen(viewModel: vm),
                      2 => DailyTrackerScreen(viewModel: vm),
                      _ => CalculatorScreen(viewModel: vm),
                    },
                  ),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) =>
                setState(() => _selectedIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Grid',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_rounded),
                selectedIcon: Icon(Icons.checklist_rounded),
                label: 'Tracker',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                selectedIcon: Icon(Icons.calculate_rounded),
                label: 'Calculator',
              ),
            ],
          ),
        );
      },
    );
  }
}
