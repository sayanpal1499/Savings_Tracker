import 'package:flutter/material.dart';

import 'data/repositories/savings_repository.dart';
import 'ui/core/theme/app_theme.dart';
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
class SavingsTrackerApp extends StatelessWidget {
  const SavingsTrackerApp({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '365 Savings Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeShell(viewModel: viewModel),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.viewModel});

  final SavingsViewModel viewModel;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'Savings Dashboard',
    '1–365 Savings Grid',
    'Daily Tracker',
    'Savings Calculator',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _titles[_selectedIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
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
              : IndexedStack(
                  index: _selectedIndex,
                  children: [
                    DashboardScreen(
                      viewModel: vm,
                      onNavigateToGrid: () =>
                          setState(() => _selectedIndex = 1),
                    ),
                    GridScreen(viewModel: vm),
                    DailyTrackerScreen(viewModel: vm),
                    CalculatorScreen(viewModel: vm),
                  ],
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            indicatorColor: AppColors.mintSurface,
            onDestinationSelected: (idx) =>
                setState(() => _selectedIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard, color: AppColors.forestDark),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view, color: AppColors.forestDark),
                label: '1-365 Grid',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_rounded),
                selectedIcon: Icon(Icons.checklist_rounded, color: AppColors.forestDark),
                label: 'Tracker',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                selectedIcon: Icon(Icons.calculate, color: AppColors.forestDark),
                label: 'Calculator',
              ),
            ],
          ),
        );
      },
    );
  }
}
