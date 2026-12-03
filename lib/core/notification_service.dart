import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'api_client.dart';
import 'constants.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static const String _defaultIcon = '@mipmap/ic_launcher';

  static const int _reminderBaseId = 1001;

  static Future<void> init() async {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _sendTokenToServer(token);

    FirebaseMessaging.instance.onTokenRefresh
        .listen((newToken) => _sendTokenToServer(newToken));

    const initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initializationSettingsDarwin = DarwinInitializationSettings();
    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );
    await _localNotifications.initialize(initializationSettings);

    // Buat notification channel secara eksplisit
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'simagang_reminder_v3',
          'Peringatan Absensi',
          description: 'Peringatan penting untuk absensi',
          importance: Importance.max,
        ),
      );

      // Request exact alarm permission (Android 13+)
      await androidPlugin.requestExactAlarmsPermission();
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showLocalNotification(
        message.notification?.title ?? '',
        message.notification?.body ?? '',
      );
    });
  }

  static Future<void> _sendTokenToServer(String token) async {
    try {
      await ApiClient.instance.post(
        ApiConstants.fcmToken,
        data: {'fcm_token': token},
      );
    } catch (_) {}
  }

  /// Jadwalkan notifikasi check-in harian untuk setiap hari kerja (Senin-Jumat)
  /// jam 08:00 WITA. Menggunakan zonedSchedule yang berjalan di level OS
  /// (AlarmManager di Android), sehingga tetap muncul meskipun app ditutup.
  static Future<void> scheduleDailyCheckInReminder() async {
    final wita = tz.getLocation('Asia/Makassar');
    final now = tz.TZDateTime.now(wita);

    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'simagang_reminder_v3',
        'Peringatan Absensi',
        channelDescription: 'Peringatan penting untuk absensi',
        importance: Importance.max,
        priority: Priority.high,
        icon: _defaultIcon,
        visibility: NotificationVisibility.public,
        enableVibration: true,
        playSound: true,
        styleInformation: BigTextStyleInformation(
          'Segera lakukan check-in sebelum batas waktu!\n'
          'Batas check-in: 12:00 WITA',
          contentTitle: 'Jangan Lupa Check-In! 📋',
          summaryText: 'SIMAGANG Absensi',
        ),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    // Jadwalkan untuk setiap hari kerja (Senin=1 s/d Jumat=5)
    for (int weekday = DateTime.monday; weekday <= DateTime.friday; weekday++) {
      final int notifId = _reminderBaseId + weekday - 1;

      // Cari tanggal berikutnya yang jatuh pada hari kerja ini, jam 08:00
      var scheduledDate = tz.TZDateTime(
        wita,
        now.year,
        now.month,
        now.day,
        8,
        0,
      );

      // Geser ke hari yang sesuai
      while (scheduledDate.weekday != weekday) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      // Jika sudah lewat untuk minggu ini, jadwalkan minggu depan
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }

      try {
        await _localNotifications.zonedSchedule(
          notifId,
          'Jangan Lupa Check-In! 📋',
          'Segera lakukan check-in sebelum batas waktu 12:00 WITA',
          scheduledDate,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
        debugPrint(
            'Scheduled check-in reminder: id=$notifId, weekday=$weekday, '
            'next=${scheduledDate.toIso8601String()}');
      } catch (e) {
        debugPrint('Failed to schedule notification id=$notifId: $e');
      }
    }
  }

  /// Batalkan notifikasi reminder check-in untuk HARI INI saja.
  /// Jadwal untuk hari kerja lain tetap aktif sehingga notifikasi
  /// tetap muncul besok walau user tidak membuka app.
  static Future<void> cancelCheckInReminder() async {
    final now = DateTime.now();
    final todayWeekday = now.weekday; // 1=Monday ... 7=Sunday
    if (todayWeekday >= DateTime.monday && todayWeekday <= DateTime.friday) {
      final int notifId = _reminderBaseId + todayWeekday - 1;
      await _localNotifications.cancel(notifId);
      debugPrint('Cancelled check-in reminder for today (weekday=$todayWeekday, id=$notifId)');
    }
  }

  /// Tampilkan notifikasi lokal untuk pesan Firebase yang masuk saat app terbuka
  static Future<void> _showLocalNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'simagang_channel',
      'Simagang Notifications',
      importance: Importance.max,
      priority: Priority.high,
      icon: _defaultIcon,
    );
    const darwinDetails = DarwinNotificationDetails();
    const platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _localNotifications.show(
      0,
      title,
      body,
      platformDetails,
    );
  }
}
