part of 'onboarding_screen.dart';

class _PriorityIllustration extends StatelessWidget {
  const _PriorityIllustration();

  @override
  Widget build(BuildContext context) => _TwinIPhoneStage(
    ambientColor: const Color(0xFFFBEADC),
    // Back Phone: Matrix & Priority distribution
    backPhone: _IPhoneDevice(
      width: 154,
      height: 236,
      isDark: true,
      dynamicIslandLabel: 'Matrix',
      dynamicIslandDotColor: const Color(0xFFE65100),
      elevation: 14,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'RADAR',
              style: TextStyle(
                color: Color(0xFF9F9DB2),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            _priorityBar('HIGH', '1 urgent', const Color(0xFFCE5354), 0.8),
            const SizedBox(height: 6),
            _priorityBar('MED', '2 scheduled', const Color(0xFF9F6815), 0.5),
            const SizedBox(height: 6),
            _priorityBar('LOW', '4 flexible', const Color(0xFF168268), 0.25),
          ],
        ),
      ),
    ),
    // Front Phone: Priority Cards Stack with glowing badges
    frontPhone: _IPhoneDevice(
      width: 178,
      height: 254,
      dynamicIslandLabel: 'High Priority',
      dynamicIslandDotColor: const Color(0xFFFF3B30),
      accentGlow: const Color(0xFFCE5354),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'PRIORITIES',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: _muted,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 6),
            _PriorityCard(
              title: 'Send project proposal',
              label: 'HIGH',
              detail: 'Due today \u00b7 9:00 AM',
              color: Color(0xFFCE5354),
              background: Color(0xFFFFE8E6),
            ),
            SizedBox(height: 6),
            _PriorityCard(
              title: 'Plan the week',
              label: 'MEDIUM',
              detail: 'See the bigger picture',
              color: Color(0xFF9F6815),
              background: Color(0xFFFFF0D5),
            ),
            SizedBox(height: 6),
            _PriorityCard(
              title: 'Read a chapter',
              label: 'LOW',
              detail: 'A little personal time',
              color: Color(0xFF168268),
              background: Color(0xFFE3F4EB),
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
              Icon(Icons.flag_rounded, color: wm.dangerFg, size: 18),
              const SizedBox(width: 8),
              Text(
                'Keep what matters\nfront & center.',
                style: TextStyle(
                  color: wm.textPrimary,
                  fontSize: 10.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  static Widget _priorityBar(
    String label,
    String count,
    Color color,
    double fraction,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            count,
            style: const TextStyle(color: Color(0xFFB9B5CD), fontSize: 7),
          ),
        ],
      ),
      const SizedBox(height: 2.5),
      Container(
        height: 3.5,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(2),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: fraction,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    ],
  );
}

class _PriorityCard extends StatelessWidget {
  const _PriorityCard({
    required this.title,
    required this.label,
    required this.detail,
    required this.color,
    required this.background,
  });

  final String title, label, detail;
  final Color color, background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFECEBF3)),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF31304F).withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 3,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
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
                style: const TextStyle(
                  color: _ink,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 7.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 6.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Slide 3: Progress & Wins (Twin iPhone with Progress Ring & Streak Badges)
// ---------------------------------------------------------------------------
