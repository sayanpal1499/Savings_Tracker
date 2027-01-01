import 'package:flutter/material.dart';

import '../../features/savings/view_models/savings_view_model.dart';
import '../theme/app_theme.dart';

/// Modal sheet showing hourly reminder status (active vs. paused for today)
/// and allowing the user to toggle reminders or send a test notification.
Future<void> showRemindersSheet({
  required BuildContext context,
  required SavingsViewModel viewModel,
}) {
  final p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final enabled = viewModel.remindersEnabled;
        final pausedToday = viewModel.isTodayReminderPaused;

        final String statusText;
        final IconData statusIcon;
        final Color statusColor;
        if (!enabled) {
          statusText = 'Hourly reminders are turned off.';
          statusIcon = Icons.notifications_off_outlined;
          statusColor = p.textSecondary;
        } else if (pausedToday) {
          statusText =
              'Paused for today — you\'ve already logged today\'s savings! Reminders resume tomorrow.';
          statusIcon = Icons.notifications_paused_rounded;
          statusColor = p.accentBright;
        } else {
          statusText =
              'Active — you\'ll be reminded every hour until you log today\'s savings.';
          statusIcon = Icons.notifications_active_rounded;
          statusColor = const Color(0xFFF59E0B);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Hourly Savings Reminders',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Enable Hourly Alerts',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Runs even when the app is closed',
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
                activeTrackColor: p.accent,
                value: enabled,
                onChanged: (val) => viewModel.setRemindersEnabled(val),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('send_test_notification_btn'),
                onPressed: enabled
                    ? () async {
                        await viewModel.sendTestNotification();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Test notification sent!'),
                              backgroundColor: p.accent,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('Send Test Notification'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
