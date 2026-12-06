import 'package:flutter/material.dart';

import '../../app.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';

class AnalyticsView extends StatelessWidget {
  const AnalyticsView({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final isKm = state.isKhmer;
    final titleColor = wm.textPrimary;
    final subColor = wm.textMuted;
    final borderColor = wm.border;

    final tasks = state.tasks;
    final total = tasks.length;
    final completed = tasks.where((t) => t.completed).length;
    final pending = tasks.where((t) => t.status == 'pending').length;
    final inProgress = tasks.where((t) => t.status == 'in_progress').length;

    final high = tasks.where((t) => t.priority == 'high').length;
    final medium = tasks.where((t) => t.priority == 'medium').length;
    final low = tasks.where((t) => t.priority == 'low').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: brandPurple.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 4.5,
                  height: 4.5,
                  decoration: const BoxDecoration(
                    color: brandPurple,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  wmText(isKm, 'PRODUCTIVITY INSIGHTS', 'ការវិភាគផលិតភាព'),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: brandPurple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            wmText(isKm, 'Analytics', 'ស្ថិតិ'),
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: titleColor,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            wmText(
              isKm,
              'Performance & completion trends',
              'ការអនុវត្ត និងទំនោរនៃការបំពេញការងារ',
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: subColor,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 18),
          // Productivity Score Hero Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF4361EE),
                  Color(0xFF5B4DFF),
                  Color(0xFF6B48FF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: brandPurple.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                // Circular Ring with Smooth Count-up Animation
                SizedBox(
                  width: 76,
                  height: 76,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0.0,
                      end: total > 0
                          ? (completed / total).clamp(0.0, 1.0)
                          : 0.0,
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 750),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 74,
                            height: 74,
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.22,
                              ),
                              valueColor: const AlwaysStoppedAnimation(
                                Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            '${(value * 100).round()}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Productivity Score',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$completed of $total tasks completed so far.',
                        style: const TextStyle(
                          color: Color(0xFFD6DEFF),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Priority Breakdown Section
          Text(
            wmText(isKm, 'Priority Breakdown', 'ការបែងចែកតាមអាទិភាព'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildPriorityChip(
                  wm,
                  'High',
                  high,
                  wm.priorityFg('high'),
                  wm.priorityBg('high'),
                  wm.priorityBorder('high'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildPriorityChip(
                  wm,
                  'Medium',
                  medium,
                  wm.priorityFg('medium'),
                  wm.priorityBg('medium'),
                  wm.priorityBorder('medium'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildPriorityChip(
                  wm,
                  'Low',
                  low,
                  wm.priorityFg('low'),
                  wm.priorityBg('low'),
                  wm.priorityBorder('low'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Status Distribution Cards
          Text(
            wmText(isKm, 'Status Distribution', 'ការបែងចែកតាមស្ថានភាព'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: wm.cardDecoration(radius: 20, borderWidth: 1.2),
            child: Column(
              children: [
                _buildStatusRow(
                  wm,
                  'To Do',
                  pending,
                  total,
                  wm.infoFg,
                  Icons.radio_button_unchecked_rounded,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: borderColor),
                ),
                _buildStatusRow(
                  wm,
                  'In Progress',
                  inProgress,
                  total,
                  wm.warningFg,
                  Icons.play_arrow_outlined,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: borderColor),
                ),
                _buildStatusRow(
                  wm,
                  'Completed',
                  completed,
                  total,
                  wm.successFg,
                  Icons.check_circle_outline_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: wm.cardDecoration(radius: 20, borderWidth: 1.2),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wmText(isKm, 'Synced Streak', 'Streak សម្រេចបាន'),
                        style: TextStyle(fontSize: 12, color: subColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.streak.streakCount} 🔥',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wmText(isKm, 'Focus Time', 'ពេលវេលាផ្តោត'),
                        style: TextStyle(fontSize: 12, color: subColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${state.syncedTotalFocusMinutes}m',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityChip(
    WorkMindColors wm,
    String label,
    int count,
    Color color,
    Color bg,
    Color pillBorder,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: wm.cardDecoration(radius: 18, borderWidth: 1.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: pillBorder, width: 0.8),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: wm.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'tasks',
            style: TextStyle(
              fontSize: 11,
              color: wm.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(
    WorkMindColors wm,
    String label,
    int count,
    int total,
    Color color,
    IconData icon,
  ) {
    final ratio = total > 0 ? count / total : 0.0;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: wm.isDark ? 0.18 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: wm.textPrimary,
                    ),
                  ),
                  Text(
                    '$count (${(ratio * 100).toInt()}%)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: wm.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  color: color,
                  backgroundColor: wm.bgMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
