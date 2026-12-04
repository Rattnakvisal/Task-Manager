import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'motion.dart';

/// Top header shared by the Home and Profile views so navigation between
/// tabs keeps the greeting bar and notification bell aligned cleanly.
class WorkspaceHomeHeader extends StatelessWidget {
  const WorkspaceHomeHeader({
    super.key,
    required this.state,
    required this.onOpenNotifications,
    this.bellKey,
  });

  final AppState state;
  final VoidCallback onOpenNotifications;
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
    final initial = parts.isNotEmpty ? parts.first[0].toUpperCase() : 'C';
    final isKhmer = state.isKhmer;
    final badgeCount = state.unreadAlertCount + state.unreadReminderCount;
    final hasBellActivity = badgeCount > 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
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
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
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
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        BouncingInteractive(
          key: bellKey,
          onTap: onOpenNotifications,
          scaleFactor: 0.92,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  hasBellActivity
                      ? CupertinoIcons.bell_fill
                      : CupertinoIcons.bell,
                  color: const Color(0xFF1E293B),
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
                        border: Border.all(color: Colors.white, width: 1.5),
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
