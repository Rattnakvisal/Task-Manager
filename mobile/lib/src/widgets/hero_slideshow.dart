import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../state/streak_manager.dart';
import 'motion.dart';
import 'streak_widgets.dart';
import 'task_clipboard_graphic.dart';

/// Interactive and auto-playing iOS-inspired Hero Slideshow / Carousel on Home Dashboard.
class HomeHeroSlideshow extends StatefulWidget {
  const HomeHeroSlideshow({
    super.key,
    required this.total,
    required this.completed,
    required this.streak,
    this.onOpenTasks,
    this.onOpenFocus,
    this.onOpenStreak,
  });

  final int total;
  final int completed;
  final StreakManager streak;
  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenFocus;
  final VoidCallback? onOpenStreak;

  @override
  State<HomeHeroSlideshow> createState() => _HomeHeroSlideshowState();
}

class _HomeHeroSlideshowState extends State<HomeHeroSlideshow> {
  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _timer;

  static const int _slideCount = 3;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (isRunningInTest) return;
    _timer = Timer.periodic(const Duration(milliseconds: 5200), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % _slideCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseTimer() => _timer?.cancel();
  void _resumeTimer() => _startTimer();

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = widget.total > 0
        ? ((widget.completed / widget.total) * 100).round()
        : 0;
    final streakCount = widget.streak.streakCount;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final slideHeight = textScale > 1.15 ? 246.0 : 204.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: slideHeight,
          child: GestureDetector(
            onPanDown: (_) => _pauseTimer(),
            onPanCancel: () => _resumeTimer(),
            onPanEnd: (_) => _resumeTimer(),
            child: PageView(
              controller: _pageController,
              onPageChanged: (idx) {
                setState(() => _currentPage = idx);
              },
              children: [
                // Slide 0: Organization & Progress
                _buildSlide(
                  gradient: const [
                    Color(0xFF2563EB),
                    Color(0xFF4F46E5),
                    Color(0xFF6D28D9),
                  ],
                  badgeIcon: CupertinoIcons.sparkles,
                  badgeText: widget.total > 0
                      ? '$pct% DONE · ${widget.completed}/${widget.total}'
                      : 'WORKSPACE PRO',
                  title: 'Stay Organized,\nAchieve More',
                  subtitle:
                      'Plan tasks, priorities, and milestones in one clear space.',
                  ctaLabel: 'Open Tasks',
                  graphic: TaskClipboardGraphic(
                    completedCount: widget.completed,
                    totalCount: widget.total,
                    size: 112,
                  ),
                  onTap: widget.onOpenTasks,
                ),

                // Slide 1: Focus Timer & Deep Work
                _buildSlide(
                  gradient: const [
                    Color(0xFF4338CA),
                    Color(0xFF6D28D9),
                    Color(0xFF9333EA),
                  ],
                  badgeIcon: CupertinoIcons.timer_fill,
                  badgeText: 'DEEP FOCUS · 25M',
                  title: 'Deep Focus,\nZero Distraction',
                  subtitle:
                      'Stay in flow with smart intervals and calm ambient sound.',
                  ctaLabel: 'Start Focus',
                  graphic: const _AnimatedFocusBannerGraphic(),
                  onTap: widget.onOpenFocus,
                ),

                // Slide 2: Daily Streak & Consistency
                _buildSlide(
                  gradient: const [
                    Color(0xFFC2410C),
                    Color(0xFFEA580C),
                    Color(0xFFF59E0B),
                  ],
                  badgeIcon: CupertinoIcons.flame_fill,
                  badgeText: streakCount > 0
                      ? '$streakCount DAY STREAK'
                      : 'START YOUR STREAK',
                  title: 'Keep The Fire,\nNever Break Streak',
                  subtitle: streakCount > 0
                      ? '$streakCount active days! Consistency builds unstoppable momentum.'
                      : 'Complete a task or focus session today to light your flame.',
                  ctaLabel: 'View Streak',
                  graphic: const _AnimatedStreakBannerGraphic(),
                  onTap: widget.onOpenStreak,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlide({
    required List<Color> gradient,
    required IconData badgeIcon,
    required String badgeText,
    required String title,
    required String subtitle,
    required String ctaLabel,
    required Widget graphic,
    VoidCallback? onTap,
  }) {
    return BouncingInteractive(
      onTap: onTap,
      scaleFactor: 0.98,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: gradient[1].withValues(alpha: 0.34),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background ambient wavy shapes
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: CustomPaint(
                  painter: _WavySlideBackgroundPainter(),
                ),
              ),
            ),

            // Subtle diagonal sheen sweep
            const Positioned.fill(
              child: BannerSheenOverlay(borderRadius: 28),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left copy & interactive CTA + indicators
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Frosted iOS category pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    badgeIcon,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4.5),
                                  Flexible(
                                    child: Text(
                                      badgeText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.45,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.45,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),

                        // Bottom Row: Action CTA Pill + Interactive Pagination Dots
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.14),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        ctaLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: gradient[1],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Icon(
                                      CupertinoIcons.chevron_right,
                                      size: 11,
                                      color: gradient[1],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(_slideCount, (index) {
                                  final isActive = _currentPage == index;
                                  return GestureDetector(
                                    onTap: () {
                                      _pageController.animateToPage(
                                        index,
                                        duration:
                                            const Duration(milliseconds: 400),
                                        curve: Curves.easeOutCubic,
                                      );
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeOutCubic,
                                      margin: EdgeInsets.only(
                                        left: index == 0 ? 0 : 4,
                                      ),
                                      width: isActive ? 18 : 5.5,
                                      height: 5.5,
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? Colors.white
                                            : Colors.white
                                                .withValues(alpha: 0.42),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Right graphic
                  graphic,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedFocusBannerGraphic extends StatefulWidget {
  const _AnimatedFocusBannerGraphic();

  @override
  State<_AnimatedFocusBannerGraphic> createState() =>
      _AnimatedFocusBannerGraphicState();
}

class _AnimatedFocusBannerGraphicState
    extends State<_AnimatedFocusBannerGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion =
        MediaQuery.disableAnimationsOf(context) || isRunningInTest;

    return SizedBox(
      width: 100,
      height: 100,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final pulse = disableMotion ? 0.0 : _controller.value;
          final outerScale = 1.0 + (pulse * 0.07);
          final yOffset = disableMotion ? 0.0 : -3.0 + (pulse * 6.0);

          return Transform.translate(
            offset: Offset(0, yOffset),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: outerScale,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.30),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.36),
                      width: 1.2,
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.timer,
                        color: Colors.white,
                        size: 27,
                      ),
                      SizedBox(height: 2),
                      Text(
                        '25:00',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedStreakBannerGraphic extends StatelessWidget {
  const _AnimatedStreakBannerGraphic();

  @override
  Widget build(BuildContext context) {
    return FloatingLevitation(
      distance: 4.0,
      duration: const Duration(milliseconds: 2400),
      child: SizedBox(
        width: 100,
        height: 100,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.36),
                    Colors.white.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const StreakFlameLottie(
              width: 82,
              height: 88,
              fit: BoxFit.contain,
            ),
          ],
        ),
      ),
    );
  }
}

/// Ambient subtle wavy lines for slide background
class _WavySlideBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.45, 0)
      ..quadraticBezierTo(
        size.width * 0.75,
        size.height * 0.45,
        size.width,
        size.height * 0.2,
      )
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, paint);

    final path2 = Path()
      ..moveTo(size.width * 0.35, size.height)
      ..quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.55,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
