part of 'onboarding_screen.dart';

class _ProgressIllustration extends StatelessWidget {
  const _ProgressIllustration();

  @override
  Widget build(BuildContext context) => _TwinIPhoneStage(
    ambientColor: const Color(0xFFE0F2EB),
    // Back Phone: 7-Day Streak & Insights
    backPhone: _IPhoneDevice(
      width: 154,
      height: 236,
      dynamicIslandLabel: 'Streak \u00b7 7d',
      dynamicIslandDotColor: const Color(0xFFFF9500),
      elevation: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'THIS WEEK',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final day in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                  Column(
                    children: [
                      Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: const Color(0xFF168268),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        day,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 6.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F8F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: Color(0xFFFF9500),
                    size: 16,
                  ),
                  SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '7-day streak active!',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    // Front Phone: Midnight Edition with Animated 75% Progress Ring
    frontPhone: _IPhoneDevice(
      width: 178,
      height: 254,
      isDark: true,
      dynamicIslandLabel: 'Goal 75%',
      dynamicIslandDotColor: const Color(0xFF34C759),
      accentGlow: const Color(0xFF168268),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Look at you go.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Daily completion',
              style: TextStyle(color: Color(0xFFB9B5CD), fontSize: 8),
            ),
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 72,
                height: 72,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 0.75),
                  duration: motionDuration(context, 750),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _ProgressRing(progress)),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '3 of 4 tasks done',
                  style: TextStyle(
                    color: Color(0xFF9DE5C8),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    floatingBadge: Builder(
      builder: (context) {
        final wm = context.wm;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: wm.bgElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: wm.border),
            boxShadow: wm.softShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.trending_up_rounded, color: wm.successFg, size: 20),
              const SizedBox(width: 8),
              Text(
                'That is progress.',
                style: TextStyle(
                  color: wm.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _ProgressRing extends CustomPainter {
  const _ProgressRing(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF38354E);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, paint);
    paint.color = const Color(0xFF34C759);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRing oldDelegate) =>
      oldDelegate.progress != progress;
}
