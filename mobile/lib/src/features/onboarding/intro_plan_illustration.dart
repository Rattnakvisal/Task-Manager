part of 'onboarding_screen.dart';

class _PlanIllustration extends StatelessWidget {
  const _PlanIllustration();

  @override
  Widget build(BuildContext context) => _TwinIPhoneStage(
    ambientColor: const Color(0xFFECE9FF),
    // Back Phone: Calendar & Scheduled Timeline
    backPhone: _IPhoneDevice(
      width: 154,
      height: 236,
      isDark: true,
      dynamicIslandLabel: 'Oct 24',
      dynamicIslandDotColor: const Color(0xFF5B4DFF),
      elevation: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TODAY',
              style: TextStyle(
                color: Color(0xFF9F9DB2),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            _miniScheduleBlock(
              time: '10:00 AM',
              title: 'Project review',
              color: const Color(0xFF5B4DFF),
            ),
            const SizedBox(height: 5),
            _miniScheduleBlock(
              time: '12:30 PM',
              title: 'Recharge break',
              color: const Color(0xFF3864ED),
            ),
            const SizedBox(height: 5),
            _miniScheduleBlock(
              time: '05:00 PM',
              title: 'Learn & focus',
              color: const Color(0xFF168268),
            ),
          ],
        ),
      ),
    ),
    // Front Phone: Daily Plan with interactive checked task
    frontPhone: _IPhoneDevice(
      width: 178,
      height: 254,
      dynamicIslandLabel: 'Focus \u00b7 25m',
      dynamicIslandDotColor: const Color(0xFF34C759),
      accentGlow: brandPurple,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/logo/app_logo.png',
                    semanticLabel: 'Work-Mind logo',
                    width: 20,
                    height: 20,
                  ),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Daily Plan',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFEFF8),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    '3 tasks',
                    style: TextStyle(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w700,
                      color: _muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const _SampleTask(
              title: 'Finish project plan',
              subtitle: 'Work \u00b7 10:00 AM',
              done: true,
            ),
            const SizedBox(height: 8),
            const _SampleTask(
              title: 'A moment to recharge',
              subtitle: 'Personal \u00b7 12:30 PM',
            ),
            const SizedBox(height: 8),
            const _SampleTask(
              title: 'Learn something new',
              subtitle: 'Personal \u00b7 5:00 PM',
            ),
          ],
        ),
      ),
    ),
    floatingBadge: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: brandPurple,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: brandPurple.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Text(
            'One less thing\non your mind.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  static Widget _miniScheduleBlock({
    required String time,
    required String title,
    required Color color,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
    ),
    child: Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                time,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 7,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SampleTask extends StatelessWidget {
  const _SampleTask({
    required this.title,
    required this.subtitle,
    this.done = false,
  });

  final String title, subtitle;
  final bool done;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    decoration: BoxDecoration(
      color: done ? const Color(0xFFF6F5FD) : Colors.white,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(
        color: done ? const Color(0xFFE4E1FA) : const Color(0xFFF0F0F5),
      ),
    ),
    child: Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 18,
          color: done ? brandPurple : const Color(0xFFD4D3E2),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: done ? _muted : _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: _muted, fontSize: 8),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Slide 2: Priorities (Twin iPhone with Priority Stacking & Alert Badges)
// ---------------------------------------------------------------------------
