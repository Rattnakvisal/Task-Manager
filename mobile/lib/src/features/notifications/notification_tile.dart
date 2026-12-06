part of 'notifications_page.dart';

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
    final wm = context.wm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: unread ? wm.brandSoftBg : wm.bgElevated,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: unread ? wm.brandSoftBorder : wm.border),
            boxShadow: wm.softShadow,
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
                color: tint.withValues(alpha: wm.isDark ? 0.20 : 0.12),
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
                color: wm.textPrimary,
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
                  style: TextStyle(fontSize: 13, color: wm.textSecondary),
                ),
                if (date case final value?)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      value,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: wm.textMuted,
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
                    color: wm.brandForeground,
                    semanticLabel: 'Unread',
                  ),
                if (opensTask) ...[
                  const SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.arrow_right,
                    size: 15,
                    color: wm.textMuted,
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
