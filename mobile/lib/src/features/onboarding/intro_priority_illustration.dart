part of 'onboarding_screen.dart';

class _PriorityIllustration extends StatefulWidget {
  const _PriorityIllustration({this.isKm = false});

  final bool isKm;

  @override
  State<_PriorityIllustration> createState() => _PriorityIllustrationState();
}

class _PriorityIllustrationState extends State<_PriorityIllustration> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;

    final cards = widget.isKm
        ? const [
            (
              'ផ្ញើសំណើគម្រោង',
              'HIGH',
              'ថ្ងៃនេះ · 9:00 AM',
              Color(0xFFDC2626),
              Color(0xFFFEE2E2),
            ),
            (
              'រៀបចំផែនការសប្តាហ៍',
              'MED',
              'មើលទិដ្ឋភាពរួម',
              Color(0xFFD97706),
              Color(0xFFFEF3C7),
            ),
            (
              'អានសៀវភៅ ១ ជំពូក',
              'LOW',
              'ពេលវេលាផ្ទាល់ខ្លួន',
              Color(0xFF059669),
              Color(0xFFD1FAE5),
            ),
          ]
        : const [
            (
              'Send project proposal',
              'HIGH',
              'Due today · 9:00 AM',
              Color(0xFFDC2626),
              Color(0xFFFEE2E2),
            ),
            (
              'Plan the week ahead',
              'MED',
              'See the bigger picture',
              Color(0xFFD97706),
              Color(0xFFFEF3C7),
            ),
            (
              'Read a chapter',
              'LOW',
              'A little personal time',
              Color(0xFF059669),
              Color(0xFFD1FAE5),
            ),
          ];

    return _TwinIPhoneStage(
      ambientColor: const Color(0xFFFBEADC),
      backPhone: _IPhoneDevice(
        width: 156,
        height: 238,
        isDark: true,
        dynamicIslandLabel: 'Focus · 25m',
        dynamicIslandDotColor: const Color(0xFF34C759),
        elevation: 14,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF5B4DFF).withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF818CF8).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: Color(0xFFA5B4FC),
                      size: 11,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '25:00',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isKm ? 'អាទិភាព' : 'RADAR',
                style: const TextStyle(
                  color: Color(0xFF9F9DB2),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              _priorityBar('HIGH', '1', const Color(0xFFF87171), 0.85),
              const SizedBox(height: 6),
              _priorityBar('MED', '2', const Color(0xFFFBBF24), 0.55),
              const SizedBox(height: 6),
              _priorityBar('LOW', '4', const Color(0xFF34D399), 0.30),
            ],
          ),
        ),
      ),
      frontPhone: _IPhoneDevice(
        width: 186,
        height: 256,
        isDark: wm.isDark,
        dynamicIslandLabel: switch (_selected) {
          0 => 'High Priority',
          1 => 'Medium Focus',
          _ => 'Flexible Goal',
        },
        dynamicIslandDotColor: cards[_selected].$4,
        accentGlow: cards[_selected].$4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      widget.isKm ? 'អាទិភាព' : 'PRIORITIES',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: wm.isDark ? const Color(0xFF94A3B8) : _muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 11,
                    color: wm.brandForeground,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _PriorityCard(
                  title: cards[i].$1,
                  label: cards[i].$2,
                  detail: cards[i].$3,
                  color: cards[i].$4,
                  background: cards[i].$5,
                  selected: _selected == i,
                  isDark: wm.isDark,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selected = i);
                  },
                ),
              ],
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
            Icon(Icons.flag_rounded, color: cards[_selected].$4, size: 18),
            const SizedBox(width: 8),
            Text(
              widget.isKm
                  ? 'ផ្តោតលើអ្វីដែលសំខាន់\nមុនគេជានិច្ច។'
                  : 'Keep what matters\nfront & center.',
              style: TextStyle(
                color: wm.textPrimary,
                fontSize: 10.5,
                height: 1.32,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _priorityBar(
    String label,
    String count,
    Color color,
    double fraction,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 7,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            count,
            style: const TextStyle(color: Color(0xFFB9B5CD), fontSize: 7),
          ),
        ],
      ),
      const SizedBox(height: 2.5),
      Container(
        height: 3.5,
        width: 78,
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
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String title, label, detail;
  final Color color, background;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: motionDuration(context, 180),
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? const Color(0xFF232842) : const Color(0xFFFAF9FF))
              : (isDark ? const Color(0xFF1A1F33) : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.55)
                : (isDark ? const Color(0xFF28324B) : const Color(0xFFECEBF3)),
            width: selected ? 1.2 : 1.0,
          ),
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
                    style: TextStyle(
                      color: isDark ? Colors.white : _ink,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? const Color(0xFF94A3B8) : _muted,
                      fontSize: 7.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
              decoration: BoxDecoration(
                color: isDark ? color.withValues(alpha: 0.22) : background,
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
      ),
    ),
  );
}
