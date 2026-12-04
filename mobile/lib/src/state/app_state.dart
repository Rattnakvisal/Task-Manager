import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/task.dart';
import '../models/task_alert.dart';
import '../models/task_reminder.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/push_notification_service.dart';
import '../services/session_store.dart';
import 'focus_session.dart';
import 'focus_timer.dart';
import 'streak_manager.dart';

class AppState extends ChangeNotifier {
  AppState(
    this.api,
    this.store, {
    DateTime Function()? now,
    PushNotificationBridge? pushNotifications,
    this.enableRealtimePolling = false,
  }) : pushNotifications = pushNotifications ?? NoopPushNotificationService(),
       focus = FocusSession(store, timer: FocusTimer(now: now)),
       streak = StreakManager(store, now: now) {
    streak.addListener(_emit);
    focus.addListener(_focusChanged);
    _alertSub = this.pushNotifications.onAlert.listen(_handlePushAlert);
    _tokenSub = this.pushNotifications.onTokenRefresh.listen((token) {
      if (!_disposed && user != null) {
        unawaited(syncDeviceToken(tokenOverride: token));
      }
    });
  }
  final PushNotificationBridge pushNotifications;
  final bool enableRealtimePolling;
  final FocusSession focus;
  final StreakManager streak;
  final ApiClient api;
  final SessionStore store;
  AppUser? user;
  List<Task> _tasks = const [];
  List<Task> get tasks => _tasks;
  set tasks(List<Task> value) {
    _tasks = value;
    hasLoadedTasks = true;
    _emit();
  }

  List<TaskAlert> _alerts = const [];
  List<TaskAlert> get alerts => _alerts;
  List<TaskReminder> _reminders = const [];
  List<TaskReminder> get reminders => _reminders;
  bool get loadingAlerts => _alertsRequest != null;
  bool get hasInboxSnapshot => _hasInboxSnapshot;
  bool get hasOlderAlerts => _nextAlertCursor != null;
  String? inboxError;
  int unreadAlertCount = 0;
  int unreadReminderCount = 0;
  bool fcmConfigured = false;
  int registeredDeviceCount = 0;
  String? get fcmToken => pushNotifications.currentToken;

  final _incomingAlertController =
      StreamController<RealtimeAlertEvent>.broadcast();
  Stream<RealtimeAlertEvent> get incomingAlerts =>
      _incomingAlertController.stream;

  bool starting = true, busy = false, hasLoadedTasks = false;
  bool readingSession = true;
  String? startupError;
  DateTime? lastSyncedAt;
  String _language = 'en';
  String get language => _language;
  bool get isKhmer => _language == 'km';
  bool _justCompletedOnboarding = false;
  bool _updatingProfile = false;
  bool _hasLoadedAlertsOnce = false;
  bool _hasInboxSnapshot = false;
  bool _loadedOlderAlerts = false;
  String? _nextAlertCursor;
  String? _savedInboxSnapshot;
  int _inboxRevision = 0;
  Future<void>? _alertsRequest;
  Future<void> _inboxWrite = Future.value();
  int _sessionVersion = 0, _taskVersion = 0;
  bool _disposed = false, _authenticating = false;
  int _focusCompletions = 0;
  Future<void>? _initialization, _refreshFuture;
  Future<void>? _realtimeRequest;
  DateTime? _lastReminderSync;
  Future<void> _storageWork = Future.value();
  Timer? _realtimePollTimer;
  StreamSubscription<RealtimeAlertEvent>? _alertSub;
  StreamSubscription<String>? _tokenSub;
  RealtimeAlertEvent? _pendingTapAlert;
  final _knownAlertIds = <String>{};
  final _presentedAlertIds = <String>{};
  final _mutations = <String>{};

