import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/core/storage/secure_storage_service.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/src/features/orders/presentation/controllers/orders_controller.dart';
import 'package:greenwashco_vendor/src/features/notifications/presentation/controllers/notification_controller.dart';
import 'package:greenwashco_vendor/src/features/notifications/presentation/views/notification_view.dart';

/// Top-level handler for local notification taps when the app is in the
/// background. Must be a top-level function annotated with vm:entry-point.
/// On iOS this runs on the main isolate; on Android it runs in a background
/// isolate where navigation is not available, so we only handle iOS routing.
@pragma('vm:entry-point')
void _onBackgroundLocalNotificationResponse(NotificationResponse response) {
  final payload = response.payload;
  if (payload == null || payload.isEmpty) return;
  final container = NotificationManager._container;
  if (container == null) return;
  NotificationManager._handleNotificationTap(payload, container);
}

class NotificationManager {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Kept so the top-level background handler can access the container.
  static ProviderContainer? _container;

  static Future<void> initialize(ProviderContainer container) async {
    _container = container;
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('app_icon');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _handleNotificationTap(payload, container);
        }
      },
      onDidReceiveBackgroundNotificationResponse:
          _onBackgroundLocalNotificationResponse,
    );

    // Register high-importance notification channel for Android
    if (!kIsWeb) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'greenwashco_high_importance', // Channel ID matching manifest default channel
        'GreenWashCo Vendor Notifications', // Channel Name
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('order_bell'),
        enableVibration: true,
        enableLights: true,
      );

      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(channel);

        // Explicitly request notification permission on Android 13+
        final isEnabled = await androidImplementation.areNotificationsEnabled();
        if (isEnabled == false || isEnabled == null) {
          await androidImplementation.requestNotificationsPermission();
        }
      }

      // Explicitly request notification permission on iOS
      final IOSFlutterLocalNotificationsPlugin? iosImplementation =
          _localNotifications
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >();
      if (iosImplementation != null) {
        await iosImplementation.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    }

    // Request permissions via Firebase (covers general push notifications)
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    // On iOS, FCM suppresses the native notification UI while the app is in
    // the foreground unless this is explicitly enabled. The onMessage listener
    // still fires, but without this the banner/sound never appears on device.
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get FCM Token and register with backend
    if (!kIsWeb) {
      try {
        final token = await messaging.getToken().timeout(const Duration(seconds: 15));
        debugPrint("FCM TOKEN: $token");
        if (token != null) {
          // Register immediately — auth check happens inside registerFcmToken
          await registerFcmToken(token, container);
        }
      } catch (e) {
        debugPrint("FCM TOKEN ERROR: $e");
      }
    }

    // Listen to token refreshes/rotations
    messaging.onTokenRefresh.listen((token) {
      registerFcmToken(token, container);
    });

    // Listen to auth controller changes to register FCM token immediately upon login
    container.listen<AuthState>(authControllerProvider, (previous, next) async {
      if (next.status == AuthStatus.authenticated &&
          previous?.status != AuthStatus.authenticated) {
        try {
          final token = await messaging.getToken().timeout(const Duration(seconds: 15));
          if (token != null) {
            await registerFcmToken(token, container);
          }
        } catch (e) {
          debugPrint("FCM LOGIN TOKEN GET ERROR: $e");
        }
      }
    }, fireImmediately: false);

    // Handle incoming messages in foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      String? title;
      String? body;

      if (message.notification != null) {
        title = message.notification?.title;
        body = message.notification?.body;
      } else if (message.data.isNotEmpty) {
        title = message.data['title'] ?? message.data['message_title'];
        body =
            message.data['body'] ??
            message.data['message_body'] ??
            message.data['message'];
      }

      String? payload;
      final msgType = message.data['type'];
      final msgId = message.data['id'];
      if (msgType != null && msgId != null && msgId.isNotEmpty) {
        payload = '$msgType:$msgId';
      } else if (msgType != null) {
        payload = msgType;
      }

      if (title != null || body != null) {
        showCustomNotification(title ?? '', body ?? '', payload: payload);
      }

      // Refresh order list so new orders appear without manual pull-to-refresh.
      // This is the fallback for when the socket event is missed or socket is
      // temporarily disconnected. The refresh guard (isLoading check) prevents
      // duplicate requests if the socket already triggered one first.
      try {
        container.read(ordersControllerProvider.notifier).refresh();
      } catch (_) {}
      // Also refresh the notification badge count so the bell icon updates
      // immediately for non-order push notifications.
      try {
        container.read(notificationControllerProvider.notifier).refresh();
      } catch (_) {}
    });

    // Handle tapping notification when app is in background but still running
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (message.data.isNotEmpty) {
        final type = message.data['type'];
        final id = message.data['id'];
        if (type == null) return;
        final payload = (id != null && id.isNotEmpty) ? '$type:$id' : type;
        _handleNotificationTap(payload, container);
      }
    });

    // Check if app was opened from a completely terminated state via a notification tap
    messaging.getInitialMessage().then((RemoteMessage? message) {
      if (message != null && message.data.isNotEmpty) {
        final type = message.data['type'];
        final id = message.data['id'];
        if (type == null) return;
        final payload = (id != null && id.isNotEmpty) ? '$type:$id' : type;
        Future.delayed(const Duration(seconds: 2), () {
          _handleNotificationTap(payload, container);
        });
      }
    });
  }

  static Future<void> showCustomNotification(
    String title,
    String body, {
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'greenwashco_high_importance', // Must match the channel ID registered above
          'GreenWashCo Vendor Notifications',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound('order_bell'),
          icon: 'app_icon',
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.alarm,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'order_bell.mp3',
      ),
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Registers the FCM device token with the backend.
  ///
  /// POST /notifications/register-token
  /// Headers: Content-Type: application/json, Authorization: Bearer {jwt}
  /// Body: { "fcmToken": "{firebase_token}" }
  static Future<void> registerFcmToken(
    String fcmToken,
    ProviderContainer container,
  ) async {
    try {
      final storage = container.read(storageServiceProvider);
      final jwtToken = await storage.getAccessToken();

      if (jwtToken == null || jwtToken.isEmpty) {
        debugPrint('⚠️ FCM registration skipped — user not logged in yet');
        return;
      }

      final client = container.read(apiClientProvider);
      final response = await client.postWithHeaders(
        '/notifications/register-token',
        data: {'fcmToken': fcmToken},
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $jwtToken',
        },
      );
      debugPrint('✅ FCM token registered with backend. Token: ${fcmToken.substring(0, 20)}... Response: $response');
    } catch (e) {
      debugPrint('❌ FCM token registration FAILED: $e');
      debugPrint('   Token was: ${fcmToken.substring(0, 20)}...');
    }
  }

  static void _handleNotificationTap(
    String payload,
    ProviderContainer container,
  ) {
    try {
      final parts = payload.split(':');
      if (parts.length >= 2) {
        final type = parts[0].toUpperCase(); // normalise case

        if (type == 'ORDER') {
          // Switch bottom nav to Orders tab (index 1)
          container.read(mainNavIndexProvider.notifier).setIndex(1);
          // Refresh orders list
          container.read(ordersControllerProvider.notifier).refresh();
        } else if (type == 'NOTIFICATION') {
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => const NotificationView()),
          );
        }
      } else if (payload.toUpperCase() == 'NOTIFICATION') {
        navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => const NotificationView()),
        );
      }
    } catch (e) {
      debugPrint('Error handling notification tap: $e');
    }
  }
}
