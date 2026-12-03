import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'core/api_client.dart';
import 'core/notification_service.dart';
import 'features/attendance/providers/attendance_history_provider.dart';
import 'features/attendance/providers/attendance_provider.dart';
import 'features/auth/pages/login_page.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/logbook/providers/logbook_provider.dart';
import 'features/micro_skill/providers/micro_skill_provider.dart';
import 'features/navigation/main_navigation.dart';
import 'features/sharing_session/providers/sharing_session_provider.dart';
import 'shared/providers/user_scoped_provider.dart';
import 'shared/theme/app_theme.dart';
import 'shared/widgets/m_ui.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  tz.initializeTimeZones();
  final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    await NotificationService.init();
  } catch (e) {
    debugPrint('Firebase init failed (maybe missing google-services.json): $e');
  }

  await initializeDateFormatting('id', null);

  ApiClient.init();

  runApp(const MyApp());
}

/// Provider fitur yang datanya milik akun yang sedang login. Datanya
/// dikosongkan otomatis setiap kali sesi login berganti (lihat
/// [UserScopedProvider]). Token dipakai sebagai penanda sesi karena selalu
/// berubah saat login/logout, tidak bergantung pada isi data user.
ChangeNotifierProxyProvider<AuthProvider, T> _userScoped<T extends UserScopedProvider>(
  T Function() create,
) {
  return ChangeNotifierProxyProvider<AuthProvider, T>(
    create: (_) => create(),
    update: (_, auth, provider) => provider!..bindUser(auth.token),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..checkAuthStatus()),
        _userScoped(AttendanceProvider.new),
        _userScoped(AttendanceHistoryProvider.new),
        _userScoped(LogbookProvider.new),
        _userScoped(MicroSkillProvider.new),
        _userScoped(SharingSessionProvider.new),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'SIMAGANG Absensi',
        debugShowCheckedModeBanner: false,
        theme: getAppTheme(),
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.isLoading && !auth.isAuthenticated) {
              return const Scaffold(
                backgroundColor: AppColors.hero,
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandTitle(logoSize: 90),
                      SizedBox(height: 28),
                      SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)),
                    ],
                  ),
                ),
              );
            }
            return auth.isAuthenticated
                ? const MainNavigation()
                : const LoginPage();
          },
        ),
      ),
    );
  }
}
