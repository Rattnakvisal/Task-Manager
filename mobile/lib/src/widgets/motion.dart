import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

bool get isRunningInTest =>
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

Duration motionDuration(BuildContext context, [int milliseconds = 220]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

class BouncingInteractive extends StatefulWidget {
  const BouncingInteractive({
    super.key,
    required this.child,
    this.onTap,
    this.scaleFactor = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleFactor;

  @override
  State<BouncingInteractive> createState() => _BouncingInteractiveState();
}

class _BouncingInteractiveState extends State<BouncingInteractive>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: widget.scaleFactor).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: widget.child,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
    );
  }
}

class MotionSwitcher extends StatelessWidget {
  const MotionSwitcher({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motionDuration(context, 360),
    reverseDuration: motionDuration(context, 180),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.topCenter,
      children: [
        for (final child in previous)
          ExcludeSemantics(child: IgnorePointer(child: child)),
        ?current,
      ],
    ),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 12 * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    ),
    child: child,
  );
}

class TaskEntrance extends StatelessWidget {
  const TaskEntrance({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 260 + index.clamp(0, 6) * 30),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 14 * (1.0 - value)),
          child: Transform.scale(
            scale: 0.96 + (0.04 * value),
            child: child,
          ),
        ),
      ),
    );
  }
}

class TaskSparkleBurst extends StatefulWidget {
  const TaskSparkleBurst({
    super.key,
    required this.trigger,
    required this.child,
    this.color = const Color(0xFF10B981),
  });

  final bool trigger;
  final Widget child;
  final Color color;

  @override
  State<TaskSparkleBurst> createState() => _TaskSparkleBurstState();
}

