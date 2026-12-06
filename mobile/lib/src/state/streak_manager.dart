import '../services/session_store.dart';

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

class DayStreakInfo {
  const DayStreakInfo({
    required this.dayLabel,
    required this.dayNumber,
    required this.date,
    required this.isCompleted,
    required this.isToday,
    required this.isFuture,
  });

  final String dayLabel; // e.g. 'M', 'T', 'W'
  final int dayNumber; // e.g. 18
  final DateTime date;
  final bool isCompleted;
  final bool isToday;
  final bool isFuture;
}

class StreakMilestone {
  const StreakMilestone({
    required this.targetDays,
    required this.title,
    required this.icon,
    required this.description,
  });

  final int targetDays;
  final String title;
  final String icon;
  final String description;
}

class StreakManager extends ChangeNotifier {
  StreakManager(this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SessionStore store;
  final DateTime Function() _now;
  Future<void> _work = Future.value();
  int _epoch = 0;
  bool _attached = false, _disposed = false;

  int _streakCount = 0;
  int get streakCount => _streakCount;
  int get currentStreak => _streakCount;

  int _longestStreak = 0;
  int get longestStreak => _longestStreak;

  int _totalActiveDays = 0;
  int get totalActiveDays => _totalActiveDays;

  String? _lastActiveDateStr;
  String? get lastActiveDateStr => _lastActiveDateStr;

  final Set<String> _activeDates = {};
  Set<String> get activeDates => Set.unmodifiable(_activeDates);

  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  bool _streakIncreasedToday = false;
  bool get streakIncreasedToday => _streakIncreasedToday;

  int? _userId;

  static const List<StreakMilestone> milestones = [
    StreakMilestone(
      targetDays: 3,
      title: 'Bronze Spark',
      icon: '⚡',
      description: '3 days of continuous task focus',
    ),
    StreakMilestone(
      targetDays: 7,
      title: 'Silver Flame',
      icon: '🔥',
      description: 'One full week of unbroken productivity',
    ),
    StreakMilestone(
      targetDays: 14,
      title: 'Gold Inferno',
      icon: '🏆',
      description: 'Two weeks of consistent task mastery',
    ),
    StreakMilestone(
      targetDays: 30,
      title: 'Diamond Master',
      icon: '💎',
      description: 'A full month of unstoppable achievement',
    ),
  ];

  StreakMilestone get currentMilestone {
    for (final m in milestones.reversed) {
      if (_streakCount >= m.targetDays) return m;
    }
    return milestones.first;
  }

  StreakMilestone get nextMilestone {
    for (final m in milestones) {
      if (_streakCount < m.targetDays) return m;
    }
    return milestones.last;
  }

  double get milestoneProgress {
    final next = nextMilestone;
    if (_streakCount >= next.targetDays) return 1.0;
    return (_streakCount / next.targetDays).clamp(0.0, 1.0);
  }

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _storageKey(int? uid) =>
      uid != null ? 'daily_streak_v2_user_$uid' : 'daily_streak_v2_device';

  /// Dynamically computes the consecutive streak count from actual [activeDates]
  void _recalculateStreak() {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = _dateKey(today);
    final yesterdayKey = _dateKey(
      DateTime(today.year, today.month, today.day - 1),
    );

    // Old versions imported deadlines (including future days) as activity.
    _activeDates.removeWhere((key) => !_validDate(key, todayKey));

    final hasActivityToday = _activeDates.contains(todayKey);
    final hasActivityYesterday = _activeDates.contains(yesterdayKey);

    if (!hasActivityToday && !hasActivityYesterday) {
      // More than 1 day skipped: streak broken
      _streakCount = 0;
    } else {
      // Trace backwards consecutively
      int count = 0;
      var cursor = hasActivityToday
          ? today
          : DateTime(today.year, today.month, today.day - 1);

      while (_activeDates.contains(_dateKey(cursor))) {
        count++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }

      _streakCount = count;
    }

    _totalActiveDays = _activeDates.length;
    // Calculate the historical best, even when the current streak has broken.
    _longestStreak = 0;
    DateTime? previous;
    var run = 0;
    for (final key in _activeDates.toList()..sort()) {
      final day = DateTime.parse('${key}T00:00:00Z');
      run = previous != null && day.difference(previous).inDays == 1
          ? run + 1
          : 1;
      _longestStreak = math.max(_longestStreak, run);
      previous = day;
    }
    final sorted = _activeDates.toList()..sort();
    _lastActiveDateStr = sorted.lastOrNull;
  }

  bool _validDate(String key, String todayKey) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) return false;
    final date = DateTime.tryParse(key);
    return date != null &&
        _dateKey(date) == key &&
        key.compareTo(todayKey) <= 0;
  }

  void _clear() {
    _activeDates.clear();
    _streakCount = _longestStreak = _totalActiveDays = 0;
    _lastActiveDateStr = null;
    _isLoaded = _streakIncreasedToday = false;
  }

  void reset() {
    ++_epoch;
    _attached = false;
    _userId = null;
    _clear();
    if (!_disposed) notifyListeners();
  }

  bool _active(int epoch) => !_disposed && epoch == _epoch;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _work.then((_) => action());
    _work = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  // Restoring or refreshing the account does not earn activity. Serialized
  // reads and writes keep refreshes from overwriting a task just completed.
  Future<void> checkIn({int? userId}) {
    if (_disposed) return Future.value();
    if (!_attached || _userId != userId) {
      ++_epoch;
      _attached = true;
      _userId = userId;
      _clear();
    }
    final epoch = _epoch;
    final key = _storageKey(userId);
    return _enqueue(() async {
      if (!_active(epoch)) return;
      if (!_isLoaded) {
        try {
          final raw = await store.read(key);
          if (!_active(epoch)) return;
          if (raw != null && raw.isNotEmpty) {
            final data = jsonDecode(raw) as Map<String, dynamic>;
            final dates = data['activeDates'];
            if (dates is List) _activeDates.addAll(dates.whereType<String>());
          }
        } catch (_) {
          // A storage failure must not invent activity or block sign-in.
        }
      }
      if (!_active(epoch)) return;
      _recalculateStreak();
      if (!_activeDates.contains(_dateKey(_now()))) {
        _streakIncreasedToday = false;
      }
      _isLoaded = true;
      notifyListeners();
    });
  }

  List<String> exportDates() {
    final sorted = _activeDates.toList()..sort();
    return sorted;
  }

  /// Merges server-synced active dates with local device dates without dropping either.
  Future<void> mergeServerDates(List<String> serverDates) {
    if (_disposed || serverDates.isEmpty) return Future.value();
    if (!_attached) checkIn(userId: _userId);
    final epoch = _epoch;
    final key = _storageKey(_userId);
    final todayKey = _dateKey(_now());
    return _enqueue(() async {
      if (!_active(epoch)) return;
      var changed = false;
      for (final raw in serverDates) {
        if (_validDate(raw, todayKey) && _activeDates.add(raw)) {
          changed = true;
        }
      }
      if (!changed) return;
      _recalculateStreak();
      await _persist(key);
      if (_active(epoch)) notifyListeners();
    });
  }

  /// One productive calendar day counts once, irrespective of task deadlines.
  Future<bool> recordActivity({String type = 'activity'}) {
    if (_disposed) return Future.value(false);
    if (!_attached) checkIn();
    final epoch = _epoch;
    final key = _storageKey(_userId);
    final day = _dateKey(_now());
    return _enqueue(() async {
      if (!_active(epoch)) return false;
      final increased = _activeDates.add(day);
      _recalculateStreak();
      _streakIncreasedToday = increased;
      await _persist(key);
      if (_active(epoch)) notifyListeners();
      return _active(epoch) && increased;
    });
  }

  Future<void> _persist(String key) async {
    try {
      final payload = jsonEncode({
        'streakCount': _streakCount,
        'longestStreak': _longestStreak,
        'totalActiveDays': _totalActiveDays,
        'lastActiveDate': _lastActiveDateStr,
        'activeDates': _activeDates.toList(),
      });
      await store.write(key, payload);
    } catch (_) {}
  }

  /// Returns dynamic 7-day status for the current calendar week (Monday to Sunday)
  List<DayStreakInfo> getWeeklyStatus() {
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    // Find Monday of the current week (weekday 1 is Monday in Dart)
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );

    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return List.generate(7, (i) {
      final dayDate = DateTime(monday.year, monday.month, monday.day + i);
      final dayKey = _dateKey(dayDate);
      final isToday =
          dayDate.year == today.year &&
          dayDate.month == today.month &&
          dayDate.day == today.day;
      final isFuture = dayDate.isAfter(today);

      final isCompleted = _activeDates.contains(dayKey);

      return DayStreakInfo(
        dayLabel: labels[i],
        dayNumber: dayDate.day,
        date: dayDate,
        isCompleted: isCompleted,
        isToday: isToday,
        isFuture: isFuture,
      );
    });
  }

  @override
  void dispose() {
    _disposed = true;
    ++_epoch;
    super.dispose();
  }
}
