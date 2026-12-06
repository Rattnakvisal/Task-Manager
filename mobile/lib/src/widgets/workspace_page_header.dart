import 'package:flutter/material.dart';

import '../app.dart';
import 'motion.dart';

/// Clean Tasks/Calendar-style header shared across workspace sub-tabs
/// (Tasks, Calendar, and Profile) so eyebrow pill, bold title, subtitle,
/// and circular icon actions stay consistent.
class WorkspacePageHeader extends StatelessWidget {
  const WorkspacePageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.eyebrowColor = brandPurple,
    this.emoji,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Color eyebrowColor;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: eyebrowColor.withValues(
                        alpha: wm.isDark ? 0.22 : 0.09,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 4.5,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: wm.isDark ? wm.brandForeground : eyebrowColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            eyebrow,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: wm.isDark
                                  ? wm.brandForeground
                                  : eyebrowColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: wm.textPrimary,
                            letterSpacing: -0.6,
                            height: 1.15,
                          ),
                        ),
                      ),
                      if (emoji != null) ...[
                        const SizedBox(width: 4),
                        Text(emoji!, style: const TextStyle(fontSize: 22)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: wm.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ],
          ],
        ),
      ],
    );
  }
}

/// Circular 40x40 action button used in `WorkspacePageHeader` trailing groups
/// (e.g. Tasks search/filter buttons and Profile setup/notifications buttons).
class WorkspaceHeaderCircleButton extends StatelessWidget {
  const WorkspaceHeaderCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.semanticLabel,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? semanticLabel;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final hasBadge = badgeCount > 0;
    final wm = context.wm;
    return BouncingInteractive(
      onTap: onTap,
      scaleFactor: 0.92,
      child: Container(
        width: 40,
        height: 40,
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
              icon,
              color: wm.textPrimary,
              size: 19,
              semanticLabel: semanticLabel,
            ),
            if (hasBadge)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 15,
                    minHeight: 15,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 3.5),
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
                        fontSize: 8.5,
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
    );
  }
}