class _TaskSparkleBurstState extends State<TaskSparkleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    if (widget.trigger) _controller.forward();
  }

  @override
  void didUpdateWidget(covariant TaskSparkleBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.trigger && widget.trigger) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            child!,
            if (progress > 0.0 && progress < 1.0)
              Positioned.fill(
                child: CustomPaint(
                  painter: _SparkleParticlesPainter(
                    progress: progress,
                    color: widget.color,
                  ),
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _SparkleParticlesPainter extends CustomPainter {
  const _SparkleParticlesPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const particleCount = 8;
    final distance = 16.0 * Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    final particleRadius = (2.2 * (1.0 - progress)).clamp(0.0, 2.5);
    final alpha = ((1.0 - progress) * 255).round().clamp(0, 255);

    final colors = [
      color.withAlpha(alpha),
      const Color(0xFFFFCA28).withAlpha(alpha), // gold
      const Color(0xFF5B4DFF).withAlpha(alpha), // purple
      color.withAlpha(alpha),
      const Color(0xFF06D6A0).withAlpha(alpha), // mint
      const Color(0xFFFF6B6B).withAlpha(alpha), // coral
      color.withAlpha(alpha),
      const Color(0xFFFFD166).withAlpha(alpha),
    ];

    for (var i = 0; i < particleCount; i++) {
      final angle = (i * 2 * math.pi / particleCount) + (progress * 0.35);
      final offset = Offset(
        center.dx + distance * math.cos(angle),
        center.dy + distance * math.sin(angle),
      );
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;
      canvas.drawCircle(offset, particleRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleParticlesPainter old) =>
      old.progress != progress;
}

class PulsingGlowFAB extends StatefulWidget {
  const PulsingGlowFAB({super.key, required this.child});
  final Widget child;

  @override
  State<PulsingGlowFAB> createState() => _PulsingGlowFABState();
}

class _PulsingGlowFABState extends State<PulsingGlowFAB>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _pulseController.stop();
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final glowScale = 1.0 + (_pulseController.value * 0.04);
        return Transform.scale(
          scale: glowScale,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class AnimatedTaskProgress extends StatelessWidget {
  const AnimatedTaskProgress({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 4,
  });
  final double value, height;
  final Color? color, backgroundColor;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1)),
    duration: motionDuration(context, 360),
    curve: Curves.easeOutCubic,
    builder: (context, progress, _) => LinearProgressIndicator(
      value: progress,
      color: color,
      backgroundColor: backgroundColor,
      minHeight: height,
      borderRadius: BorderRadius.circular(8),
      semanticsLabel: 'Task progress',
      semanticsValue: '${(value * 100).round()}%',
    ),
  );
}

class TaskLoadingPlaceholder extends StatefulWidget {
  const TaskLoadingPlaceholder({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  State<TaskLoadingPlaceholder> createState() => _TaskLoadingPlaceholderState();
}

class _TaskLoadingPlaceholderState extends State<TaskLoadingPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Loading your tasks',
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double animVal = disableAnimations ? 0.0 : _controller.value;
            return Column(
              children: [
                for (var i = 0; i < widget.itemCount; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF0F2F8)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SkeletonShimmerBox(
                            width: 24,
                            height: 24,
                            borderRadius: BorderRadius.circular(8),
                            animVal: animVal,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SkeletonShimmerBox(
                                  width: double.infinity,
                                  height: 14,
                                  borderRadius: BorderRadius.circular(7),
                                  animVal: animVal,
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    _SkeletonShimmerBox(
                                      width: 65,
                                      height: 18,
                                      borderRadius: BorderRadius.circular(6),
                                      animVal: animVal,
                                    ),
                                    const SizedBox(width: 8),
                                    _SkeletonShimmerBox(
                                      width: 90,
                                      height: 14,
                                      borderRadius: BorderRadius.circular(7),
                                      animVal: animVal,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pure Skeleton layout for Home screen during initial load & pull-to-refresh.
class HomeBodySkeleton extends StatefulWidget {
  const HomeBodySkeleton({super.key});

  @override
  State<HomeBodySkeleton> createState() => _HomeBodySkeletonState();
}

class _HomeBodySkeletonState extends State<HomeBodySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Loading workspace',
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final animVal = disableAnimations ? 0.0 : _controller.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Hero Banner Skeleton
                Container(
                  height: 196,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFF0F2F8)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SkeletonShimmerBox(
                                  width: 105,
                                  height: 22,
                                  borderRadius: BorderRadius.circular(9),
                                  animVal: animVal,
                                ),
                                const SizedBox(height: 12),
                                _SkeletonShimmerBox(
                                  width: 170,
                                  height: 18,
                                  borderRadius: BorderRadius.circular(7),
                                  animVal: animVal,
                                ),
                                const SizedBox(height: 8),
                                _SkeletonShimmerBox(
                                  width: 140,
                                  height: 18,
                                  borderRadius: BorderRadius.circular(7),
                                  animVal: animVal,
                                ),
                                const SizedBox(height: 10),
                                _SkeletonShimmerBox(
                                  width: double.infinity,
                                  height: 12,
                                  borderRadius: BorderRadius.circular(6),
                                  animVal: animVal,
                                ),
                              ],
                            ),
                            _SkeletonShimmerBox(
                              width: 96,
                              height: 26,
                              borderRadius: BorderRadius.circular(12),
                              animVal: animVal,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _SkeletonShimmerBox(
                        width: 96,
                        height: 96,
                        borderRadius: BorderRadius.circular(24),
                        animVal: animVal,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 2. Today's Plan Card Skeleton
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SkeletonShimmerBox(
                            width: 38,
                            height: 38,
                            borderRadius: BorderRadius.circular(11),
                            animVal: animVal,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SkeletonShimmerBox(
                                  width: 110,
                                  height: 15,
                                  borderRadius: BorderRadius.circular(7),
                                  animVal: animVal,
                                ),
                                const SizedBox(height: 6),
                                _SkeletonShimmerBox(
                                  width: 85,
                                  height: 11,
                                  borderRadius: BorderRadius.circular(6),
                                  animVal: animVal,
                                ),
                              ],
                            ),
                          ),
                          _SkeletonShimmerBox(
                            width: 58,
                            height: 16,
                            borderRadius: BorderRadius.circular(6),
                            animVal: animVal,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      for (var i = 0; i < 2; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        Row(
                          children: [
                            _SkeletonShimmerBox(
                              width: 22,
                              height: 22,
                              borderRadius: BorderRadius.circular(11),
                              animVal: animVal,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SkeletonShimmerBox(
                                    width: double.infinity,
                                    height: 14,
                                    borderRadius: BorderRadius.circular(6),
                                    animVal: animVal,
                                  ),
                                  const SizedBox(height: 6),
                                  _SkeletonShimmerBox(
                                    width: 110,
                                    height: 11,
                                    borderRadius: BorderRadius.circular(6),
                                    animVal: animVal,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _SkeletonShimmerBox(
                              width: 58,
                              height: 24,
                              borderRadius: BorderRadius.circular(10),
                              animVal: animVal,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Progress + Streak Row Skeleton
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Container(
                        height: 158,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _SkeletonShimmerBox(
                                  width: 28,
                                  height: 28,
                                  borderRadius: BorderRadius.circular(9),
                                  animVal: animVal,
                                ),
                                const SizedBox(width: 8),
                                _SkeletonShimmerBox(
                                  width: 88,
                                  height: 14,
                                  borderRadius: BorderRadius.circular(6),
                                  animVal: animVal,
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                _SkeletonShimmerBox(
                                  width: 72,
                                  height: 72,
                                  borderRadius: BorderRadius.circular(36),
                                  animVal: animVal,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _SkeletonShimmerBox(
                                        width: double.infinity,
                                        height: 11,
                                        borderRadius: BorderRadius.circular(6),
                                        animVal: animVal,
                                      ),
                                      const SizedBox(height: 8),
                                      _SkeletonShimmerBox(
                                        width: 70,
                                        height: 11,
                                        borderRadius: BorderRadius.circular(6),
                                        animVal: animVal,
                                      ),
                                      const SizedBox(height: 8),
                                      _SkeletonShimmerBox(
                                        width: 60,
                                        height: 11,
                                        borderRadius: BorderRadius.circular(6),
                                        animVal: animVal,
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
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Container(
                        height: 158,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFF1F5F9)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                _SkeletonShimmerBox(
                                  width: 28,
                                  height: 28,
                                  borderRadius: BorderRadius.circular(9),
                                  animVal: animVal,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _SkeletonShimmerBox(
                                    width: double.infinity,
                                    height: 14,
                                    borderRadius: BorderRadius.circular(6),
                                    animVal: animVal,
                                  ),
                                ),
                              ],
                            ),
                            _SkeletonShimmerBox(
                              width: 52,
                              height: 52,
                              borderRadius: BorderRadius.circular(26),
                              animVal: animVal,
                            ),
                            _SkeletonShimmerBox(
                              width: 64,
                              height: 16,
                              borderRadius: BorderRadius.circular(6),
                              animVal: animVal,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 4. Upcoming Tasks Card Skeleton
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFF1F5F9)),
                  ),
                  child: Row(
                    children: [
                      _SkeletonShimmerBox(
                        width: 44,
                        height: 48,
                        borderRadius: BorderRadius.circular(10),
                        animVal: animVal,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonShimmerBox(
                              width: 150,
                              height: 14,
                              borderRadius: BorderRadius.circular(6),
                              animVal: animVal,
                            ),
                            const SizedBox(height: 8),
                            _SkeletonShimmerBox(
                              width: 100,
                              height: 11,
                              borderRadius: BorderRadius.circular(6),
                              animVal: animVal,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Pure Skeleton layout for Focus screen while session data loads.
class FocusLoadingSkeleton extends StatefulWidget {
  const FocusLoadingSkeleton({super.key});

  @override
  State<FocusLoadingSkeleton> createState() => _FocusLoadingSkeletonState();
}

class _FocusLoadingSkeletonState extends State<FocusLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Loading focus session',
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final animVal = disableAnimations ? 0.0 : _controller.value;
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonShimmerBox(
                    width: 120,
                    height: 22,
                    borderRadius: BorderRadius.circular(8),
                    animVal: animVal,
                  ),
                  const SizedBox(height: 10),
                  _SkeletonShimmerBox(
                    width: 180,
                    height: 26,
                    borderRadius: BorderRadius.circular(8),
                    animVal: animVal,
                  ),
                  const SizedBox(height: 18),
                  _SkeletonShimmerBox(
                    width: double.infinity,
                    height: 46,
                    borderRadius: BorderRadius.circular(16),
                    animVal: animVal,
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: _SkeletonShimmerBox(
                      width: 240,
                      height: 240,
                      borderRadius: BorderRadius.circular(120),
                      animVal: animVal,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _SkeletonShimmerBox(
                    width: double.infinity,
                    height: 82,
                    borderRadius: BorderRadius.circular(20),
                    animVal: animVal,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SkeletonShimmerBox extends StatelessWidget {
  const _SkeletonShimmerBox({
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.animVal,
  });

  final double width;
  final double height;
  final BorderRadius borderRadius;
  final double animVal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment(-1.5 + (animVal * 3.0), -0.3),
          end: Alignment(0.5 + (animVal * 3.0), 0.3),
          colors: const [
            Color(0xFFEAEFF7),
            Color(0xFFF8FAFC),
            Color(0xFFEAEFF7),
          ],
          stops: const [0.1, 0.5, 0.9],
        ),
      ),
    );
  }
}

class ShakeWidget extends StatefulWidget {
  const ShakeWidget({
    super.key,
    required this.child,
    required this.shakeTrigger,
  });

  final Widget child;
  final bool shakeTrigger;

  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _offsetAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _offsetAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -9.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -9.0, end: 9.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 9.0, end: -5.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -5.0, end: 5.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(covariant ShakeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.shakeTrigger && widget.shakeTrigger) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _offsetAnimation,
      builder: (context, child) => Transform.translate(
        offset: Offset(_offsetAnimation.value, 0),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class FloatingLevitation extends StatefulWidget {
  const FloatingLevitation({
    super.key,
    required this.child,
    this.distance = 6.0,
    this.duration = const Duration(milliseconds: 2600),
    this.delay = Duration.zero,
  });

  final Widget child;
  final double distance;
  final Duration duration;
  final Duration delay;

  @override
  State<FloatingLevitation> createState() => _FloatingLevitationState();
}

class _FloatingLevitationState extends State<FloatingLevitation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _animation = Tween<double>(begin: -widget.distance, end: widget.distance)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      if (widget.delay == Duration.zero) {
        _controller.repeat(reverse: true);
      } else {
        Future.delayed(widget.delay, () {
          if (mounted && !MediaQuery.disableAnimationsOf(context) && !isRunningInTest) {
            _controller.repeat(reverse: true);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _animation.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Smooth staggered fade + slide + scale entrance for dashboard sections.
class StaggeredSectionEntrance extends StatefulWidget {
  const StaggeredSectionEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.delayStep = const Duration(milliseconds: 65),
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 18.0,
  });

  final Widget child;
  final int index;
  final Duration delayStep;
  final Duration duration;
  final double offsetY;

  @override
  State<StaggeredSectionEntrance> createState() =>
      _StaggeredSectionEntranceState();
}

class _StaggeredSectionEntranceState extends State<StaggeredSectionEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _slide;
  late final Animation<double> _scale;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _slide = Tween<double>(begin: widget.offsetY, end: 0.0).animate(curved);
    _scale = Tween<double>(begin: 0.975, end: 1.0).animate(curved);

    if (isRunningInTest) {
      _controller.value = 1.0;
    } else {
      final delay = widget.delayStep * widget.index.clamp(0, 8);
      if (delay == Duration.zero) {
        _controller.forward();
      } else {
        _delayTimer = Timer(delay, () {
          if (mounted) _controller.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, _slide.value),
          child: Transform.scale(
            scale: _scale.value,
            child: child,
          ),
        ),
      ),
      child: widget.child,
    );
  }
}

/// Smoothly animates an integer value (e.g. percentages, streak counts).
class AnimatedNumericText extends StatelessWidget {
  const AnimatedNumericText({
    super.key,
    required this.value,
    required this.builder,
    this.duration = const Duration(milliseconds: 650),
  });

  final int value;
  final Widget Function(BuildContext context, int animatedValue) builder;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      return builder(context, value);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => builder(context, val.round()),
    );
  }
}

/// Subtle diagonal light sheen animation for hero banners.
class BannerSheenOverlay extends StatefulWidget {
  const BannerSheenOverlay({super.key, this.borderRadius = 26});

  final double borderRadius;

  @override
  State<BannerSheenOverlay> createState() => _BannerSheenOverlayState();
}

class _BannerSheenOverlayState extends State<BannerSheenOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            // Sweeps cleanly across the banner in the first 40% of the cycle, pauses softly
            final t = (_controller.value * 2.2).clamp(0.0, 1.0);
            final x = -1.6 + (t * 3.2);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(x - 0.5, -1.0),
                  end: Alignment(x + 0.5, 1.0),
                  colors: [
                    Colors.white.withValues(alpha: 0.0),
                    Colors.white.withValues(alpha: 0.09),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

