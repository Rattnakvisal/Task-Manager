part of 'profile_view.dart';

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.name,
    required this.email,
    required this.completedTasks,
    required this.totalTasks,
    required this.streakDays,
    required this.isVerified,
    required this.onEdit,
    required this.onPickPhoto,
    this.avatarUrl,
    this.headline,
    this.location,
    this.completionPercentage,
    this.isKhmer = false,
  });

  final String name;
  final String? avatarUrl;
  final String email;
  final String? headline;
  final String? location;
  final int? completionPercentage;
  final int completedTasks;
  final int totalTasks;
  final int streakDays;
  final bool isVerified;
  final bool isKhmer;
  final VoidCallback onEdit;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final hasPhoto = avatarUrl != null && avatarUrl!.trim().isNotEmpty;
    final pct = (completionPercentage ?? 0).clamp(0, 100);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: wm.cardDecoration(radius: 26, borderWidth: 1.2),
      child: Stack(
        children: [
          // Top Studio Cover Banner + Status pill
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 92,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: wm.isDark
                          ? const [
                              Color(0xFF312E81),
                              Color(0xFF4C1D95),
                              Color(0xFF1E1B4B),
                            ]
                          : const [
                              Color(0xFF4F46E5),
                              Color(0xFF6366F1),
                              Color(0xFF7C3AED),
                            ],
                    ),
                  ),
                ),
                Positioned(
                  right: -24,
                  top: -28,
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                Positioned(
                  left: 38,
                  bottom: -36,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isVerified
                              ? CupertinoIcons.checkmark_seal_fill
                              : CupertinoIcons.sparkles,
                          size: 13,
                          color: isVerified
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFFA5F3FC),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isVerified
                              ? (isKhmer
                                    ? 'បានផ្ទៀងផ្ទាត់'
                                    : 'Synced Workspace')
                              : (isKhmer ? 'កំពុងរៀបចំ' : 'Workspace Setup'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Overlapping avatar & studio identity body
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 52, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    UserAvatar(
                      name: name,
                      avatarUrl: avatarUrl,
                      size: 82,
                      fontSize: 28,
                      borderColor: wm.bgElevated,
                      borderWidth: 3.5,
                      showShadow: true,
                      showCameraBadge: true,
                      onTap: onPickPhoto,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              key: const ValueKey(
                                'manage-profile-photo-button',
                              ),
                              onPressed: onPickPhoto,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                backgroundColor: wm.bgSubtle,
                                foregroundColor: wm.textPrimary,
                                side: BorderSide(color: wm.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: Icon(
                                CupertinoIcons.camera_fill,
                                size: 14,
                                color: wm.brandForeground,
                              ),
                              label: Text(
                                hasPhoto
                                    ? (isKhmer ? 'ប្តូររូបភាព' : 'Change photo')
                                    : (isKhmer ? 'បន្ថែមរូបភាព' : 'Add photo'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: onEdit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                backgroundColor: wm.brand,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(CupertinoIcons.pencil, size: 14),
                              label: Text(
                                isKhmer ? 'កែប្រែប្រវត្តិរូប' : 'Edit profile',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: wm.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
                if (headline != null && headline!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    headline!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.mail,
                          size: 13,
                          color: wm.textMuted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: wm.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (location != null && location!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: wm.bgSubtle,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: wm.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: 11,
                              color: wm.infoFg,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                location!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: wm.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3-Column Bento Snapshot Strip
                Row(
                  children: [
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.check_mark_circled_solid,
                        color: wm.successFg,
                        value: '$completedTasks/$totalTasks',
                        label: isKhmer ? 'កិច្ចការសម្រេច' : 'Tasks Done',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.flame_fill,
                        color: wm.warningFg,
                        value: '${streakDays}d',
                        label: isKhmer ? 'ថ្ងៃបន្តបន្ទាប់' : 'Day Streak',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroStatTile(
                        icon: CupertinoIcons.chart_pie_fill,
                        color: wm.brandForeground,
                        value: '$pct%',
                        label: isKhmer ? 'ភាពពេញលេញ' : 'Completion',
                      ),
                    ),
                  ],
                ),
                if (completionPercentage != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (pct / 100).clamp(0.05, 1.0),
                      minHeight: 5,
                      backgroundColor: wm.bgMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(wm.brand),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
