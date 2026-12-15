part of 'auth_screen.dart';

class _AuthSegmentedSelector extends StatelessWidget {
  const _AuthSegmentedSelector({
    required this.isRegister,
    required this.onChanged,
    this.isKm = false,
  });

  final bool isRegister;
  final bool isKm;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: wm.bgMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: wm.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              // Gliding Pill Indicator
              AnimatedPositioned(
                duration: motionDuration(context, 260),
                curve: Curves.easeOutCubic,
                left: isRegister ? itemWidth : 0,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: wm.bgElevated,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: wm.softShadow,
                  ),
                ),
              ),

              // Two Text Options: Sign In | Create Account
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(false);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: motionDuration(context, 200),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: !isRegister
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: !isRegister
                                ? wm.brandForeground
                                : wm.textMuted,
                          ),
                          child: Text(isKm ? 'ចូលគណនី' : 'Sign In'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onChanged(true);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: motionDuration(context, 200),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isRegister
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isRegister
                                ? wm.brandForeground
                                : wm.textMuted,
                          ),
                          child: Text(isKm ? 'បង្កើតគណនី' : 'Create Account'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// Live Password Strength Meter
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final hasLength = password.length >= 8;
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasSpecial = RegExp(r'[^A-Za-z0-9\s]').hasMatch(password);

    int score = 0;
    if (hasLength) score++;
    if (hasNumber) score++;
    if (hasUpper) score++;
    if (hasSpecial) score++;

    final Color barColor = score <= 1
        ? const Color(0xFFEF4444)
        : score == 2
        ? const Color(0xFFF59E0B)
        : score == 3
        ? const Color(0xFF3B82F6)
        : const Color(0xFF10B981);

    final String label = score <= 1
        ? 'Weak'
        : score == 2
        ? 'Fair'
        : score == 3
        ? 'Good'
        : 'Strong 💪';

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Container(
                    height: 5,
                    color: context.wm.bgMuted,
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      widthFactor: (score / 4).clamp(0.08, 1.0),
                      child: Container(color: barColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
                child: Text(label),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _RequirementChip(label: '8+ chars', met: hasLength),
              _RequirementChip(label: 'Number', met: hasNumber),
              _RequirementChip(label: 'Uppercase', met: hasUpper),
              _RequirementChip(label: 'Symbol', met: hasSpecial),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({required this.label, required this.met});
  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: met ? wm.successBg : wm.bgSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: met ? wm.successBorder.withValues(alpha: 0.5) : wm.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 11,
            color: met ? wm.successFg : wm.textFaint,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: met ? wm.successFg : wm.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