  bool isTaskBusy(int id) => _mutations.contains('$id');
  bool _active(int version) => !_disposed && version == _sessionVersion;
  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _focusChanged() {
    final count = focus.timer.completionCount;
    final completed = count > _focusCompletions;
    _focusCompletions = count;
    if (!_disposed &&
        !focus.loading &&
        completed &&
        user != null &&
        focus.userId == user!.id &&
        const {'work', 'flow'}.contains(focus.timer.lastCompletedMode)) {
      streak.recordActivity(type: 'focus_completed');
    }
  }

  // Serialize credential reads/writes so a late sign-in cannot restore a
  // token after a newer sign-out has removed it.
  Future<T> _withStore<T>(Future<T> Function() action) {
    final result = _storageWork.then((_) => action());
    _storageWork = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> initialize() {
    if (_disposed) return Future.value();
    return _initialization ??= _initialize().whenComplete(
      () => _initialization = null,
    );
  }

  Future<void> _initialize() async {
    final version = ++_sessionVersion;
    starting = true;
    readingSession = true;
    startupError = null;
    _emit();
    try {
      final savedConfig = await _withStore(() async {
        // Retire manually saved LAN/USB URLs from older app versions.
        await store.delete('server_url');
        final savedLang = await store.read('app_language');
        final savedToken = await store.read('access_token');
        return (savedLang, savedToken);
      });
      if (!_active(version)) return;
      if (savedConfig.$1 == 'km' || savedConfig.$1 == 'en') {
        _language = savedConfig.$1!;
      }
      api.token = savedConfig.$2;
      readingSession = false;
      if (api.token != null) {
        _emit();
        final data = await api.request('GET', '/me');
        if (_active(version)) {
          user = AppUser.fromJson(data['user']);
          await streak.checkIn(userId: user!.id);
          if (!_active(version)) return;
          await focus.attachUser(user!.id);
          if (!_active(version)) return;
          unawaited(_initPushAndAlerts(version));
        }
      } else {
        await streak.checkIn();
      }
    } on ApiException catch (error) {
      if (!_active(version)) return;
      if (error.statusCode == 401) {
        await clearSession();
      } else {
        startupError = error.message;
      }
    } catch (_) {
      if (_active(version)) {
        startupError = 'Could not open your saved session. Please try again.';
      }
    } finally {
      if (_active(version)) {
        readingSession = false;
        starting = false;
        _emit();
      }
    }
  }

  Future<void> authenticate({
    required String email,
    required String password,
    String? name,
    String? confirmation,
  }) async {
    if (_disposed || _authenticating) {
      throw const ApiException('Sign in is already in progress.');
    }
    _authenticating = true;
    final version = ++_sessionVersion;
    try {
      final data = await api.request(
        'POST',
        name == null ? '/login' : '/register',
        {
          'email': email.trim(),
          'password': password,
          'device_name': 'Work-Mind Android',
          if (name != null) 'name': name.trim(),
          if (name != null) 'password_confirmation': confirmation,
        },
      );
      if (!_active(version)) return;
      final account = AppUser.fromJson(data['user']);
      final token = data['token'] as String;
      await _withStore(() async {
        if (_active(version)) await store.write('access_token', token);
      });
      if (!_active(version)) return;
      api.token = token;
      user = account;
      await streak.checkIn(userId: account.id);
      if (!_active(version)) return;
      await focus.attachUser(account.id);
      if (!_active(version)) return;
      _tasks = const [];
      hasLoadedTasks = false;
      _refreshFuture = null;
      busy = false;
      startupError = null;
      _emit();
      unawaited(_initPushAndAlerts(version));
    } finally {
      _authenticating = false;
    }
  }

  Future<void> _initPushAndAlerts(int version) async {
    final registration = syncDeviceToken();
    await _restoreInbox(version);
    if (!_active(version)) return;
    if (enableRealtimePolling) {
      unawaited(syncAlerts());
    }
    await registration;
    if (_active(version) && _incomingAlertController.hasListener) {
      final pending = takePendingTapAlert();
      if (pending != null) _incomingAlertController.add(pending);
    }
  }

  void _handlePushAlert(RealtimeAlertEvent event) {
    if (_disposed) return;
    if (event.tapped &&
        (user == null || !_incomingAlertController.hasListener)) {
      _pendingTapAlert = event;
      return;
    }
    if (user == null) return;
    if (event.notificationId.isNotEmpty) {
      _knownAlertIds.add(event.notificationId);
    }
    if (event.tapped) {
      _incomingAlertController.add(event);
    } else {
      _presentAlert(event, showSystemNotification: true);
    }
    unawaited(refresh());
    unawaited(loadAlerts());
  }

  void _presentAlert(
    RealtimeAlertEvent event, {
    required bool showSystemNotification,
  }) {
    if (event.notificationId.isNotEmpty &&
        !_presentedAlertIds.add(event.notificationId)) {
      return;
    }
    if (showSystemNotification) {
      unawaited(
        pushNotifications.showLocalNotification(
          title: event.title,
          body: event.body,
          payload: event.toPayloadMap(),
        ),
      );
    }
    _incomingAlertController.add(event);
  }

  RealtimeAlertEvent? takePendingTapAlert() {
    final pending = _pendingTapAlert;
    _pendingTapAlert = null;
    return pending;
  }

  void startRealtimeSync() {
    if (_disposed || !enableRealtimePolling || user == null) return;
    _realtimePollTimer ??= Timer.periodic(const Duration(seconds: 12), (_) {
      if (!_disposed && user != null && !busy) {
        unawaited(syncAlerts());
      }
    });
  }

  void stopRealtimeSync() {
    _realtimePollTimer?.cancel();
    _realtimePollTimer = null;
  }

  Future<void> syncAlerts() {
    if (_disposed || user == null || api.token == null) return Future.value();
    if (_realtimeRequest case final request?) return request;
    final version = _sessionVersion;
    final request = _syncAlerts(version).whenComplete(() {
      if (_active(version)) _realtimeRequest = null;
    });
    _realtimeRequest = request;
    return request;
  }

  Future<void> _syncAlerts(int version) async {
    // Establish history before generating today's reminders so new reminders
    // are presented even on a fresh installation without a saved inbox.
    if (!_hasLoadedAlertsOnce) await loadAlerts();
    if (!_active(version)) return;
    final now = DateTime.now();
    if (_lastReminderSync == null ||
        now.difference(_lastReminderSync!) >= const Duration(minutes: 5)) {
      try {
        await _authorized(() => api.request('POST', '/alerts/sync-reminders'));
        if (!_active(version)) return;
        _lastReminderSync = now;
      } catch (_) {
        // An unavailable reminder service must not hide notification history.
      }
    }
    if (_active(version)) await loadAlerts(detectNew: true);
  }

  Future<void> syncDeviceToken({String? tokenOverride}) async {
    if (_disposed || user == null || api.token == null) return;
    final version = _sessionVersion;
    try {
      await pushNotifications.initialize();
      final token = tokenOverride ?? await pushNotifications.getToken();
      if (token == null || token.trim().isEmpty || !_active(version)) return;
      final platform = defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : 'android';
      final response = await _authorized(
        () => api.request('POST', '/device-tokens', {
          'token': token.trim(),
          'platform': platform,
          'device_name': 'Work-Mind Android',
        }),
      );
      if (_active(version) && response['fcm_configured'] is bool) {
        fcmConfigured = response['fcm_configured'] as bool;
        _emit();
      }
    } catch (_) {
      // Device token registration is best-effort and never blocks workspace use.
    }
  }

  Future<void> loadAlerts({bool detectNew = false}) =>
      _requestInbox(detectNew: detectNew);

  Future<void> loadOlderAlerts() {
    final cursor = _nextAlertCursor;
    return cursor == null ? Future.value() : _requestInbox(cursor: cursor);
  }

  Future<void> _requestInbox({bool detectNew = false, String? cursor}) {
    if (_disposed || user == null || api.token == null) return Future.value();
    if (_alertsRequest case final request?) return request;
    final version = _sessionVersion;
    final request =
        _loadInboxPage(
          version,
          detectNew: detectNew,
          cursor: cursor,
        ).whenComplete(() {
          if (!_active(version)) return;
          _alertsRequest = null;
          _emit();
        });
    _alertsRequest = request;
    _emit();
    return request;
  }

  Future<void> _loadInboxPage(
    int version, {
    required bool detectNew,
    String? cursor,
  }) async {
    final revision = _inboxRevision;
    try {
      final path = cursor == null
          ? '/alerts'
          : Uri(
              path: '/alerts',
              queryParameters: {'cursor': cursor},
            ).toString();
      final data = await _authorized(() => api.request('GET', path));
      if (!_active(version) || revision != _inboxRevision) return;
      final parsed = _parseAlerts(data);

      if (detectNew && cursor == null && _hasLoadedAlertsOnce) {
        final newAlerts = parsed.where(
          (alert) =>
              !alert.read &&
              alert.notificationId.isNotEmpty &&
              !_knownAlertIds.contains(alert.notificationId),
        );
        var refreshedTasks = false;
        for (final alert in newAlerts) {
          _knownAlertIds.add(alert.notificationId);
          if (alert.source != 'mobile' || alert.event == 'test_alert') {
            _presentAlert(
              RealtimeAlertEvent(
                title: alert.title,
                body: alert.message,
                event: alert.event,
                taskId: alert.taskId,
                notificationId: alert.notificationId,
                source: alert.source ?? 'system',
              ),
              showSystemNotification: enableRealtimePolling,
            );
          }
          if (!refreshedTasks && alert.taskId != null) {
            refreshedTasks = true;
            unawaited(refresh());
          }
        }
      }

      final latestIds = parsed.map((alert) => alert.notificationId).toSet();
      final overlaps = _alerts.any(
        (alert) => latestIds.contains(alert.notificationId),
      );
      if (cursor == null && !overlaps) _loadedOlderAlerts = false;
      if (cursor != null || !_loadedOlderAlerts) {
        _nextAlertCursor = data['next_cursor'] as String?;
      }
      if (cursor != null) _loadedOlderAlerts = true;
      final previous = cursor == null && data['next_cursor'] == null
          ? const <TaskAlert>[]
          : _alerts.where((alert) => !latestIds.contains(alert.notificationId));
      _alerts = List.unmodifiable(
        cursor == null ? [...parsed, ...previous] : [...previous, ...parsed],
      );
      _reminders = _parseReminders(data);
      for (final alert in parsed) {
        if (alert.notificationId.isNotEmpty) {
          _knownAlertIds.add(alert.notificationId);
        }
      }
      _hasLoadedAlertsOnce = true;
      _hasInboxSnapshot = true;
      inboxError = null;
      unreadAlertCount =
          (data['unread_count'] as num?)?.toInt() ??
          _alerts.where((item) => !item.read).length;
      unreadReminderCount =
          (data['unread_reminder_count'] as num?)?.toInt() ?? 0;
      if (data['fcm_configured'] is bool) {
        fcmConfigured = data['fcm_configured'] as bool;
      }
      if (data['device_count'] is num) {
        registeredDeviceCount = (data['device_count'] as num).toInt();
      }
      await _saveInbox(version);
    } catch (error) {
      if (!_active(version)) return;
      inboxError = error is ApiException && error.statusCode == 404
          ? 'Notifications are unavailable on this server.'
          : 'Could not refresh notifications.';
    }
  }

  List<TaskAlert> _parseAlerts(Map<String, dynamic> data) =>
      (data['notifications'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TaskAlert.fromJson)
          .where((alert) => alert.notificationId.isNotEmpty)
          .toList(growable: false);

  List<TaskReminder> _parseReminders(Map<String, dynamic> data) =>
      (data['reminders'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TaskReminder.fromJson)
          .toList(growable: false);

  String get _inboxStorageKey =>
      'notification_inbox:${Uri.parse(api.baseUrl).origin}:${user!.id}';

  Future<void> _restoreInbox(int version) async {
    final key = _inboxStorageKey;
    try {
      final saved = await _withStore(() => store.read(key));
      if (!_active(version) || saved == null || _hasInboxSnapshot) return;
      final data = jsonDecode(saved) as Map<String, dynamic>;
      final alerts = _parseAlerts(data);
      final reminders = _parseReminders(data);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      _alerts = alerts;
      _knownAlertIds.addAll(alerts.map((alert) => alert.notificationId));
      _hasLoadedAlertsOnce = true;
      _reminders = reminders
          .where((reminder) => !reminder.endDate.isBefore(today))
          .toList(growable: false);
      unreadAlertCount = (data['unread_count'] as num?)?.toInt() ?? 0;
      unreadReminderCount = _reminders.where((item) => !item.read).length;
      _savedInboxSnapshot = saved;
      _hasInboxSnapshot = true;
      _emit();
    } catch (_) {
      // A missing or invalid cache can be replaced by the next refresh.
    }
  }

  Future<void> _saveInbox(int version) async {
    if (user == null || !_hasInboxSnapshot) return;
    final key = _inboxStorageKey;
    final snapshot = jsonEncode({
      'notifications': _alerts.take(75).map((alert) => alert.toJson()).toList(),
      'reminders': _reminders.map((reminder) => reminder.toJson()).toList(),
      'unread_count': unreadAlertCount,
    });
    try {
      await _withStore(() async {
        if (!_active(version) || snapshot == _savedInboxSnapshot) return;
        await store.write(key, snapshot);
        if (_active(version)) _savedInboxSnapshot = snapshot;
      });
    } catch (_) {
      // Laravel remains the source of history when device storage is unavailable.
    }
  }

  Future<bool> markAlertRead(String notificationId) {
    if (notificationId.isEmpty) return Future.value(false);
    return _updateInboxRead('/alerts/$notificationId/read', (data) {
      _alerts = _alerts
          .map(
            (item) => item.notificationId == notificationId
                ? item.copyWith(read: true)
                : item,
          )
          .toList(growable: false);
      unreadAlertCount =
          (data['unread_count'] as num?)?.toInt() ??
          _alerts.where((item) => !item.read).length;
    });
  }

  Future<bool> markAllAlertsRead() => _updateInboxRead('/alerts/read-all', (
    data,
  ) {
    _alerts = _alerts
        .map((item) => item.copyWith(read: true))
        .toList(growable: false);
    _reminders = _reminders
        .map((item) => item.markRead())
        .toList(growable: false);
    unreadAlertCount = (data['unread_count'] as num?)?.toInt() ?? 0;
    unreadReminderCount = (data['unread_reminder_count'] as num?)?.toInt() ?? 0;
  });

  Future<bool> markReminderRead(int taskId) =>
      _updateInboxRead('/reminders/$taskId/read', (data) {
        _reminders = _reminders
            .map((item) => item.taskId == taskId ? item.markRead() : item)
            .toList(growable: false);
        unreadReminderCount =
            (data['unread_reminder_count'] as num?)?.toInt() ??
            _reminders.where((item) => !item.read).length;
      });

  Future<bool> _updateInboxRead(
    String path,
    void Function(Map<String, dynamic>) apply,
  ) {
    if (_disposed || user == null || api.token == null) {
      return Future.value(false);
    }
    final version = _sessionVersion;
    final request = _inboxWrite.then((_) async {
      if (!_active(version)) return false;
      try {
        final data = await _authorized(() => api.request('PATCH', path));
        if (!_active(version)) return false;
        _inboxRevision++;
        apply(data);
        _emit();
        await _saveInbox(version);
        return _active(version);
      } catch (_) {
        return false;
      }
    });
    _inboxWrite = request.then<void>((_) {});
    return request;
  }

  Future<T> _authorized<T>(Future<T> Function() action) async {
    final version = _sessionVersion;
    try {
      return await action();
    } on ApiException catch (error) {
      if (error.statusCode == 401 && _active(version)) await clearSession();
      rethrow;
    }
  }

  Future<void> refresh() {
    if (_disposed) return Future.value();
    if (_refreshFuture != null) return _refreshFuture!;
    final version = _sessionVersion;
    final future = _loadTasks(version).whenComplete(() {
      // A previous account's request must not reset the new account's loader.
      if (_active(version)) {
        _refreshFuture = null;
        busy = false;
        _emit();
      }
    });
    _refreshFuture = future;
    return future;
  }

  Future<void> _loadTasks(int version) => _authorized(() async {
    final taskVersion = _taskVersion;
    busy = true;
    _emit();
    final data = await api.request('GET', '/tasks');
    if (_active(version) && taskVersion == _taskVersion) {
      _tasks = List.unmodifiable(
        (data['tasks'] as List).map((item) => Task.fromJson(item)),
      );
      hasLoadedTasks = true;
      lastSyncedAt = DateTime.now();
    }
  });

  Future<void> _mutate(
    String key,
    Future<void> Function(int version) action,
  ) async {
    if (_disposed) return;
    if (!_mutations.add(key)) {
      throw const ApiException('This task is already being updated.');
    }
    final version = _sessionVersion;
    _taskVersion++;
    _emit();
    try {
      await _authorized(() => action(version));
    } finally {
      if (_active(version)) {
        _mutations.remove(key);
        _emit();
      }
    }
  }

  Future<void> saveTask(Map<String, dynamic> payload, {int? id}) =>
      _mutate(id?.toString() ?? 'new', (version) async {
        final token = fcmToken;
        final data = await api.request(
          id == null ? 'POST' : 'PUT',
          id == null ? '/tasks' : '/tasks/$id',
          payload,
          token == null ? null : {'X-FCM-Token': token},
        );
        if (!_active(version)) return;
        final updated = Task.fromJson(data['task']);
        _taskVersion++;
        _tasks = List.unmodifiable([
          updated,
          ...tasks.where((task) => task.id != updated.id),
        ]);
        await streak.checkIn(userId: user?.id);
        if (!_active(version)) return;
        await streak.recordActivity(
          type: updated.completed ? 'task_completed' : 'task_saved',
        );
      });

  Future<void> deleteTask(int id) => _mutate('$id', (version) async {
    await api.request('DELETE', '/tasks/$id');
    if (!_active(version)) return;
    _taskVersion++;
    _tasks = List.unmodifiable(tasks.where((task) => task.id != id));
  });

  Future<void> toggleTask(Task task) async {
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    final willComplete = !current.completed;
    await saveTask({
      ...current.toPayload(),
      'status': willComplete ? 'completed' : 'in_progress',
    }, id: current.id);
  }

  Future<void> updateTaskStatus(Task task, String newStatus) async {
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    if (current.status == newStatus) return;
    await saveTask({
      ...current.toPayload(),
      'status': newStatus,
    }, id: current.id);
  }

  Future<void> toggleSubtask(Task task, int subtaskIndex) async {
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    if (subtaskIndex < 0 || subtaskIndex >= current.subtasks.length) return;

    final updatedSubtasks = current.subtasks
        .map((s) => Map<String, dynamic>.from(s))
        .toList();
    final wasDone = updatedSubtasks[subtaskIndex]['completed'] == true;
    updatedSubtasks[subtaskIndex]['completed'] = !wasDone;
    final points = updatedSubtasks[subtaskIndex]['points'] as List?;
    if (points != null) {
      updatedSubtasks[subtaskIndex]['points'] = points
          .map(
            (point) => {
              if (point is Map)
                ...Map<String, dynamic>.from(point)
              else
                'title': '$point',
              'completed': !wasDone,
            },
          )
          .toList();
    }

    final allDone =
        updatedSubtasks.isNotEmpty &&
        updatedSubtasks.every((s) => s['completed'] == true);
    final nextStatus = allDone
        ? 'completed'
        : current.completed
        ? 'in_progress'
        : current.status;

    await saveTask({
      ...current.toPayload(),
      'subtasks': updatedSubtasks,
      'status': nextStatus,
    }, id: current.id);
  }

  Future<void> addSubtask(Task task, String title) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    final updatedSubtasks = current.subtasks
        .map((s) => Map<String, dynamic>.from(s))
        .toList();
    updatedSubtasks.add({
      'id': 'mobile-${DateTime.now().microsecondsSinceEpoch}',
      'title': clean,
      'completed': false,
      'points': <Map<String, dynamic>>[],
    });
    await saveTask({
      ...current.toPayload(),
      'subtasks': updatedSubtasks,
      'status': current.completed ? 'in_progress' : current.status,
    }, id: current.id);
  }

  Future<void> toggleSubPoint(
    Task task,
    int subtaskIndex,
    int pointIndex,
  ) async {
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    if (subtaskIndex < 0 || subtaskIndex >= current.subtasks.length) return;

    final updatedSubtasks = current.subtasks
        .map((s) => Map<String, dynamic>.from(s))
        .toList();
    final points = (updatedSubtasks[subtaskIndex]['points'] as List? ?? [])
        .map(
          (p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false},
        )
        .toList();
    if (pointIndex < 0 || pointIndex >= points.length) return;

    final wasDone = points[pointIndex]['completed'] == true;
    points[pointIndex]['completed'] = !wasDone;
    updatedSubtasks[subtaskIndex]['points'] = points;

    final allPointsDone = points.every((p) => p['completed'] == true);
    updatedSubtasks[subtaskIndex]['completed'] = allPointsDone;

    final allDone =
        updatedSubtasks.isNotEmpty &&
        updatedSubtasks.every((s) => s['completed'] == true);
    final nextStatus = allDone
        ? 'completed'
        : current.completed
        ? 'in_progress'
        : current.status;

    await saveTask({
      ...current.toPayload(),
      'subtasks': updatedSubtasks,
      'status': nextStatus,
    }, id: current.id);
  }

  Future<void> addSubPoint(
    Task task,
    int subtaskIndex,
    String pointTitle,
  ) async {
    final clean = pointTitle.trim();
    if (clean.isEmpty) return;
    final current =
        tasks.where((item) => item.id == task.id).firstOrNull ?? task;
    if (subtaskIndex < 0 || subtaskIndex >= current.subtasks.length) return;

    final updatedSubtasks = current.subtasks
        .map((s) => Map<String, dynamic>.from(s))
        .toList();
    final points = (updatedSubtasks[subtaskIndex]['points'] as List? ?? [])
        .map(
          (p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false},
        )
        .toList();
    points.add({
      'id': 'p-${DateTime.now().microsecondsSinceEpoch}',
      'title': clean,
      'completed': false,
    });
    updatedSubtasks[subtaskIndex]['points'] = points;
    updatedSubtasks[subtaskIndex]['completed'] = false;

    await saveTask({
      ...current.toPayload(),
      'subtasks': updatedSubtasks,
      'status': current.completed ? 'in_progress' : current.status,
    }, id: current.id);
  }

  Future<void> updateProfileName(String name) async {
    final clean = name.trim();
    if (clean.isEmpty || clean.length > 100) {
      throw const ApiException('Enter a name between 1 and 100 characters.');
    }
    await _saveAccountPayload('PATCH', '/profile', {'name': clean});
  }

  Future<void> updateFullProfile(Map<String, dynamic> payload) async {
    await _saveAccountPayload('PATCH', '/profile', payload);
  }

  Future<void> setLanguage(String lang) async {
    final normalized = lang == 'km' ? 'km' : 'en';
    if (_language == normalized || _disposed) return;
    _language = normalized;
    _emit();
    try {
      await _withStore(() => store.write('app_language', normalized));
    } catch (_) {
      // Keep the active in-memory language even if storage is unavailable.
    }
  }

  Future<void> toggleLanguage() => setLanguage(isKhmer ? 'en' : 'km');

  bool consumeOnboardingWelcome() {
    if (!_justCompletedOnboarding) return false;
    _justCompletedOnboarding = false;
    return true;
  }

  Future<void> completeWorkspaceOnboarding(Map<String, dynamic> payload) async {
    final wasIncomplete = user != null && !user!.onboardingCompleted;
    await _saveAccountPayload('POST', '/onboarding', payload);
    if (wasIncomplete && user?.onboardingCompleted == true) {
      _justCompletedOnboarding = true;
      _emit();
    }
  }

  Future<void> refreshProfile() async {
    if (_disposed || user == null || api.token == null) return;
    final version = _sessionVersion;
    final data = await _authorized(() => api.request('GET', '/me'));
    if (!_active(version)) return;
    user = AppUser.fromJson(data['user']);
    _emit();
  }

  Future<void> _saveAccountPayload(
    String method,
    String path,
    Map<String, dynamic> payload,
  ) async {
    if (_disposed || user == null) {
      throw const ApiException('Please sign in to update your profile.');
    }
    if (_updatingProfile) {
      throw const ApiException('Your profile is already being saved.');
    }
    _updatingProfile = true;
    final version = _sessionVersion;
    try {
      final data = await _authorized(() => api.request(method, path, payload));
      if (!_active(version)) {
        throw const ApiException('Your session changed. Please sign in again.');
      }
      user = AppUser.fromJson(data['user']);
      _emit();
    } finally {
      _updatingProfile = false;
    }
  }

  Future<void> logout() async {
    final version = _sessionVersion;
    final token = fcmToken;
    // Preserve the credential if revocation fails, allowing the user to retry.
    await _authorized(
      () => api.request(
        'POST',
        '/logout',
        token == null ? null : {'fcm_token': token},
      ),
    );
    if (_active(version)) await clearSession();
  }

  Future<void> clearSession() async {
    if (_disposed) return;
    ++_sessionVersion;
    stopRealtimeSync();
    api.token = null;
    user = null;
    streak.reset();
    lastSyncedAt = null;
    focus.attachUser(null);
    _tasks = const [];
    _alerts = const [];
    _reminders = const [];
    _alertsRequest = null;
    _realtimeRequest = null;
    _lastReminderSync = null;
    _inboxWrite = Future.value();
    _savedInboxSnapshot = null;
    _hasInboxSnapshot = false;
    _loadedOlderAlerts = false;
    _nextAlertCursor = null;
    inboxError = null;
    unreadAlertCount = 0;
    unreadReminderCount = 0;
    fcmConfigured = false;
    registeredDeviceCount = 0;
    _hasLoadedAlertsOnce = false;
    _knownAlertIds.clear();
    _presentedAlertIds.clear();
    _pendingTapAlert = null;
    _mutations.clear();
    _refreshFuture = null;
    _justCompletedOnboarding = false;
    starting = busy = hasLoadedTasks = false;
    readingSession = false;
    startupError = null;
    _emit();
    await _withStore(() => store.delete('access_token'));
  }

  @override
  void dispose() {
    _disposed = true;
    ++_sessionVersion;
    stopRealtimeSync();
    unawaited(_alertSub?.cancel());
    unawaited(_tokenSub?.cancel());
    unawaited(_incomingAlertController.close());
    unawaited(pushNotifications.dispose());
    api.close();
    focus.removeListener(_focusChanged);
    focus.dispose();
    streak.removeListener(_emit);
    streak.dispose();
    super.dispose();
  }
}
