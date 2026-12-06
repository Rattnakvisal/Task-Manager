part of 'home_shell.dart';

extension _HomeProgress on _HomeShellState {
  Widget _buildMockupProgressAndStreakRow({
    required int total,
    required int completed,
    required int inProgress,
    required int pending,
    required double progressRatio,
    required StreakManager streak,
  }) {
    final wm = context.wm;

    Widget buildProgressCard() => BouncingInteractive(
      onTap: () => _selectTab(1),
      scaleFactor: 0.97,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: wm.cardDecoration(radius: 22, borderWidth: 1.2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: wm.brandSoftBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    CupertinoIcons.chart_bar_alt_fill,
                    color: wm.brandForeground,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Progress',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: wm.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        "This week's completion",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.5, color: wm.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                // Animated Donut circular progress ring
                SizedBox(
                  width: 78,
                  height: 78,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0.0,
                      end: progressRatio > 0 ? progressRatio : 0.04,
                    ),
                    duration: motionDuration(context, 750),
                    curve: Curves.easeOutCubic,
                    builder: (context, animRatio, _) {
                      final pct = (progressRatio * 100).round();
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 78,
                            height: 78,
                            child: CircularProgressIndicator(
                              value: animRatio,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: wm.brandSoftBg,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                wm.brand,
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedNumericText(
                                value: pct,
                                builder: (context, animatedPct) => Text(
                                  '$animatedPct%',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: wm.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              Text(
                                'Completed',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: wm.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 14),
                // Legend with Cupertino iOS Icons
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _progressLegendItem(
                        icon: CupertinoIcons.checkmark_circle_fill,
                        iconColor: wm.successFg,
                        count: completed,
                        label: 'Done',
                      ),
                      const SizedBox(height: 6),
                      _progressLegendItem(
                        icon: CupertinoIcons.play_circle_fill,
                        iconColor: wm.violetFg,
                        count: inProgress,
                        label: 'In Progress',
                      ),
                      const SizedBox(height: 6),
                      _progressLegendItem(
                        icon: CupertinoIcons.circle,
                        iconColor: wm.textFaint,
                        count: pending,
                        label: 'To Do',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stackVertically =
            constraints.maxWidth < 330 ||
            (textScale > 1.2 && constraints.maxWidth < 360);

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buildProgressCard(),
              const SizedBox(height: 12),
              AnimatedStreakCard(streak: streak),
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: buildProgressCard()),
              const SizedBox(width: 12),
              Expanded(flex: 4, child: AnimatedStreakCard(streak: streak)),
            ],
          ),
        );
      },
    );
  }

  Widget _progressLegendItem({
    required IconData icon,
    required Color iconColor,
    required int count,
    required String label,
  }) {
    final wm = context.wm;
    return Row(
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: wm.textPrimary,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: wm.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  // 6. "Upcoming Tasks" Card with Direct Calendar Connection
}
