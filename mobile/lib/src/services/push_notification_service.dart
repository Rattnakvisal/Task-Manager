import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String realtimeAlertChannelId = 'workmind_realtime_alerts';
const String _notificationIcon = 'ic_work_mind_notification';
const String realtimeAlertChannelName = 'Work-Mind Real-Time Alerts';
const String realtimeAlertChannelDescription =
    'Instant alerts for task updates, AI tasks, and due reminders.';

class RealtimeAlertEvent {
  const RealtimeAlertEvent({
    required this.title,
    required this.body,
    this.event = 'task_created',
    this.taskId,
    this.notificationId = '',
    this.source = 'system',
    this.tapped = false,
  });

  factory RealtimeAlertEvent.fromRemoteMessage(
    RemoteMessage message, {
    required bool tapped,
  }) {
    final data = message.data;
    final rawTaskId = data['task_id'];
    final taskId = rawTaskId is int
        ? rawTaskId
        : int.tryParse('${rawTaskId ?? ''}');
    final title =
        message.notification?.title ??
        (data['title']?.toString().isNotEmpty == true
            ? data['title'].toString()
            : 'Work-Mind Alert');
    final body =
        message.notification?.body ??
        (data['body']?.toString().isNotEmpty == true
            ? data['body'].toString()
            : 'You have a new task notification.');

    return RealtimeAlertEvent(
      title: title,
      body: body,
      event: data['event']?.toString() ?? 'task_created',
      taskId: taskId,
      notificationId: data['notification_id']?.toString() ?? '',
      source: data['source']?.toString() ?? 'system',
      tapped: tapped,
    );
  }

  final String title;
  final String body;
  final String event;
  final int? taskId;
  final String notificationId;
  final String source;
  final bool tapped;

  Map<String, dynamic> toPayloadMap() => {
    'title': title,
    'body': body,
    'event': event,
    'task_id': taskId,
    'notification_id': notificationId,
    'source': source,
  };
}

abstract class PushNotificationBridge {
  Stream<RealtimeAlertEvent> get onAlert;
  Stream<String> get onTokenRefresh;
  String? get currentToken;
  bool get isInitialized;

  Future<void> initialize();
  Future<String?> getToken();
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  });
  Future<void> dispose();
}

class NoopPushNotificationService implements PushNotificationBridge {
  @override
  Stream<RealtimeAlertEvent> get onAlert => const Stream.empty();

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  String? get currentToken => null;

  @override
  bool get isInitialized => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {}

  @override
  Future<void> dispose() async {}
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('Firebase background init skipped: $error');
  }
}

class FirebasePushNotificationService implements PushNotificationBridge {
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<RealtimeAlertEvent> _alertController =
      StreamController<RealtimeAlertEvent>.broadcast();
  final StreamController<String> _tokenController =
      StreamController<String>.broadcast();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;
  StreamSubscription<String>? _onTokenSub;

  String? _currentToken;
  bool _initialized = false;
  bool _firebaseReady = false;
  Future<void>? _initializing;
  Future<void>? _localInitializing;

  @override
  Stream<RealtimeAlertEvent> get onAlert => _alertController.stream;

  @override
  Stream<String> get onTokenRefresh => _tokenController.stream;

  @override
  String? get currentToken => _currentToken;

  @override
  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() => _initializing ??= _doInitialize();

  Future<void> _doInitialize() async {
    if (_initialized) return;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      _initialized = true;
      return;
    }

    try {
      await _ensureLocalNotifications();
    } catch (error) {
      debugPrint('Local notifications setup failed: $error');
    }

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _onMessageSub = FirebaseMessaging.onMessage.listen(_handleForegroundPush);
      _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _emitAlert(RealtimeAlertEvent.fromRemoteMessage(message, tapped: true));
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _emitAlert(
          RealtimeAlertEvent.fromRemoteMessage(initialMessage, tapped: true),
        );
      }

      // ignore: deprecated_member_use
      _onTokenSub = messaging.onTokenRefresh.listen((token) {
        _currentToken = token;
        if (!_tokenController.isClosed) {
          _tokenController.add(token);
        }
      });

      await getToken();
    } catch (error) {
      debugPrint('Firebase Messaging setup skipped: $error');
    } finally {
      _initialized = true;
    }
  }

  Future<void> _ensureLocalNotifications() =>
      _localInitializing ??= _initializeLocalNotifications();

  Future<void> _initializeLocalNotifications() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    const androidSettings = AndroidInitializationSettings(_notificationIcon);
    const settings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        _handleLocalNotificationTap(response.payload);
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          realtimeAlertChannelId,
          realtimeAlertChannelName,
          description: realtimeAlertChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      // Local alerts also need Android 13+ permission when Firebase is offline
      // or unavailable; requesting it must not depend on Firebase setup.
      await androidPlugin.requestNotificationsPermission();
    }

    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      _handleLocalNotificationTap(launchDetails?.notificationResponse?.payload);
    }
  }

  @override
  Future<String?> getToken() async {
    if (!_firebaseReady) return _currentToken;
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        _currentToken = token.trim();
      }
      return _currentToken;
    } catch (error) {
      debugPrint('FCM getToken failed: $error');
      return _currentToken;
    }
  }

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _ensureLocalNotifications();
      final notificationId = payload?['notification_id']?.toString() ?? '';
      final idSeed = notificationId.isEmpty
          ? '${DateTime.now().microsecondsSinceEpoch}'
          : notificationId;
      final id = idSeed.hashCode & 0x7fffffff;

      await _localNotifications.show(
        id: id == 0 ? 1 : id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            realtimeAlertChannelId,
            realtimeAlertChannelName,
            channelDescription: realtimeAlertChannelDescription,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
        ),
        payload: payload == null ? null : jsonEncode(payload),
      );
    } catch (error) {
      debugPrint('Failed to show local notification: $error');
    }
  }

  void _handleForegroundPush(RemoteMessage message) =>
      _emitAlert(RealtimeAlertEvent.fromRemoteMessage(message, tapped: false));

  void _handleLocalNotificationTap(String? rawPayload) {
    if (rawPayload == null || rawPayload.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map) {
        final data = Map<String, dynamic>.from(decoded);
        final rawTaskId = data['task_id'];
        _emitAlert(
          RealtimeAlertEvent(
            title: data['title']?.toString() ?? 'Work-Mind Alert',
            body: data['body']?.toString() ?? '',
            event: data['event']?.toString() ?? 'task_created',
            taskId: rawTaskId is int
                ? rawTaskId
                : int.tryParse('${rawTaskId ?? ''}'),
            notificationId: data['notification_id']?.toString() ?? '',
            source: data['source']?.toString() ?? 'system',
            tapped: true,
          ),
        );
      }
    } catch (_) {
      // Ignore malformed payloads.
    }
  }

  void _emitAlert(RealtimeAlertEvent event) {
    if (!_alertController.isClosed) {
      _alertController.add(event);
    }
  }

  @override
  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onOpenedSub?.cancel();
    await _onTokenSub?.cancel();
    await _alertController.close();
    await _tokenController.close();
  }
}
