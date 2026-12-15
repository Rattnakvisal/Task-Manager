part of 'onboarding_screen.dart';

class _ProgressIllustration extends StatefulWidget {
  const _ProgressIllustration({this.isKm = false});

  final bool isKm;

  @override
  State<_ProgressIllustration> createState() => _ProgressIllustrationState();
}

class _ProgressIllustrationState extends State<_ProgressIllustration> {
  int _promptIndex = 0;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;

    final prompts = widget.isKm
        ? const [
            (
              'រៀបចំថ្ងៃនេះ',
              'Nova AI បានរៀបចំជំហាន ៣ សម្រាប់អាទិភាពខ្ពស់ និងវគ្គ Focus ២៥ នាទីរួចរាល់!',
            ),
            (
              'ការជូនដំណឹង',
              'ការជូនដំណឹងភ្លាមៗត្រូវបានភ្ជាប់ទាំង Web និង Mobile រួចរាល់។',
            ),
          ]
        : const [
            (
              'Plan my day',
              '3 high-impact steps & a 25m focus sprint tailored to your profile.',
            ),
            (
              'Smart alerts',
              'Instant reminders & 7-day streak milestones synced across web & mobile.',
            ),
          ];

    return _TwinIPhoneStage(
      ambientColor: const Color(0xFFE0F2EB),
      // Back Phone: Real-time Alerts & 7-day Streak Sync
      backPhone: _IPhoneDevice(
        width: 156,
        height: 238,
        isDark: wm.isDark,
        dynamicIslandLabel: 'Streak · 7d',
        dynamicIslandDotColor: const Color(0xFFFF9500),
        elevation: 14,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isKm ? 'ការជូនដំណឹង' : 'ALERTS',
                style: TextStyle(
                  color: wm.isDark ? const Color(0xFF94A3B8) : _muted,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              _alertMiniPill(
                icon: Icons.notifications_active_rounded,
                color: const Color(0xFF059669),
                label: widget.isKm ? 'ដល់ម៉ោង 9:00' : 'Due 9:00 AM',
                isDark: wm.isDark,
              ),
              const SizedBox(height: 5),
              _alertMiniPill(
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFF59E0B),
                label: widget.isKm ? 'Streak ៧ថ្ងៃ' : '7d streak',
                isDark: wm.isDark,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final day in ['M', 'T', 'W', 'T', 'F'])
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: Column(
                        children: [
                          Container(
                            width: 13,
                            height: 13,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 8,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            day,
                            style: TextStyle(
                              color: wm.isDark
                                  ? const Color(0xFF94A3B8)
                                  : _muted,
                              fontSize: 6,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      // Front Phone: Nova AI Copilot + Profile Personalization Preview
      frontPhone: _IPhoneDevice(
        width: 186,
        height: 256,
        isDark: true,
        dynamicIslandLabel: 'Nova AI',
        dynamicIslandDotColor: const Color(0xFF34D399),
        accentGlow: const Color(0xFF10B981),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF10B981)],
                      ),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nova Copilot',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          widget.isKm ? 'ប្រវត្តិរូប Synced' : 'Profile synced',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF6EE7B7),
                            fontSize: 7.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 0.85),
                      duration: motionDuration(context, 750),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, _) => Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _ProgressRing(progress)),
                          ),
                          Text(
                            '${(progress * 100).round()}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < prompts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _promptIndex = i);
                        },
                        borderRadius: BorderRadius.circular(7),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _promptIndex == i
                                ? const Color(0xFF5B4DFF)
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: _promptIndex == i
                                  ? const Color(0xFFA5B4FC)
                                  : Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                          child: Text(
                            prompts[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 7.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF34D399).withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFF6EE7B7),
                          size: 10,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.isKm ? 'ការណែនាំផ្ទាល់ខ្លួន' : 'Tailored to you',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      prompts[_promptIndex].$2,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sync_rounded,
                      color: Color(0xFF6EE7B7),
                      size: 11,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.isKm ? 'Web + Mobile Sync' : 'Web & Mobile synced',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFA7F3D0),
                          fontSize: 7.5,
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
      floatingBadge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: wm.bgElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: wm.border),
          boxShadow: wm.softShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: wm.successFg,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              widget.isKm ? 'Nova រួចរាល់សម្រាប់អ្នក' : 'Nova + Alerts ready.',
              style: TextStyle(
                color: wm.textPrimary,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _alertMiniPill({
    required IconData icon,
    required Color color,
    required String label,
    required bool isDark,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    decoration: BoxDecoration(
      color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF3F6FB),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 11),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? Colors.white : _ink,
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ProgressRing extends CustomPainter {
  const _ProgressRing(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF38354E);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2, false, paint);
    paint.color = const Color(0xFF34D399);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRing oldDelegate) =>
      oldDelegate.progress != progress;
}
