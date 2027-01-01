import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/savings_day.dart';

/// Abstraction for scheduling and pausing daily hourly savings reminders.
abstract class SavingsReminderScheduler {
  Future<void> init();
  Future<void> syncHourlyReminders({
    required List<SavingsDay> days,
    required SavingsDay todayDay,
    required Set<DateTime> coveredDates,
    required bool enabled,
    DateTime? nowOverride,
  });
}

/// Schedules hourly local notifications even when the app is closed,
/// and pauses remaining reminders for today once today's savings are logged.
class NotificationService implements SavingsReminderScheduler {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'savings_hourly_reminders';
  static const _channelName = 'Hourly Savings Reminders';
  static const _channelDescription =
      'Hourly reminders to log your daily savings before midnight';

  static const _baseId = 1000;
  static const _maxDaysAhead = 3; // Today + next 2 days

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> init() async {
    if (_initialized || !_isMobilePlatform) return;
    try {
      tz_data.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(settings: initSettings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();

      _initialized = true;
    } catch (_) {
      // Never block app startup if notification permissions/channels fail.
    }
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    ),
    iOS: DarwinNotificationDetails(),
  );

  @override
  Future<void> syncHourlyReminders({
    required List<SavingsDay> days,
    required SavingsDay todayDay,
    required Set<DateTime> coveredDates,
    required bool enabled,
    DateTime? nowOverride,
  }) async {
    if (!_isMobilePlatform) return;
    if (!_initialized) {
      await init();
    }
    if (!_initialized) return;

    try {
      // Clear all pending slots across today + upcoming days.
      for (var dayOffset = 0; dayOffset < _maxDaysAhead; dayOffset++) {
        for (var hour = 0; hour < 24; hour++) {
          await _plugin.cancel(id: _baseId + (dayOffset * 100) + hour);
        }
      }

      if (!enabled) return;

      final now = nowOverride ?? DateTime.now();

      for (var dayOffset = 0; dayOffset < _maxDaysAhead; dayOffset++) {
        final dayIndex = (todayDay.dayNumber - 1) + dayOffset;
        if (dayIndex < 0 || dayIndex >= days.length) continue;

        final targetDay = days[dayIndex];
        final normalizedDate = DateTime(
          targetDay.date.year,
          targetDay.date.month,
          targetDay.date.day,
        );
        // No reminders for any covered day (paid, split-covered, or auto-covered).
        if (targetDay.isSaved || coveredDates.contains(normalizedDate)) continue;

        final targetDate = now.add(Duration(days: dayOffset));
        final startHour = dayOffset == 0 ? now.hour + 1 : 8;

        for (var hour = startHour; hour <= 23; hour++) {
          final scheduledLocal = DateTime(
            targetDate.year,
            targetDate.month,
            targetDate.day,
            hour,
            0,
          );
          if (!scheduledLocal.isAfter(now)) continue;

          final tzTime = tz.TZDateTime.from(scheduledLocal, tz.UTC);
          final id = _baseId + (dayOffset * 100) + hour;
          final title = dayOffset == 0
              ? 'Log Today\'s Savings (Day ${targetDay.dayNumber})'
              : 'Day ${targetDay.dayNumber} Savings Reminder';
          final body =
              'Save ₹${targetDay.targetAmount.toInt()} before midnight — past days lock automatically!';

          try {
            await _plugin.zonedSchedule(
              id: id,
              title: title,
              body: body,
              scheduledDate: tzTime,
              notificationDetails: _details,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
          } catch (_) {
            await _plugin.zonedSchedule(
              id: id,
              title: title,
              body: body,
              scheduledDate: tzTime,
              notificationDetails: _details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
          }
        }
      }
    } catch (_) {
      // Fail gracefully if OS denies alarm scheduling.
    }
  }
}
