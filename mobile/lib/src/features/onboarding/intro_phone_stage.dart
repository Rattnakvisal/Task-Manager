part of 'onboarding_screen.dart';

class _TwinIPhoneStage extends StatefulWidget {
  const _TwinIPhoneStage({
    required this.ambientColor,
    required this.backPhone,
    required this.frontPhone,
    required this.floatingBadge,
  });

  final Color ambientColor;
  final Widget backPhone;
  final Widget frontPhone;
  final Widget floatingBadge;

  @override
  State<_TwinIPhoneStage> createState() => _TwinIPhoneStageState();
}

class _TwinIPhoneStageState extends State<_TwinIPhoneStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || isRunningInTest) {
      _floatController.stop();
    } else if (!_floatController.isAnimating) {
      _floatController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, _) {
        final t = disableMotion ? 0.0 : _floatController.value;
        // Parallax sine waves with phase shift between the two phones
        final backFloat = disableMotion ? 0.0 : math.sin(t * math.pi) * 4.5;
        final frontFloat = disableMotion
            ? 0.0
            : math.sin((t + 0.3) * math.pi) * 6.5;

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Ambient Backdrop Glow Ring
            Builder(
              builder: (context) {
                final isDark = context.isDark;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 266,
                      height: 266,
                      decoration: BoxDecoration(
                        color: widget.ambientColor.withValues(
                          alpha: isDark ? 0.14 : 0.85,
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 292,
                      height: 292,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.ambientColor.withValues(
                            alpha: isDark ? 0.24 : 0.65,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            // Back Phone (Twin companion phone - angled left with depth)
            Positioned(
              top: 14,
              left: 14,
              child: Transform.translate(
                offset: Offset(0, backFloat),
                child: Transform.rotate(angle: -0.075, child: widget.backPhone),
              ),
            ),

            // Front Phone (Main iPhone 16 Pro - angled right, overlapping in 3D)
            Positioned(
              top: 22,
              left: 98,
              child: Transform.translate(
                offset: Offset(0, frontFloat),
                child: Transform.rotate(angle: 0.045, child: widget.frontPhone),
              ),
            ),

            // Floating iOS Live Badge / Chip
            Positioned(bottom: 0, right: 0, child: widget.floatingBadge),
          ],
        );
      },
    );
  }
}

/// A sleek, hyper-realistic iPhone 16 Pro device frame
class _IPhoneDevice extends StatelessWidget {
  const _IPhoneDevice({
    required this.width,
    required this.height,
    required this.child,
    this.isDark = false,
    this.dynamicIslandLabel,
    this.dynamicIslandDotColor = const Color(0xFF34C759),
    this.elevation = 20,
    this.accentGlow,
  });

  final double width;
  final double height;
  final Widget child;
  final bool isDark;
  final String? dynamicIslandLabel;
  final Color dynamicIslandDotColor;
  final double elevation;
  final Color? accentGlow;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF1C1C28);

    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          // Natural Titanium Edge Bezel
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF5A586E),
                    Color(0xFF312F40),
                    Color(0xFF1E1D28),
                  ]
                : const [
                    Color(0xFFE8E8EE),
                    Color(0xFFBCBCC6),
                    Color(0xFF888796),
                  ],
          ),
          boxShadow: [
            if (accentGlow != null)
              BoxShadow(
                color: accentGlow!.withValues(alpha: 0.24),
                blurRadius: 32,
                spreadRadius: 2,
                offset: const Offset(0, 12),
              ),
            BoxShadow(
              color: const Color(0xFF181728)
                  .withValues(alpha: isDark ? 0.28 : 0.16),
              blurRadius: elevation,
              offset: Offset(0, elevation * 0.45),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(4), // Bezel border width
          child: MediaQuery.withNoTextScaling(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1926) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF100F18)
                      : const Color(0xFF14141E),
                  width: 1.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Main Screen Contents
                  Positioned.fill(
                    top: 26,
                    bottom: 8,
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: child,
                    ),
                  ),

                  // iOS Top Status Bar & Dynamic Island
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 26,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '9:41',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: textColor,
                              letterSpacing: -0.2,
                            ),
                          ),
                          // Dynamic Island Pill
                          Flexible(
                            child: Container(
                              height: 14,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A0A10),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 3.5,
                                    height: 3.5,
                                    decoration: BoxDecoration(
                                      color: dynamicIslandDotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  if (dynamicIslandLabel != null) ...[
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        dynamicIslandLabel!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 6.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          // Wi-Fi & Battery indicator
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.wifi,
                                size: 8.5,
                                color: textColor.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 3),
                              Container(
                                width: 13,
                                height: 7,
                                padding: const EdgeInsets.all(1),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2.5),
                                  border: Border.all(
                                    color: textColor.withValues(alpha: 0.7),
                                    width: 0.8,
                                  ),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF34C759),
                                    borderRadius: BorderRadius.circular(1.2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Diagonal Specular Glass Reflection
                  Positioned(
                    top: -40,
                    left: -40,
                    width: width * 1.8,
                    height: 100,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: -0.55,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(
                                  alpha: isDark ? 0.09 : 0.18,
                                ),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // iOS Home Indicator Line
                  Positioned(
                    bottom: 3,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: width * 0.32,
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.35)
                              : const Color(0xFF1C1C28).withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Slide 1: Daily Plan (Twin iPhone with Dynamic Island & Live Task Check)
// ---------------------------------------------------------------------------
