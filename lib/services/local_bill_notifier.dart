import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/currency.dart';
import '../core/format.dart';
import '../models/models.dart';
import 'bill_notifier.dart';

class LocalBillNotifier implements BillNotifier {
  LocalBillNotifier({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  @override
  Future<void> init({void Function(String? payload)? onTap}) async {
    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_wallet'),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onTap?.call(response.payload);
        },
      );
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        onTap?.call(launch?.notificationResponse?.payload);
      }
    } catch (_) {
      _ready = false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> sync(AppData data) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      if (!data.settings.notificationsEnabled) return;
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'bills',
          'Bill reminders',
          channelDescription: 'Reminders for upcoming bills',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_wallet',
        ),
      );
      final now = DateTime.now();
      var scheduled = 0;
      for (final bill in data.bills) {
        if (scheduled >= 40) break;
        final when = _nextReminder(bill, now);
        if (when == null) continue;
        await _plugin.zonedSchedule(
          id: bill.id.hashCode & 0x7fffffff,
          title: bill.name,
          body:
              '${formatAmount(data.settings.currencyCode, bill.amount)} is due ${formatDay(bill.dueDate)}.',
          scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'bills',
        );
        scheduled += 1;
      }
    } catch (_) {}
  }

  DateTime? _nextReminder(BillReminder bill, DateTime now) {
    var due = DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day, 9);
    if (due.isAfter(now)) return due;
    if (!bill.recurringMonthly) return null;
    due = DateTime(
      addMonths(bill.dueDate, 1).year,
      addMonths(bill.dueDate, 1).month,
      addMonths(bill.dueDate, 1).day,
      9,
    );
    if (!due.isAfter(now)) return null;
    return due;
  }
}
