import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app.dart';
import '../models/task_alert.dart';
import '../models/task_reminder.dart';
import '../state/app_state.dart';
import '../utils/task_helpers.dart';
import '../widgets/workspace_page_header.dart';

/// Full-screen notifications and reminders inbox page.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    required this.state,
    required this.onOpenTask,
    super.key,
  });

  final AppState state;
  final ValueChanged<int> onOpenTask;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  bool _unreadOnly = false;
  bool _saving = false;
  String? _readError;

  AppState get state => widget.state;
  bool get _isKm => state.isKhmer;
  String _t(String en, String km) => _isKm ? km : en;

  Future<void> _markRead(Future<bool> Function() save, {int? taskId}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _readError = null;
    });
    final saved = await save();
    if (!mounted) return;
    if (saved && taskId != null) {
      _openTask(taskId);
      return;
    }
    setState(() {
      _saving = false;
      if (!saved) {
        _readError = _t(
          'Could not mark as read. Try again.',
          'មិនអាចសម្គាល់ថាបានអានបានទេ។ សូមព្យាយាមម្តងទៀត។',
        );
      }
    });
  }

  void _openTask(int taskId) {
    Navigator.of(context).pop();
    widget.onOpenTask(taskId);
  }

  List<TaskReminder> get _dueReminders {
    final today = dateOnly(DateTime.now());
    if (state.hasInboxSnapshot) {
      return state.reminders
          .where((item) => !item.endDate.isBefore(today))
          .toList();
    }
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final reminders = [
      for (final task in state.tasks)
        if (!task.completed &&
            (task.endDate == today || task.endDate == tomorrow))
          TaskReminder(
            taskId: task.id,
            title: task.title,
            endDate: task.endDate!,
            read: true,
          ),
    ];
    reminders.sort((a, b) => a.endDate.compareTo(b.endDate));
    return reminders;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final unread = state.unreadAlertCount + state.unreadReminderCount;
        final reminders = _dueReminders
            .where((item) => !_unreadOnly || !item.read)
            .toList();
        final alerts = state.alerts
            .where((item) => !_unreadOnly || !item.read)
            .toList();
        final inboxError = state.inboxError;
        final readError = _readError;
        final horizontalPad =
            (MediaQuery.sizeOf(context).width - 640).clamp(32.0, double.infinity) /
            2;

        return Scaffold(
          backgroundColor: surfaceBg,
          appBar: AppBar(
            backgroundColor: surfaceBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: const BackButton(key: ValueKey('notifications-back')),
            actions: [
              if (unread > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton(
                    onPressed: _saving
                        ? null
                        : () => _markRead(state.markAllAlertsRead),
                    child: Text(
                      _t('Mark all read', 'អានទាំងអស់'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: brandPurple,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: WorkspaceHeaderCircleButton(
                  key: const ValueKey('notifications-refresh-button'),
                  icon: CupertinoIcons.arrow_clockwise,
                  semanticLabel: _t('Refresh', 'ផ្ទុកឡើងវិញ'),
                  onTap: state.loadingAlerts ? () {} : state.loadAlerts,
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: state.loadAlerts,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    4,
                    horizontalPad,
                    32,
                  ),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            WorkspacePageHeader(
                              eyebrow: _t(
                                'INBOX & ALERTS',
                                'សារជូនដំណឹង និងការរំលឹក',
                              ),
                              title: _t('Notifications', 'ការជូនដំណឹង'),
                              subtitle: unread > 0
                                  ? _t(
                                      '$unread unread updates and due reminders',
                                      'មានសារមិនទាន់អាន និងការរំលឹកចំនួន $unread',
                                    )
                                  : _t(
                                      'Task updates and due reminders appear here',
                                      'បច្ចុប្បន្នភាពកិច្ចការ និងការរំលឹកបង្ហាញនៅទីនេះ',
                                    ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ChoiceChip(
                                  label: Text(_t('All', 'ទាំងអស់')),
                                  selected: !_unreadOnly,
                                  onSelected: (_) =>
                                      setState(() => _unreadOnly = false),
                                ),
                                ChoiceChip(
                                  label: Text(
                                    unread > 0
                                        ? _t(
                                            'Unread ($unread)',
                                            'មិនទាន់អាន ($unread)',
                                          )
                                        : _t('Unread', 'មិនទាន់អាន'),
                                  ),
                                  selected: _unreadOnly,
                                  onSelected: (_) =>
                                      setState(() => _unreadOnly = true),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (state.loadingAlerts && !state.hasInboxSnapshot)
                              const LinearProgressIndicator(minHeight: 2),
                          ],
                        ),
                      ),
                      if (inboxError != null || readError != null)
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.only(top: 6, bottom: 8),
                            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  CupertinoIcons.exclamationmark_triangle_fill,
                                  size: 18,
                                  color: Color(0xFFDC2626),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    readError ?? inboxError!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: const Color(0xFF991B1B),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (inboxError != null)
                                  TextButton(
                                    onPressed: state.loadingAlerts
                                        ? null
                                        : state.loadAlerts,
                                    child: Text(_t('Retry', 'ព្យាយាមម្តងទៀត')),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      if (reminders.isNotEmpty)
                        _section(
                          _t('Due soon', 'ជិតដល់ថ្ងៃកំណត់'),
                          reminders.length,
                          (index) => _reminderTile(reminders[index]),
                        ),
                      if (alerts.isNotEmpty)
                        _section(
                          _t('Activity history', 'ប្រវត្តិសកម្មភាព'),
                          alerts.length,
                          (index) => _alertTile(alerts[index]),
                        ),
                      if (alerts.isEmpty &&
                          reminders.isEmpty &&
                          !state.loadingAlerts &&
                          inboxError == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 24),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 32,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFF0F2F8),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: colors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      CupertinoIcons.bell,
                                      size: 26,
                                      color: colors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    _unreadOnly
                                        ? _t(
                                            'You’re all caught up',
                                            'អ្នកបានអានសារទាំងអស់រួចហើយ',
                                          )
                                        : _t(
                                            'No notifications yet',
                                            'មិនទាន់មានការជូនដំណឹងនៅឡើយទេ',
                                          ),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  if (!_unreadOnly) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _t(
                                        'Task updates and due reminders will appear here.',
                                        'បច្ចុប្បន្នភាពកិច្ចការ និងការរំលឹកនឹងបង្ហាញនៅទីនេះ។',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                  if (state.hasOlderAlerts) ...[
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: state.loadOlderAlerts,
                                      child: Text(
                                        _t(
                                          'Load older notifications',
                                          'ផ្ទុកការជូនដំណឹងចាស់ៗ',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (state.hasOlderAlerts)
                        SliverToBoxAdapter(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: TextButton(
                                onPressed: state.loadingAlerts
                                    ? null
                                    : state.loadOlderAlerts,
                                child: Text(
                                  _t(
                                    'Load older notifications',
                                    'ផ្ទុកការជូនដំណឹងចាស់ៗ',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _section(String title, int count, Widget Function(int) tile) {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      sliver: SliverList.builder(
        itemCount: count + 1,
        itemBuilder: (context, index) => index == 0
            ? Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              )
            : tile(index - 1),
      ),
    );
  }

  Widget _reminderTile(TaskReminder reminder) => _NotificationTile(
    title: reminder.title,
    subtitle: reminder.endDate == dateOnly(DateTime.now())
        ? _t('Due today', 'ដល់កំណត់ថ្ងៃនេះ')
        : _t(
            'Due ${DateFormat.MMMd().format(reminder.endDate)}',
            'ដល់កំណត់ ${DateFormat.MMMd().format(reminder.endDate)}',
          ),
    icon: CupertinoIcons.clock_fill,
    tint: const Color(0xFFAD510D),
    unread: !reminder.read,
    opensTask: true,
    onTap: () {
      if (reminder.read ||
          !state.hasInboxSnapshot ||
          state.inboxError != null) {
        _openTask(reminder.taskId);
      } else {
        _markRead(
          () => state.markReminderRead(reminder.taskId),
          taskId: reminder.taskId,
        );
      }
    },
  );

  Widget _alertTile(TaskAlert alert) {
    final (icon, tint) = switch (alert.event) {
      'task_completed' => (Icons.task_alt_rounded, const Color(0xFF168158)),
      'task_reminder' => (Icons.schedule_rounded, const Color(0xFFAD510D)),
      'ai_task_created' => (
        Icons.auto_awesome_rounded,
        const Color(0xFF7948C8),
      ),
      _ => (
        Icons.notifications_none_rounded,
        Theme.of(context).colorScheme.primary,
      ),
    };
    final date = alert.createdAt;
    final taskId = alert.taskId;
    return _NotificationTile(
      title: alert.title,
      subtitle: alert.message,
      date: date == null
          ? alert.timeAgo
          : DateFormat('MMM d · h:mm a').format(date.toLocal()),
      icon: icon,
      tint: tint,
      unread: !alert.read,
      opensTask: taskId != null,
      onTap: () {
        if (!alert.read && state.inboxError == null) {
          _markRead(
            () => state.markAlertRead(alert.notificationId),
            taskId: taskId,
          );
        } else if (taskId != null) {
          _openTask(taskId);
        }
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.unread,
    required this.opensTask,
    required this.onTap,
    this.date,
  });

  final String title, subtitle;
  final String? date;
  final IconData icon;
  final Color tint;
  final bool unread, opensTask;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: unread ? const Color(0xFFEEF2FF) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread
                  ? const Color(0xFFC7D2FE)
                  : const Color(0xFFF0F2F8),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListTile(
            onTap: unread || opensTask ? onTap : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: tint),
            ),
            title: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                if (date case final value?)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      value,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (unread)
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: colors.primary,
                    semanticLabel: 'Unread',
                  ),
                if (opensTask) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    CupertinoIcons.arrow_right,
                    size: 15,
                    color: Color(0xFF475569),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
