import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:task_manager_mobile/src/state/streak_manager.dart';

import 'app_test.dart' show MemoryStore;

class DelayedStreakStore extends MemoryStore {
  final started = Completer<void>();
  final response = Completer<String?>();

  @override
  Future<String?> read(String key) {
    if (key == 'daily_streak_v2_user_1') {
      if (!started.isCompleted) started.complete();
      return response.future;
    }
    return super.read(key);
  }
}

void main() {
  late DateTime now;
  late MemoryStore store;
  late StreakManager streak;

  setUp(() {
    now = DateTime(2026, 11, 26, 10);
    store = MemoryStore();
    streak = StreakManager(store, now: () => now);
  });
  tearDown(() => streak.dispose());

  test(
    'opening and refreshing the app do not invent productive days',
    () async {
      await streak.checkIn(userId: 1);
      await streak.checkIn(userId: 1);
      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 0);
      expect(streak.totalActiveDays, 0);
      expect(streak.lastActiveDateStr, isNull);
      expect(streak.isLoaded, isTrue);
    },
  );

  test(
    'several actions count once, and a consecutive day extends the streak',
    () async {
      await streak.checkIn(userId: 1);
      expect(await streak.recordActivity(type: 'task_completed'), isTrue);
      expect(streak.streakIncreasedToday, isTrue);
      expect(await streak.recordActivity(type: 'task_saved'), isFalse);
      expect(streak.currentStreak, 1);
      expect(streak.totalActiveDays, 1);
      now = DateTime(2026, 11, 27, 10);
      await streak.checkIn(userId: 1);
      expect(streak.currentStreak, 1); // Yesterday is still eligible.
      expect(streak.streakIncreasedToday, isFalse);
      expect(await streak.recordActivity(), isTrue);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
      expect(streak.lastActiveDateStr, '2026-11-27');
    },
  );

  test(
    'missing a day resets the current streak but keeps the historical best',
    () async {
      store.values['daily_streak_v2_user_1'] = jsonEncode({
        'activeDates': ['2026-11-20', '2026-11-21', '2026-11-22'],
        'longestStreak': 999,
      });
      await streak.checkIn(userId: 1);
      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 3);
      await streak.recordActivity();
      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 3);
      expect(streak.totalActiveDays, 4);
    },
  );

  test(
    'restoration ignores future, malformed and duplicate activity dates',
    () async {
      store.values['daily_streak_v2_user_1'] = jsonEncode({
        'activeDates': [
          '2026-11-25',
          '2026-11-25',
          '2026-11-26',
          '2026-11-27',
          '2026-02-31',
          'bad',
          12,
        ],
      });
      await streak.checkIn(userId: 1);
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);
      expect(streak.totalActiveDays, 2);
      final week = streak.getWeeklyStatus();
      expect(week.first.date, DateTime(2026, 11, 23));
      expect(week.where((day) => day.isToday).single.dayNumber, 26);
      expect(week.where((day) => day.isCompleted).length, 2);
      expect(
        week.where((day) => day.isFuture).every((day) => !day.isCompleted),
        isTrue,
      );
    },
  );

  test('calendar streak continues across month and year boundaries', () async {
    now = DateTime(2026, 12, 31, 23, 59);
    await streak.checkIn(userId: 1);
    await streak.recordActivity();
    now = DateTime(2027, 1, 1, 0, 1);
    await streak.recordActivity();
    expect(streak.currentStreak, 2);
    expect(streak.activeDates, {'2026-12-31', '2027-01-01'});
  });

  test(
    'activity survives restart and remains isolated between accounts',
    () async {
      await streak.checkIn(userId: 1);
      await streak.recordActivity();
      await streak.checkIn(userId: 2);
      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 0);
      expect(streak.lastActiveDateStr, isNull);
      await streak.recordActivity();
      await streak.checkIn(userId: 1);
      expect(streak.currentStreak, 1);
      final restored = StreakManager(store, now: () => now);
      addTearDown(restored.dispose);
      await restored.checkIn(userId: 1);
      expect(restored.currentStreak, 1);
      expect(restored.activeDates, {'2026-11-26'});
      streak.reset();
      expect(streak.activeDates, isEmpty);
      expect(streak.isLoaded, isFalse);
      expect(store.values['daily_streak_v2_user_1'], isNotNull);
    },
  );

  test(
    'concurrent check-in and activity cannot overwrite each other',
    () async {
      await streak.checkIn(userId: 1);
      await Future.wait([
        streak.checkIn(userId: 1),
        streak.recordActivity(),
        streak.checkIn(userId: 1),
        streak.recordActivity(),
      ]);
      expect(streak.currentStreak, 1);
      expect(streak.totalActiveDays, 1);
      expect(
        jsonDecode(store.values['daily_streak_v2_user_1']!)['activeDates'],
        ['2026-11-26'],
      );
    },
  );

  test(
    'a late account read cannot publish history after an account switch',
    () async {
      final delayedStore = DelayedStreakStore();
      final manager = StreakManager(delayedStore, now: () => now);
      addTearDown(manager.dispose);
      final oldLoad = manager.checkIn(userId: 1);
      await delayedStore.started.future;
      final newLoad = manager.checkIn(userId: 2);
      delayedStore.response.complete(
        jsonEncode({
          'activeDates': ['2026-11-25'],
        }),
      );
      await Future.wait([oldLoad, newLoad]);
      expect(manager.activeDates, isEmpty);
      expect(manager.longestStreak, 0);
      await manager.recordActivity();
      expect(delayedStore.values['daily_streak_v2_user_1'], isNull);
      expect(delayedStore.values['daily_streak_v2_user_2'], isNotNull);
    },
  );

  test(
    'disposing during restoration suppresses late notifications and writes',
    () async {
      final delayedStore = DelayedStreakStore();
      final manager = StreakManager(delayedStore, now: () => now);
      var notifications = 0;
      manager.addListener(() => notifications++);
      final loading = manager.checkIn(userId: 1);
      await delayedStore.started.future;
      manager.dispose();
      delayedStore.response.complete(
        jsonEncode({
          'activeDates': ['2026-11-26'],
        }),
      );
      await loading;
      expect(await manager.recordActivity(), isFalse);
      expect(notifications, 0);
      expect(delayedStore.values, isEmpty);
    },
  );

  test('corrupt local history does not prevent new activity', () async {
    store.values['daily_streak_v2_user_1'] = '{bad json';
    await streak.checkIn(userId: 1);
    expect(streak.currentStreak, 0);
    await streak.recordActivity();
    expect(streak.currentStreak, 1);
    expect(jsonDecode(store.values['daily_streak_v2_user_1']!)['activeDates'], [
      '2026-11-26',
    ]);
  });
}
