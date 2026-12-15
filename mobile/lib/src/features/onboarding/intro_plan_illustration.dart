part of 'onboarding_screen.dart';

class _PlanIllustration extends StatefulWidget {
  const _PlanIllustration({this.isKm = false});

  final bool isKm;

  @override
  State<_PlanIllustration> createState() => _PlanIllustrationState();
}

class _PlanIllustrationState extends State<_PlanIllustration> {
  final List<bool> _done = [true, false, false];

  void _toggle(int index) {
    HapticFeedback.selectionClick();
    setState(() => _done[index] = !_done[index]);
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final doneCount = _done.where((d) => d).length;
    final allDone = doneCount == _done.length;

    final tasks = widget.isKm
        ? const [
            ('បញ្ចប់ផែនការគម្រោង', 'ការងារ · 10:00 AM'),
            ('សម្រាកបន្តិច', 'ផ្ទាល់ខ្លួន · 12:30 PM'),
            ('រៀនអ្វីថ្មីៗ', 'សិក្សា · 5:00 PM'),
          ]
        : const [
            ('Finish project plan', 'Work · 10:00 AM'),
            ('A moment to recharge', 'Personal · 12:30 PM'),
            ('Learn something new', 'Study · 5:00 PM'),
          ];

    return _TwinIPhoneStage(
      ambientColor: const Color(0xFFECE9FF),
      backPhone: _IPhoneDevice(
        width: 156,
        height: 238,
        isDark: true,
        dynamicIslandLabel: widget.isKm ? 'ថ្ងៃនេះ' : 'Schedule',
        dynamicIslandDotColor: const Color(0xFF7C6FFF),
        elevation: 14,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isKm ? 'ថ្ងៃនេះ' : 'TODAY',
                style: const TextStyle(
                  color: Color(0xFFA5B4FC),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              _miniScheduleBlock(
                time: '10:00 AM',
                title: widget.isKm ? 'ពិនិត្យផែនការ' : 'Plan review',
                color: const Color(0xFF6D5FFF),
              ),
              const SizedBox(height: 5),
              _miniScheduleBlock(
                time: '12:30 PM',
                title: widget.isKm ? 'សម្រាក' : 'Recharge',
                color: const Color(0xFF3B82F6),
              ),
              const SizedBox(height: 5),
              _miniScheduleBlock(
                time: '05:00 PM',
                title: widget.isKm ? 'រៀនសូត្រ' : 'Study block',
                color: const Color(0xFF10B981),
              ),
            ],
          ),
        ),
      ),
      frontPhone: _IPhoneDevice(
        width: 186,
        height: 256,
        isDark: wm.isDark,
        dynamicIslandLabel: allDone
            ? (widget.isKm ? 'រួចរាល់!' : 'All clear!')
            : 'Plan · $doneCount/3',
        dynamicIslandDotColor: allDone
            ? const Color(0xFF34C759)
            : const Color(0xFF6D5FFF),
        accentGlow: brandPurple,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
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
                      width: 19,
                      height: 19,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.isKm ? 'ផែនការថ្ងៃនេះ' : 'Daily Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: wm.isDark ? Colors.white : _ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: allDone
                          ? const Color(0xFF10B981).withValues(alpha: 0.16)
                          : (wm.isDark
                                ? Colors.white.withValues(alpha: 0.1)
                                : const Color(0xFFEFEFF8)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$doneCount/3 ${widget.isKm ? 'រួច' : 'done'}',
                      style: TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        color: allDone
                            ? const Color(0xFF10B981)
                            : (wm.isDark ? const Color(0xFFCBD5E1) : _muted),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < tasks.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _InteractiveSampleTask(
                  title: tasks[i].$1,
                  subtitle: tasks[i].$2,
                  done: _done[i],
                  isDark: wm.isDark,
                  onTap: () => _toggle(i),
                ),
              ],
            ],
          ),
        ),
      ),
      floatingBadge: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: allDone
                ? const [Color(0xFF059669), Color(0xFF10B981)]
                : const [brandPurple, Color(0xFF7C3AED)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: (allDone ? const Color(0xFF10B981) : brandPurple)
                  .withValues(alpha: 0.30),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              allDone ? Icons.celebration_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 19,
            ),
            const SizedBox(width: 8),
            Text(
              allDone
                  ? (widget.isKm
                        ? 'សម្រេចបានទាំងអស់!\nអស្ចារ្យណាស់!'
                        : 'All 3 checked off!\nClean momentum.')
                  : (widget.isKm
                        ? 'ចុចលើកិច្ចការ\nដើម្បីសាកល្បង!'
                        : 'One less thing\non your mind.'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _miniScheduleBlock({
    required String time,
    required String title,
    required Color color,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: color.withValues(alpha: 0.38), width: 0.8),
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
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 6.8,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InteractiveSampleTask extends StatelessWidget {
  const _InteractiveSampleTask({
    required this.title,
    required this.subtitle,
    required this.done,
    required this.isDark,
    required this.onTap,
  });

  final String title, subtitle;
  final bool done;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = done
        ? (isDark ? const Color(0xFF212642) : const Color(0xFFF5F3FF))
        : (isDark ? const Color(0xFF1D2238) : Colors.white);
    final border = done
        ? (isDark ? const Color(0xFF4338CA) : const Color(0xFFDDD6FE))
        : (isDark ? const Color(0xFF2A324D) : const Color(0xFFECECF4));
    final titleColor = done
        ? (isDark ? const Color(0xFF94A3B8) : _muted)
        : (isDark ? Colors.white : _ink);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: motionDuration(context, 180),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              TaskSparkleBurst(
                trigger: done,
                color: brandPurple,
                child: Icon(
                  done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 17,
                  color: done
                      ? brandPurple
                      : (isDark
                            ? const Color(0xFF64748B)
                            : const Color(0xFFCBC9DC)),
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
                        color: titleColor,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w700,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? const Color(0xFF94A3B8) : _muted,
                        fontSize: 7.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
