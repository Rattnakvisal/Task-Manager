part of 'onboarding_screen.dart';

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.index,
    required this.pageOffset,
    required this.eyebrow,
    required this.title,
    required this.highlight,
    required this.description,
    required this.features,
    required this.illustration,
  });

  final int index;
  final double pageOffset;
  final String eyebrow, title, highlight, description;
  final List<(IconData, String)> features;
  final Widget illustration;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wm = context.wm;
      final disableMotion = MediaQuery.disableAnimationsOf(context);
      final compact = constraints.maxHeight < 460 || constraints.maxWidth < 360;
      final visualHeight = (constraints.maxHeight * (compact ? 0.44 : 0.50))
          .clamp(176.0, 326.0);
      final absOffset = pageOffset.abs().clamp(0.0, 1.0);
      final heroScale = disableMotion ? 1.0 : (1.0 - absOffset * 0.08);
      final heroDx = disableMotion ? 0.0 : pageOffset * 26.0;
      final textDx = disableMotion ? 0.0 : pageOffset * 14.0;
      final contentOpacity = disableMotion
          ? 1.0
          : (1.0 - absOffset * 0.55).clamp(0.35, 1.0);

      return SingleChildScrollView(
        key: PageStorageKey('onboarding-$index'),
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          compact ? 20 : 26,
          0,
          compact ? 20 : 26,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: MediaQuery.withNoTextScaling(
                child: SizedBox(
                  height: visualHeight,
                  width: double.infinity,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(heroDx, 0),
                      child: Transform.scale(
                        scale: heroScale,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 326,
                            height: 296,
                            child: illustration,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: compact ? 10 : 16),
            Opacity(
              opacity: contentOpacity,
              child: Transform.translate(
                offset: Offset(textDx, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: wm.brandSoftBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: wm.brandSoftBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: wm.brand,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              eyebrow,
                              style: TextStyle(
                                color: wm.brandForeground,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: title),
                            TextSpan(
                              text: highlight,
                              style: TextStyle(color: wm.brandForeground),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          color: wm.textPrimary,
                          fontSize: constraints.maxWidth < 360 ? 30 : 35,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.3,
                          height: 1.12,
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 8 : 12),
                    Text(
                      description,
                      style: TextStyle(
                        color: wm.textMuted,
                        fontSize: 14.5,
                        height: 1.55,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: compact ? 12 : 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        for (final (icon, label) in features)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: wm.bgElevated,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: wm.border),
                              boxShadow: wm.softShadow,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: wm.brandSoftBg,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Icon(
                                    icon,
                                    size: 13,
                                    color: wm.brandForeground,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      color: wm.textPrimary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
          ],
        ),
      );
    },
  );
}
