import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/workmind_theme.dart';
import 'motion.dart';
import 'user_avatar.dart';

/// Top header shared by the Home and Profile views so navigation between
/// tabs keeps the greeting bar and notification bell aligned cleanly.
class WorkspaceHomeHeader extends StatelessWidget {
  const WorkspaceHomeHeader({
    super.key,
    required this.state,
    required this.onOpenNotifications,
    this.onOpenNova,
    this.bellKey,
  });

  final AppState state;
  final VoidCallback onOpenNotifications;
  final VoidCallback? onOpenNova;
  final Key? bellKey;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final parts = (user?.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final displayName = parts.isNotEmpty ? parts.first : 'Chun';
    final isKhmer = state.isKhmer;
    final wm = context.wm;
    final badgeCount = state.unreadAlertCount + state.unreadReminderCount;
    final hasBellActivity = badgeCount > 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        UserAvatar(
          name: user?.name ?? displayName,
          avatarUrl: user?.profile.avatarUrl,
          size: 48,
          fontSize: 20,
          gradientColors: const [Color(0xFF6366F1), Color(0xFF4F46E5)],
          showShadow: true,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      isKhmer ? 'សួស្តី $displayName' : 'Hello, $displayName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: wm.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text('👋', style: TextStyle(fontSize: 19)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                isKhmer
                    ? 'រៀបចំផែនការ · ចាត់ចែង · សម្រេចការងារ'
                    : 'Plan · Organize · Get Things Done',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: wm.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (onOpenNova != null) ...[
          const SizedBox(width: 8),
          BouncingInteractive(
            key: const ValueKey('home-nova-ai-button'),
            onTap: onOpenNova!,
            scaleFactor: 0.92,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF5B4DFF), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF5B4DFF).withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.sparkles,
                color: Colors.white,
                size: 20,
                semanticLabel: 'Open Nova AI',
              ),
            ),
          ),
        ],
        const SizedBox(width: 8),
        BouncingInteractive(
          key: bellKey,
          onTap: onOpenNotifications,
          scaleFactor: 0.92,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: wm.bgElevated,
              shape: BoxShape.circle,
              border: Border.all(color: wm.borderStrong, width: 1),
              boxShadow: wm.softShadow,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  hasBellActivity
                      ? CupertinoIcons.bell_fill
                      : CupertinoIcons.bell,
                  color: wm.textPrimary,
                  size: 21,
                  semanticLabel: isKhmer
                      ? 'បើកការជូនដំណឹង'
                      : 'Open notifications',
                ),
                if (hasBellActivity)
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3B30),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: wm.bgElevated, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
