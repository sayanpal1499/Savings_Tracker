import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/savings_day.dart';

/// Abstraction for scheduling and pausing daily hourly savings reminders.
abstract class SavingsReminderScheduler {
  Future<void> init();
  Future<void> syncHourlyReminders({
    required SavingsDay todayDay,
    required SavingsDay? tomorrowDay,
    required bool enabled,
    DateTime? nowOverride,
  });
  Future<void> sendTestNotification();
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

  static const _todayBaseId = 1000;
  static const _tomorrowBaseId = 2000;

  @override
  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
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
    required SavingsDay todayDay,
    required SavingsDay? tomorrowDay,
    required bool enabled,
    DateTime? nowOverride,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await init();
    }

    // Clear all pending today + tomorrow reminder slots cleanly.
    for (var hour = 0; hour < 24; hour++) {
      await _plugin.cancel(id: _todayBaseId + hour);
      await _plugin.cancel(id: _tomorrowBaseId + hour);
    }

    if (!enabled) return;

    final now = nowOverride ?? DateTime.now();

    // If today is NOT logged yet, schedule hourly reminders for remaining hours today.
    if (!todayDay.isSaved) {
      for (var hour = now.hour + 1; hour <= 23; hour++) {
        final scheduledLocal = DateTime(now.year, now.month, now.day, hour, 0);
        if (!scheduledLocal.isAfter(now)) continue;

        final tzTime = tz.TZDateTime.from(scheduledLocal, tz.UTC);
        await _plugin.zonedSchedule(
          id: _todayBaseId + hour,
          title: 'Log Today\'s Savings (Day ${todayDay.dayNumber})',
          body:
              'Save ₹${todayDay.targetAmount.toInt()} before midnight — past days lock automatically!',
          scheduledDate: tzTime,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }

    // Pre-schedule tomorrow's hourly reminders (08:00..23:00) so they fire
    // even if the user doesn't open the app tomorrow morning.
    if (tomorrowDay != null && !tomorrowDay.isSaved) {
      final tomorrow = now.add(const Duration(days: 1));
      for (var hour = 8; hour <= 23; hour++) {
        final scheduledLocal = DateTime(
          tomorrow.year,
          tomorrow.month,
          tomorrow.day,
          hour,
          0,
        );
        final tzTime = tz.TZDateTime.from(scheduledLocal, tz.UTC);
        await _plugin.zonedSchedule(
          id: _tomorrowBaseId + hour,
          title: 'Day ${tomorrowDay.dayNumber} Savings Reminder',
          body:
              'Today\'s goal is ₹${tomorrowDay.targetAmount.toInt()}. Tap to log your savings!',
          scheduledDate: tzTime,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  @override
  Future<void> sendTestNotification() async {
    if (kIsWeb) return;
    if (!_initialized) {
      await init();
    }
    await _plugin.show(
      id: 9999,
      title: 'Savings Reminder Active',
      body:
          'Hourly reminders are enabled! They pause automatically once you log today\'s savings.',
      notificationDetails: _details,
    );
  }
}
