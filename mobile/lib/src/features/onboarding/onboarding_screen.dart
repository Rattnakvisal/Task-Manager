import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../widgets/motion.dart';

part 'intro_page.dart';
part 'intro_phone_stage.dart';
part 'intro_plan_illustration.dart';
part 'intro_priority_illustration.dart';
part 'intro_progress_illustration.dart';

const _ink = Color(0xFF1E2235);
const _muted = Color(0xFF646B82);

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
    this.state,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;
  final AppState? state;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  double _pageProgress = 0.0;
  bool _localKhmer = false;

  bool get _isKm => widget.state?.isKhmer ?? _localKhmer;

  String _t(String en, String km) => wmText(_isKm, en, km);

  @override
  void initState() {
    super.initState();
    _pages.addListener(_onPageScroll);
    widget.state?.addListener(_onStateChanged);
  }

  @override
  void didUpdateWidget(covariant OnboardingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state?.removeListener(_onStateChanged);
      widget.state?.addListener(_onStateChanged);
    }
  }

  @override
  void dispose() {
    widget.state?.removeListener(_onStateChanged);
    _pages.removeListener(_onPageScroll);
    _pages.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _onPageScroll() {
    if (!_pages.hasClients) return;
    final next = (_pages.page ?? _page.toDouble()).clamp(0.0, 2.0);
    if ((next - _pageProgress).abs() > 0.002) {
      setState(() => _pageProgress = next);
    }
  }

  void _toggleLanguage() {
    HapticFeedback.selectionClick();
    final state = widget.state;
    if (state != null) {
      state.toggleLanguage();
    } else {
      setState(() => _localKhmer = !_localKhmer);
    }
  }

  void _goTo(int page) {
    if (page == _page || page < 0 || page > 2) return;
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Color _ambientTopColor(WorkMindColors wm) {
    const lightStops = [
      Color(0xFF5B4DFF),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
    ];
    const darkStops = [
      Color(0xFF6366F1),
      Color(0xFFD97706),
      Color(0xFF059669),
    ];
    final stops = wm.isDark ? darkStops : lightStops;
    if (_pageProgress <= 1.0) {
      return Color.lerp(stops[0], stops[1], _pageProgress)!;
    }
    return Color.lerp(stops[1], stops[2], _pageProgress - 1.0)!;
  }

  Color _ambientSecondaryColor() {
    const stops = [
      Color(0xFF8B5CF6),
      Color(0xFF4F46E5),
      Color(0xFF0EA5E9),
    ];
    if (_pageProgress <= 1.0) {
      return Color.lerp(stops[0], stops[1], _pageProgress)!;
    }
    return Color.lerp(stops[1], stops[2], _pageProgress - 1.0)!;
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compact = screenHeight < 640;
    final topAccent = _ambientTopColor(wm);
    final secondaryAccent = _ambientSecondaryColor();

    return Scaffold(
      backgroundColor: wm.bgPrimary,
      body: Stack(
        children: [
          // Soft ambient mesh glow orbs that shift smoothly across slides
          Positioned(
            top: -90,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      topAccent.withValues(alpha: wm.isDark ? 0.22 : 0.14),
                      topAccent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 120,
            left: -95,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      secondaryAccent.withValues(alpha: wm.isDark ? 0.16 : 0.10),
                      secondaryAccent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    _buildTopBar(wm),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (page) => setState(() => _page = page),
                        children: [
                          _IntroPage(
                            index: 0,
                            pageOffset: (0 - _pageProgress).clamp(-1.0, 1.0),
                            eyebrow: _t(
                              'A LITTLE MORE CLARITY',
                              'ភាពច្បាស់លាស់កាន់តែប្រសើរ',
                            ),
                            title: _t('Less chaos.\n', 'ការងារមានរបៀប.\n'),
                            highlight: _t('More done.', 'សម្រេចផលកាន់តែច្រើន។'),
                            description: _t(
                              'Give your ideas, plans, and everyday to-dos a calm place to land. Tap a task above to try it.',
                              'រៀបចំគំនិត ផែនការ និងកិច្ចការប្រចាំថ្ងៃនៅកន្លែងតែមួយ។ សាកល្បងចុចលើកិច្ចការខាងលើ!',
                            ),
                            features: [
                              (
                                Icons.checklist_rounded,
                                _t('Tasks & checklists', 'កិច្ចការ និងបញ្ជីពិនិត្យ'),
                              ),
                              (
                                Icons.sell_outlined,
                                _t('Your own categories', 'ប្រភេទកិច្ចការផ្ទាល់ខ្លួន'),
                              ),
                            ],
                            illustration: _PlanIllustration(isKm: _isKm),
                          ),
                          _IntroPage(
                            index: 1,
                            pageOffset: (1 - _pageProgress).clamp(-1.0, 1.0),
                            eyebrow: _t(
                              'KNOW WHAT COMES NEXT',
                              'ដឹងពីអ្វីដែលត្រូវធ្វើបន្ទាប់',
                            ),
                            title: _t('Your priorities.\n', 'អាទិភាពរបស់អ្នក.\n'),
                            highlight: _t('In clear view.', 'មើលឃើញយ៉ាងច្បាស់។'),
                            description: _t(
                              'Put urgent work first, track deadlines on your calendar, and lock into 25-minute Focus blocks.',
                              'ដាក់កិច្ចការសំខាន់ជាមុន តាមដានកាលបរិច្ឆេទលើប្រតិទិន និងផ្តោតអារម្មណ៍ជាមួយ Focus 25 នាទី។',
                            ),
                            features: [
                              (
                                Icons.flag_outlined,
                                _t('Priority levels', 'កម្រិតអាទិភាព'),
                              ),
                              (
                                Icons.timer_outlined,
                                _t('Calendar & Focus', 'ប្រតិទិន និង Focus'),
                              ),
                            ],
                            illustration: _PriorityIllustration(isKm: _isKm),
                          ),
                          _IntroPage(
                            index: 2,
                            pageOffset: (2 - _pageProgress).clamp(-1.0, 1.0),
                            eyebrow: _t(
                              'PERSONALIZED TO YOU',
                              'រៀបចំសមស្របតាមអ្នក',
                            ),
                            title: _t('Your profile.\n', 'ប្រវត្តិរូបរបស់អ្នក.\n'),
                            highlight: _t(
                              'Synced with Nova.',
                              'សមកាលកម្មជាមួយ Nova។',
                            ),
                            description: _t(
                              'Tailor your work, study, and learning focus with Nova AI guidance, streaks, and real-time alerts.',
                              'កំណត់គោលដៅការងារ និងការសិក្សាជាមួយ Nova AI រក្សា Streak និងទទួលការជូនដំណឹងភ្លាមៗ។',
                            ),
                            features: [
                              (
                                Icons.auto_awesome_rounded,
                                _t('Profile & Nova setup', 'ប្រវត្តិរូប និង Nova'),
                              ),
                              (
                                Icons.notifications_active_outlined,
                                _t('Real-time alerts', 'ការជូនដំណឹងភ្លាមៗ'),
                              ),
                            ],
                            illustration: _ProgressIllustration(isKm: _isKm),
                          ),
                        ],
                      ),
                    ),
                    _buildBottomDock(wm, disableMotion, compact),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(WorkMindColors wm) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final showBrandLabel =
        MediaQuery.sizeOf(context).width >= 350 && textScale <= 1.25;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: [
          if (_page > 0)
            IconButton(
              onPressed: () => _goTo(_page - 1),
              tooltip: 'Previous page',
              style: IconButton.styleFrom(
                backgroundColor: wm.bgElevated,
                side: BorderSide(color: wm.border),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              color: wm.textPrimary,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: wm.bgElevated.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: wm.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.asset(
                      'assets/logo/app_logo.png',
                      semanticLabel: 'Work-Mind logo',
                      width: 22,
                      height: 22,
                      errorBuilder: (_, _, _) => Container(
                        width: 22,
                        height: 22,
                        color: wm.brand,
                        child: const Icon(
                          Icons.task_alt_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                  if (showBrandLabel) ...[
                    const SizedBox(width: 8),
                    Text(
                      'Work-Mind',
                      style: TextStyle(
                        color: wm.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const Spacer(),
          Semantics(
            button: true,
            label: _t('Switch language', 'ប្តូរភាសា'),
            child: InkWell(
              key: const ValueKey('intro-language-toggle'),
              onTap: _toggleLanguage,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: wm.bgElevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: wm.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.language_rounded,
                      size: 13.5,
                      color: wm.brandForeground,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isKm ? 'ខ្មែរ' : 'EN',
                      style: TextStyle(
                        color: wm.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: widget.onGetStarted,
            style: TextButton.styleFrom(
              foregroundColor: wm.textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(44, 40),
            ),
            child: Text(
              _t('Skip', 'រំលង'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomDock(
    WorkMindColors wm,
    bool disableMotion,
    bool compact,
  ) {
    final isLast = _page == 2;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, compact ? 4 : 8, 22, compact ? 6 : 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Semantics(
                label: 'Page ${_page + 1} of 3',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    final selected = index == _page;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: 'Go to page ${index + 1}',
                      child: InkResponse(
                        onTap: () => _goTo(index),
                        radius: 20,
                        child: SizedBox(
                          width: selected ? 42 : 28,
                          height: compact ? 26 : 32,
                          child: Center(
                            child: AnimatedContainer(
                              duration: motionDuration(context, 240),
                              curve: Curves.easeOutCubic,
                              width: selected ? 28 : 8,
                              height: 7,
                              decoration: BoxDecoration(
                                color: selected ? wm.brand : wm.borderStrong,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          BouncingInteractive(
            onTap: isLast ? widget.onGetStarted : () => _goTo(_page + 1),
            scaleFactor: 0.97,
            child: Semantics(
              button: true,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: compact ? 48 : 56),
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: compact ? 12 : 16,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isLast
                        ? [const Color(0xFF5B4DFF), const Color(0xFF7C3AED)]
                        : [const Color(0xFF6D5FFF), wm.brand],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: wm.brand.withValues(alpha: wm.isDark ? 0.38 : 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: disableMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: Text(
                          isLast
                              ? _t('Get Started', 'ចាប់ផ្តើមប្រើប្រាស់')
                              : _t('Continue', 'បន្ត'),
                          key: ValueKey('cta-$isLast-$_isKm'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isLast
                          ? Icons.rocket_launch_rounded
                          : Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? 2 : 6),
          TextButton(
            onPressed: widget.onSignIn,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: compact ? 6 : 10,
              ),
              minimumSize: Size(48, compact ? 36 : 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 13, color: wm.textMuted),
                children: [
                  TextSpan(
                    text: _t(
                      'Already have an account? ',
                      'មានគណនីរួចហើយមែនទេ? ',
                    ),
                  ),
                  TextSpan(
                    text: _t('Sign In', 'ចូលគណនី'),
                    style: TextStyle(
                      color: wm.brandForeground,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
