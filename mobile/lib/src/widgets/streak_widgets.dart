import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../state/streak_manager.dart';
import '../theme/workmind_theme.dart';
import 'motion.dart';
import 'sweet_alert.dart';

/// Renders the Flame - Streak.json Lottie animation with an explicit controller
/// so it never freezes or loops onto the invisible scale-0 intro frame.
class StreakFlameLottie extends StatefulWidget {
  const StreakFlameLottie({
    super.key,
    this.width = 32,
    this.height = 32,
    this.fit = BoxFit.contain,
  });

  final double width;
  final double height;
  final BoxFit fit;

  @override
  State<StreakFlameLottie> createState() => _StreakFlameLottieState();
}

class _StreakFlameLottieState extends State<StreakFlameLottie>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 0.42,
      duration: const Duration(milliseconds: 2200),
    );
  }

  void _syncAnimation(BuildContext context) {
    if (!_loaded) return;
    final shouldAnimate =
        !isRunningInTest && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        // Skip frames 0..12 (0.0..0.16) where the Lottie scale intro starts at 0.
        _controller.repeat(min: 0.18, max: 0.98, reverse: false);
      }
    } else {
      _controller.stop();
      _controller.value = 0.42;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Lottie.asset(
        'assets/animations/Flame - Streak.json',
        controller: _controller,
        fit: widget.fit,
        onLoaded: (composition) {
          _loaded = true;
          _controller.duration = composition.duration;
          if (mounted) _syncAnimation(context);
        },
        errorBuilder: (context, error, stackTrace) {
          return Lottie.asset(
            'assets/animation/Flame - Streak.json',
            controller: _controller,
            fit: widget.fit,
            onLoaded: (composition) {
              _loaded = true;
              _controller.duration = composition.duration;
              if (mounted) _syncAnimation(context);
            },
            errorBuilder: (ctx, err, st) => const Icon(
              CupertinoIcons.flame_fill,
              color: Color(0xFFEA580C),
            ),
          );
        },
      ),
    );
  }
}

/// Interactive Animated Streak Card displayed on the Home Dashboard.
class AnimatedStreakCard extends StatefulWidget {
  const AnimatedStreakCard({
    super.key,
    required this.streak,
    this.onTap,
  });

  final StreakManager streak;
  final VoidCallback? onTap;

  @override
  State<AnimatedStreakCard> createState() => _AnimatedStreakCardState();
}

