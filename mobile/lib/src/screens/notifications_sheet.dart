import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task_alert.dart';
import '../models/task_reminder.dart';
import '../state/app_state.dart';
import '../utils/task_helpers.dart';
import '../widgets/sweet_alert.dart';

class NotificationsSheet extends StatefulWidget {
  const NotificationsSheet({
    required this.state,
    required this.onOpenTask,
    super.key,
  });

  final AppState state;
  final ValueChanged<int> onOpenTask;

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  bool _unreadOnly = false;
  bool _saving = false;
  String? _readError;

  AppState get state => widget.state;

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
      if (!saved) _readError = 'Could not mark as read. Try again.';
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final listHeight = (MediaQuery.sizeOf(context).height * 0.36).clamp(
      190.0,
      340.0,
    );

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final unread = state.unreadAlertCount + state.unreadReminderCount;
        final reminders = _dueReminders
            .where((item) => !_unreadOnly || !item.read)
            .toList();
        final alerts = state.alerts
            .where((item) => !_unreadOnly || !item.read)
            .toList();
        final inboxError = state.inboxError;
        final readError = _readError;

        return WorkMindModalCard(
          badgeLabel: 'INBOX & ALERTS',
          title: 'Notifications',
          subtitle: unread > 0
              ? '$unread unread updates and due reminders.'
              : 'Task updates and due reminders appear here.',
          icon: CupertinoIcons.bell_fill,
          palette: WorkMindModalPalette.brand,
          maxWidth: 420,
          scrollableBody: false,
          bodyPadding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: !_unreadOnly,
                    onSelected: (_) => setState(() => _unreadOnly = false),
                  ),
                  ChoiceChip(
                    label: Text(unread > 0 ? 'Unread ($unread)' : 'Unread'),
                    selected: _unreadOnly,
                    onSelected: (_) => setState(() => _unreadOnly = true),
                  ),
                  if (unread > 0)
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => _markRead(state.markAllAlertsRead),
                      child: const Text('Mark all read'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (state.loadingAlerts && !state.hasInboxSnapshot)
                const LinearProgressIndicator(minHeight: 2)
              else
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: listHeight),
                  child: RefreshIndicator(
                  onRefresh: state.loadAlerts,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (inboxError != null || readError != null)
                        SliverToBoxAdapter(
                          child: Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    readError ?? inboxError!,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                                if (inboxError != null)
                                  TextButton(
                                    onPressed: state.loadingAlerts
                                        ? null
                                        : state.loadAlerts,
                                    child: const Text('Retry'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      if (reminders.isNotEmpty)
                        _section(
                          'Due soon',
                          reminders.length,
                          (index) => _reminderTile(reminders[index]),
                        ),
                      if (alerts.isNotEmpty)
                        _section(
                          'Activity history',
                          alerts.length,
                          (index) => _alertTile(alerts[index]),
                        ),
                      if (alerts.isEmpty &&
                          reminders.isEmpty &&
                          !state.loadingAlerts &&
                          inboxError == null)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  size: 36,
                                  color: colors.primary,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _unreadOnly
                                      ? 'You’re all caught up'
                                      : 'No notifications yet',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (!_unreadOnly) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Task updates and due reminders will appear here.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                                if (state.hasOlderAlerts)
                                  TextButton(
                                    onPressed: state.loadOlderAlerts,
                                    child: const Text(
                                      'Load older notifications',
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        )
                      else if (state.hasOlderAlerts)
                        SliverToBoxAdapter(
                          child: Center(
                            child: TextButton(
                              onPressed: state.loadingAlerts
                                  ? null
                                  : state.loadOlderAlerts,
                              child: const Text('Load older notifications'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                ),
              ),
            ],
          ),
          footer: WorkMindGradientButton(
            label: 'Close',
            palette: WorkMindModalPalette.brand,
            onTap: () => Navigator.of(context).pop(),
          ),
        );
      },
    );
  }

  Widget _section(String title, int count, Widget Function(int) tile) {
    return SliverPadding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      sliver: SliverList.builder(
        itemCount: count + 1,
        itemBuilder: (context, index) => index == 0
            ? Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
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
        ? 'Due today'
        : 'Due ${DateFormat.MMMd().format(reminder.endDate)}',
    icon: Icons.schedule_rounded,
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: unread
            ? const Color(0xFFEEF2FF)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unread
                  ? const Color(0xFFC7D2FE)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: ListTile(
            onTap: unread || opensTask ? onTap : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 5,
            ),
            leading: CircleAvatar(
              backgroundColor: tint.withValues(alpha: .12),
              foregroundColor: tint,
              child: Icon(icon, size: 20),
            ),
            title: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (date case final value?)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      value,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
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
                if (opensTask) const Icon(Icons.chevron_right_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
