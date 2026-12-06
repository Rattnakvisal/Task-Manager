part of 'onboarding_screen.dart';

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.index,
    required this.eyebrow,
    required this.title,
    required this.highlight,
    required this.description,
    required this.features,
    required this.illustration,
  });

  final int index;
  final String eyebrow, title, highlight, description;
  final List<(IconData, String)> features;
  final Widget illustration;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final visualHeight = (constraints.maxHeight * .53).clamp(208.0, 340.0);
      return SingleChildScrollView(
        key: PageStorageKey('onboarding-$index'),
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: MediaQuery.withNoTextScaling(
                child: SizedBox(
                  height: visualHeight,
                  width: double.infinity,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 320,
                        height: 292,
                        child: illustration,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Builder(
              builder: (context) {
                final wm = context.wm;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: TextStyle(
                        color: wm.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.7,
                      ),
                    ),
                    const SizedBox(height: 12),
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
                          fontSize: constraints.maxWidth < 360 ? 32 : 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                          height: 1.12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      description,
                      style: TextStyle(
                        color: wm.textMuted,
                        fontSize: 15,
                        height: 1.65,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      children: [
                        for (final (icon, label) in features)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 15, color: wm.brandForeground),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: wm.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Twin iPhone Mockup & iOS-Style Interactive Animations
// ---------------------------------------------------------------------------
