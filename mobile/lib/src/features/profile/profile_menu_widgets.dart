part of 'profile_view.dart';

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({
    required this.name,
    required this.email,
    required this.onTap,
    required this.onPickPhoto,
    this.avatarUrl,
  });

  final String name;
  final String? avatarUrl;
  final String email;
  final VoidCallback onTap;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      decoration: wm.cardDecoration(radius: 18, borderWidth: 1.0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                UserAvatar(
                  name: name,
                  avatarUrl: avatarUrl,
                  size: 56,
                  showCameraBadge: true,
                  showShadow: true,
                  onTap: onPickPhoto,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: wm.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: wm.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimalMenuRowData {
  const _MinimalMenuRowData({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.rowKey,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final Key? rowKey;
}

class _MinimalMenuGroup extends StatelessWidget {
  const _MinimalMenuGroup({required this.title, required this.items});

  final String title;
  final List<_MinimalMenuRowData> items;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: wm.textMuted,
            ),
          ),
        ),
        Container(
          decoration: wm.cardDecoration(radius: 18, borderWidth: 1.0),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: wm.divider,
                  ),
                _MinimalMenuRow(data: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MinimalMenuRow extends StatelessWidget {
  const _MinimalMenuRow({required this.data});

  final _MinimalMenuRowData data;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: data.rowKey,
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14.5),
          child: Row(
            children: [
              Icon(data.icon, size: 20, color: wm.textPrimary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  data.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: wm.textPrimary,
                  ),
                ),
              ),
              if (data.trailingText != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: Text(
                    data.trailingText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: wm.textMuted,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              Icon(CupertinoIcons.arrow_right, size: 15, color: wm.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dedicated full-information screen reached from `Manage Profile` so all
/// Account, Personal, Work, Study, Skills, and Nova AI fields are displayed
/// Modern studio-style Manage Profile page with interactive photo picker,
/// activity snapshot stats, section filter tabs, and complete profile details.
