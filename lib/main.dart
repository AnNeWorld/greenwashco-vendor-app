import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/theme/app_theme.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/views/login_view.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/views/onboarding_view.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/views/status_view.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:greenwashco_vendor/core/notifications/notification_manager.dart';
import 'package:geocoding/geocoding.dart';
import 'firebase_options.dart';

// Background FCM handler — runs in a separate Dart isolate when app is
// terminated or in background. Must be a top-level function.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Required: plugins need the binding initialised in a background isolate.
  WidgetsFlutterBinding.ensureInitialized();

  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  debugPrint(
    '📨 Background/terminated FCM: notification=${message.notification?.title} '
    'data=${message.data}',
  );

  final plugin = FlutterLocalNotificationsPlugin();

  // Minimal init — no tap-response callbacks needed in this isolate.
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('app_icon'),
    ),
  );

  // Always create the channel first — this is critical when the app has never
  // been opened (channel not yet created by NotificationManager.initialize).
  // If the channel doesn't exist when Android auto-displays a `notification`
  // field message, it silently falls back to a low-importance default channel
  // and the heads-up banner / custom sound never plays.
  final androidPlugin = plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      'greenwashco_high_importance',
      'GreenWashCo Vendor Notifications',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('order_bell'),
      enableVibration: true,
      enableLights: true,
    ),
  );

  // Messages that carry a `notification` field are auto-shown by the Android
  // OS using the channel we just ensured exists — no extra work needed.
  if (message.notification != null) return;

  // Data-only messages (no `notification` field) are NOT auto-shown by the OS
  // in either background or terminated state — we must show them ourselves.
  final title =
      message.data['title'] ??
      message.data['message_title'] ??
      'New Order Received! 🛍️';
  final body =
      message.data['body'] ??
      message.data['message_body'] ??
      message.data['message'] ??
      'A new order is waiting for your confirmation.';

  await plugin.show(
    DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
    title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'greenwashco_high_importance',
        'GreenWashCo Vendor Notifications',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('order_bell'),
        enableVibration: true,
        visibility: NotificationVisibility.public,
        icon: 'app_icon',
      ),
    ),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await setLocaleIdentifier("en_US");
  } catch (e) {
    debugPrint("Warning: Could not set geocoding locale: $e");
  }
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint("Warning: Could not load .env file: $e");
  }

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint("Warning: Firebase initialization error: $e");
  }

  final container = ProviderContainer();
  try {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint("Warning: Could not set background messaging handler: $e");
  }

  try {
    await NotificationManager.initialize(container);
  } catch (e) {
    debugPrint("Warning: Could not initialize NotificationManager: $e");
  }

  runApp(
    UncontrolledProviderScope(container: container, child: const VendorApp()),
  );
}

class VendorApp extends ConsumerWidget {
  const VendorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      navigatorKey: NotificationManager.navigatorKey,
      title: 'GreenWashCo Vendor',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: _getHomeRoute(authState),
    );
  }

  Widget _getHomeRoute(AuthState state) {
    switch (state.status) {
      case AuthStatus.unknown:
        return const Scaffold(backgroundColor: AppColors.scaffoldBg);
      case AuthStatus.loading:
        // When a login attempt is in-progress (no user yet), keep the LoginView
        // alive so the entered fields and error state are preserved.
        if (state.user == null) return const LoginView();
        return const Scaffold(backgroundColor: AppColors.scaffoldBg);

      case AuthStatus.authenticated:
        final userStatus = state.user?.status;
        if (userStatus == 'approved' || userStatus == null) {
          return const MainView();
        }
        if (userStatus == 'draft') {
          return const OnboardingView();
        }
        return const StatusView(); // under_review | rejected

      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        return const LoginView();
    }
  }
}
