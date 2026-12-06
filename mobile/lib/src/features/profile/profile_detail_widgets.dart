part of 'profile_view.dart';

class _HairlineDivider extends StatelessWidget {
  const _HairlineDivider();

  @override
  Widget build(BuildContext context) =>
      Divider(height: 22, color: context.wm.divider);
}

class _StructuredDetailRow extends StatelessWidget {
  const _StructuredDetailRow({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.multiline = false,
    this.muted = false,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final bool multiline;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Row(
      crossAxisAlignment: multiline
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        _IconSquircle(icon: icon, color: tint, size: 34, iconSize: 17),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: wm.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
                  height: 1.35,
                  color: muted ? wm.textFaint : wm.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileGroupBlock extends StatelessWidget {
  const _ProfileGroupBlock({
    required this.icon,
    required this.tint,
    required this.title,
    required this.rows,
    this.badge,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String? badge;
  final List<(String, String, bool)> rows;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _IconSquircle(icon: icon, color: tint, size: 34, iconSize: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: wm.textPrimary,
                    ),
                  ),
                  if (badge != null && badge!.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: wm.isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: wm.isDark
                              ? Color.lerp(tint, Colors.white, 0.35)!
                              : tint,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    rows[i].$1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: wm.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: rows[i].$3
                          ? FontWeight.w500
                          : FontWeight.w700,
                      color: rows[i].$3 ? wm.textFaint : wm.textPrimary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _TagChipGroup extends StatelessWidget {
  const _TagChipGroup({
    required this.icon,
    required this.tint,
    required this.label,
    required this.tags,
    required this.bgColor,
    required this.fgColor,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final List<String> tags;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _IconSquircle(icon: icon, color: tint, size: 32, iconSize: 16),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: wm.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final tag in tags)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: fgColor.withValues(alpha: 0.18)),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _IconSquircle extends StatelessWidget {
  const _IconSquircle({
    required this.icon,
    required this.color,
    this.size = 38,
    this.iconSize = 19,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, size: iconSize, color: color),
  );
}