class _AnimatedStreakCardState extends State<AnimatedStreakCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _glowAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (!isRunningInTest) {
      _pulseController.repeat(reverse: true);
    }

    _glowAnimation = Tween<double>(begin: 0.16, end: 0.44).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    _scaleAnimation = Tween<double>(begin: 0.97, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.streak.streakCount;
    final weeklyDays = widget.streak.getWeeklyStatus();
    final increasedToday = weeklyDays.any(
      (day) => day.isToday && day.isCompleted,
    );
    final disableMotion =
        MediaQuery.disableAnimationsOf(context) || isRunningInTest;

    return BouncingInteractive(
      onTap: () {
        if (widget.onTap != null) {
          widget.onTap!();
        } else {
          showStreakCelebrationSheet(context, widget.streak);
        }
      },
      scaleFactor: 0.96,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final wm = context.wm;
          final pulse = disableMotion ? 0.3 : _pulseController.value;
          final glow = disableMotion ? 0.25 : _glowAnimation.value;
          final flameScale = disableMotion ? 1.0 : _scaleAnimation.value;

          return Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  wm.streakStart,
                  wm.streakEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: wm.streakBorder.withValues(
                  alpha: 0.55 + 0.45 * pulse,
                ),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withValues(
                    alpha: glow * (wm.isDark ? 0.22 : 0.34),
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 5),
                ),
                BoxShadow(
                  color: wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with iOS-style squircle flame badge
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: wm.isDark
                              ? const [Color(0xFF451A03), Color(0xFF78350F)]
                              : const [Color(0xFFFFEDD5), Color(0xFFFDE68A)],
                        ),
                        borderRadius: BorderRadius.circular(9),
                        border: wm.isDark
                            ? Border.all(color: const Color(0x55F59E0B))
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(
                              alpha: glow * 0.65,
                            ),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          CupertinoIcons.flame_fill,
                          color: wm.isDark
                              ? const Color(0xFFFB923C)
                              : const Color(0xFFEA580C),
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Streak',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: wm.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Row(
                            children: [
                              if (increasedToday)
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    color: wm.successFg,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: wm.successFg.withValues(
                                          alpha: 0.6,
                                        ),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              Flexible(
                                child: Text(
                                  count == 0
                                      ? 'Start today'
                                      : increasedToday
                                          ? 'Active today'
                                          : 'Keep it up',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: increasedToday || count == 0
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: increasedToday
                                        ? wm.successFg
                                        : count == 0
                                            ? wm.warningFg
                                            : wm.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Centerpiece Flame - Streak.json with glowing radial aura & mini sparks
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft warm halo behind Flame - Streak.json
                      Container(
                        width: 70 * flameScale,
                        height: 70 * flameScale,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFFF59E0B)
                                  .withValues(alpha: glow * 0.45),
                              const Color(0xFFEA580C)
                                  .withValues(alpha: glow * 0.14),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      if (count > 0 && !disableMotion)
                        SizedBox(
                          width: 82,
                          height: 74,
                          child: CustomPaint(
                            painter: _MiniSparksPainter(
                              controller: _pulseController,
                            ),
                          ),
                        ),
                      Transform.translate(
                        offset: Offset(0, disableMotion ? 0 : -2.5 * pulse),
                        child: Transform.scale(
                          scale: flameScale,
                          child: const StreakFlameLottie(
                            width: 62,
                            height: 68,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),

                // Animated Count
                Center(
                  child: AnimatedNumericText(
                    value: count,
                    builder: (context, animatedCount) => Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$animatedCount',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFEA580C),
                            letterSpacing: -0.6,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          count == 1 ? 'Day' : 'Days',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFD97706),
                            height: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Compact 7-day weekly momentum dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: weeklyDays.map((day) {
                    final active = day.isCompleted;
                    return Tooltip(
                      message: day.dayLabel,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        width: day.isToday ? 10 : 7,
                        height: day.isToday ? 10 : 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active
                              ? (day.isToday
                                    ? const Color(0xFFEA580C)
                                    : const Color(0xFFF59E0B))
                              : wm.bgMuted,
                          border: day.isToday && !active
                              ? Border.all(
                                  color: const Color(0xFFF59E0B),
                                  width: 1.5,
                                )
                              : null,
                          boxShadow: active && day.isToday
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFEA580C)
                                        .withValues(alpha: 0.45),
                                    blurRadius: 5,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Lightweight spark particles floating around the Home Streak Flame.
class _MiniSparksPainter extends CustomPainter {
  _MiniSparksPainter({required this.controller}) : super(repaint: controller);

  final Animation<double> controller;

  @override
  void paint(Canvas canvas, Size size) {
    final t = controller.value;
    final sparks = [
      (dx: 0.22, dy: 0.72, speed: 1.0, r: 2.0, color: const Color(0xFFFBBF24)),
      (dx: 0.78, dy: 0.65, speed: 1.3, r: 1.8, color: const Color(0xFFEA580C)),
      (dx: 0.30, dy: 0.42, speed: 0.85, r: 1.6, color: const Color(0xFFFDE047)),
      (dx: 0.72, dy: 0.36, speed: 1.15, r: 2.1, color: const Color(0xFFF59E0B)),
    ];

    for (final s in sparks) {
      final phase = (t * s.speed) % 1.0;
      final x = size.width * s.dx + math.sin(phase * math.pi * 2) * 3.5;
      final y = size.height * s.dy - phase * 18;
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = s.color.withValues(alpha: alpha * 0.85)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(x, y), s.r * (0.6 + 0.4 * alpha), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniSparksPainter oldDelegate) => false;
}

/// Particle model for realistic fire ember floating animation
class _FireEmber {
  _FireEmber({
    required this.xFrac,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.life,
    required this.maxLife,
  });

  double xFrac;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double life;
  double maxLife;

  void update(math.Random rng) {
    xFrac += vx;
    y += vy;
    life -= 0.018;
    if (life <= 0) {
      const emberColors = [
        Color(0xFFFDE047),
        Color(0xFFF59E0B),
        Color(0xFFEA580C),
        Color(0xFFEF4444),
      ];
      xFrac = 0.5 + (rng.nextDouble() - 0.5) * 0.32;
      y = 112 + rng.nextDouble() * 30;
      vx = (rng.nextDouble() - 0.5) * 0.0045;
      vy = -1.0 - rng.nextDouble() * 2.1;
      life = 1.0;
      size = 2.8 + rng.nextDouble() * 3.8;
      color = emberColors[rng.nextInt(emberColors.length)];
    }
  }
}

/// Custom painter for animated particles & flames in celebration modal (repaints without rebuilding tree)
class _EmberParticlesPainter extends CustomPainter {
  _EmberParticlesPainter({
    required this.embers,
    required this.controller,
    required this.rng,
  }) : super(repaint: controller);

  final List<_FireEmber> embers;
  final Animation<double> controller;
  final math.Random rng;

  @override
  void paint(Canvas canvas, Size size) {
    for (final ember in embers) {
      ember.update(rng);
      if (ember.life <= 0) continue;
      final progress = (ember.life / ember.maxLife).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = ember.color.withValues(alpha: progress * 0.85)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(ember.xFrac * size.width, ember.y),
        ember.size * progress,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmberParticlesPainter old) => false;
}

/// Displays the full animated Daily Streak modal card
void showStreakCelebrationSheet(BuildContext context, StreakManager streak) {
  showWorkMindModalCard<void>(
    context,
    barrierLabel: 'Daily Streak',
    builder: (ctx) => _StreakCelebrationSheetContent(streak: streak),
  );
}

class _StreakCelebrationSheetContent extends StatefulWidget {
  const _StreakCelebrationSheetContent({required this.streak});

  final StreakManager streak;

  @override
  State<_StreakCelebrationSheetContent> createState() =>
      _StreakCelebrationSheetContentState();
}

class _StreakCelebrationSheetContentState
    extends State<_StreakCelebrationSheetContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flameController;

  final List<_FireEmber> _embers = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();

    _flameController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (!isRunningInTest) {
      _flameController.repeat();
    }

    _spawnEmbers();
  }

  void _spawnEmbers() {
    const emberColors = [
      Color(0xFFFDE047), // bright gold
      Color(0xFFF59E0B), // amber
      Color(0xFFEA580C), // orange
      Color(0xFFEF4444), // fire red
    ];

    for (int i = 0; i < 28; i++) {
      _embers.add(
        _FireEmber(
          xFrac: 0.5 + (_rng.nextDouble() - 0.5) * 0.34,
          y: 90 + _rng.nextDouble() * 50,
          vx: (_rng.nextDouble() - 0.5) * 0.0045,
          vy: -1.0 - _rng.nextDouble() * 2.2,
          size: 3.0 + _rng.nextDouble() * 4.0,
          color: emberColors[_rng.nextInt(emberColors.length)],
          life: 0.2 + _rng.nextDouble() * 0.8,
          maxLife: 1.0,
        ),
      );
    }
  }

  @override
  void dispose() {
    _flameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.streak.streakCount;
    final weeklyDays = widget.streak.getWeeklyStatus();
    final nextMilestone = widget.streak.nextMilestone;
    final progress = widget.streak.milestoneProgress;
    final disableMotion =
        MediaQuery.disableAnimationsOf(context) || isRunningInTest;

    return WorkMindModalCard(
      badgeLabel: 'DAILY STREAK',
      title: count == 0 ? 'Start Your Streak!' : '$count Day Streak!',
      subtitle: count == 0
          ? 'Save or complete a task, or finish a focus session to start! 🔥'
          : weeklyDays.any((day) => day.isToday && day.isCompleted)
          ? "You're on fire! 🔥 Keep it going tomorrow!"
          : 'Take action on a task today to keep your streak going.',
      palette: WorkMindModalPalette.warning,
      maxWidth: 400,
      customOrb: SizedBox(
        height: 136,
        width: 240,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!disableMotion)
              Positioned.fill(
                child: CustomPaint(
                  painter: _EmberParticlesPainter(
                    embers: _embers,
                    controller: _flameController,
                    rng: _rng,
                  ),
                ),
              ),
            AnimatedBuilder(
              animation: _flameController,
              builder: (context, child) {
                final breath = disableMotion
                    ? 0.0
                    : math.sin(_flameController.value * 2 * math.pi);
                final scale = 1.0 + 0.08 * breath;
                final glow = 0.4 + 0.25 * breath;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 124 * scale,
                      height: 124 * scale,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(
                              0xFFF59E0B,
                            ).withValues(alpha: glow * 0.48),
                            const Color(
                              0xFFEA580C,
                            ).withValues(alpha: glow * 0.22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 84 * (1.0 - 0.04 * breath),
                      height: 84 * (1.0 - 0.04 * breath),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (context.isDark
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFFEF3C7))
                            .withValues(alpha: context.isDark ? 0.16 : 0.45),
                      ),
                    ),
                    Transform.scale(
                      scale: scale,
                      child: const StreakFlameLottie(
                        width: 92,
                        height: 108,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      body: Builder(
        builder: (innerCtx) {
          final wm = innerCtx.wm;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 7-Day Activity Week Strip
              StaggeredSectionEntrance(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: wm.subtleDecoration(radius: 20, borderWidth: 1.2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Text(
                              'Weekly Activity',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: wm.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: wm.warningBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: wm.warningBorder),
                              ),
                              child: Text(
                                '$count Active Days',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: wm.warningFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (var i = 0; i < weeklyDays.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              _buildWeekDayCircle(wm, weeklyDays[i]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Milestone Banner with Animated Progress
              StaggeredSectionEntrance(
                index: 1,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: wm.isDark
                          ? const [Color(0xFF21170B), Color(0xFF2B1C0E)]
                          : const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: wm.warningBorder,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            nextMilestone.icon,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Next Goal: ${nextMilestone.title}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: wm.isDark
                                        ? const Color(0xFFFDE68A)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                                Text(
                                  count >= nextMilestone.targetDays
                                      ? 'Milestone unlocked! Congratulations!'
                                      : '${nextMilestone.targetDays - count} days left to achieve milestone',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: wm.warningFg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedNumericText(
                            value: (progress * 100).toInt(),
                            builder: (context, pct) => Text(
                              '$pct%',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: wm.isDark
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: progress.clamp(0, 1),
                        ),
                        duration: motionDuration(context, 700),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: val,
                            minHeight: 7,
                            backgroundColor: wm.isDark
                                ? const Color(0x40F59E0B)
                                : const Color(0xFFFDE68A),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFEA580C),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Stats 3-Grid with iOS Cupertino Icons
              StaggeredSectionEntrance(
                index: 2,
                child: Row(
                  children: [
                    _buildStatPill(
                      wm: wm,
                      label: 'Current',
                      value: '$count Days',
                      icon: CupertinoIcons.flame_fill,
                      iconColor: const Color(0xFFEA580C),
                    ),
                    const SizedBox(width: 8),
                    _buildStatPill(
                      wm: wm,
                      label: 'Longest',
                      value: '${widget.streak.longestStreak} Days',
                      icon: CupertinoIcons.rosette,
                      iconColor: const Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    _buildStatPill(
                      wm: wm,
                      label: 'Total',
                      value: '${widget.streak.totalActiveDays} Days',
                      icon: CupertinoIcons.calendar_today,
                      iconColor: wm.brandForeground,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Save or complete a task, or finish a focus session to earn one active day. Multiple actions count once. History is synced with your workspace.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: wm.textMuted),
              ),
            ],
          );
        },
      ),
      footer: WorkMindGradientButton(
        label: 'Keep It Burning 🔥',
        palette: const WorkMindModalPalette(
          primary: Color(0xFFEA580C),
          secondary: Color(0xFFF59E0B),
          softBg: Color(0xFFFFFBEB),
        ),
        onTap: () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildWeekDayCircle(WorkMindColors wm, DayStreakInfo day) {
    if (day.isToday && day.isCompleted) {
      return Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFEA580C), Color(0xFFF59E0B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: StreakFlameLottie(
                width: 24,
                height: 24,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            day.dayLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: wm.isDark
                  ? const Color(0xFFFB923C)
                  : const Color(0xFFEA580C),
            ),
          ),
        ],
      );
    }

    if (day.isCompleted) {
      return Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: wm.warningBg,
              border: Border.all(color: wm.warningBorder, width: 1.5),
            ),
            child: Center(
              child: Icon(
                CupertinoIcons.checkmark_alt,
                color: wm.warningFg,
                size: 19,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            day.dayLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: wm.warningFg,
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: wm.bgMuted,
            border: Border.all(
              color: day.isToday ? const Color(0xFFEA580C) : wm.border,
              width: 1.2,
            ),
          ),
          child: Center(
            child: Text(
              '${day.dayNumber}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: wm.textMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          day.dayLabel,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: wm.textFaint,
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill({
    required WorkMindColors wm,
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: wm.subtleDecoration(radius: 16),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: wm.textPrimary,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10.5,
                  color: wm.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
