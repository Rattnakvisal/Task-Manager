import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../widgets/motion.dart';

part 'intro_page.dart';
part 'intro_phone_stage.dart';
part 'intro_plan_illustration.dart';
part 'intro_priority_illustration.dart';
part 'intro_progress_illustration.dart';

const _ink = Color(0xFF202031);
const _muted = Color(0xFF707082);

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onGetStarted,
    required this.onSignIn,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onSignIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (page == _page) return;
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Scaffold(
      backgroundColor: wm.bgPrimary,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 16, 0),
                  child: Row(
                    children: [
                      Visibility(
                        visible: _page > 0,
                        maintainSize: true,
                        maintainState: true,
                        maintainAnimation: true,
                        child: IconButton(
                          onPressed: _page > 0 ? () => _goTo(_page - 1) : null,
                          tooltip: 'Previous page',
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: wm.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.onGetStarted,
                        style: TextButton.styleFrom(
                          foregroundColor: wm.textMuted,
                        ),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: const [
                      _IntroPage(
                        index: 0,
                        eyebrow: 'A LITTLE MORE CLARITY',
                        title: 'Less chaos.\n',
                        highlight: 'More done.',
                        description:
                            'Give your ideas, plans, and everyday to-dos a place '
                            'to land. Make space for what matters.',
                        features: [
                          (Icons.checklist_rounded, 'Tasks & checklists'),
                          (Icons.sell_outlined, 'Your own categories'),
                        ],
                        illustration: _PlanIllustration(),
                      ),
                      _IntroPage(
                        index: 1,
                        eyebrow: 'KNOW WHAT COMES NEXT',
                        title: 'Your priorities.\n',
                        highlight: 'In clear view.',
                        description:
                            'Put the important things first. Keep dates, '
                            'priorities, and your next step together.',
                        features: [
                          (Icons.flag_outlined, 'Priority levels'),
                          (
                            Icons.calendar_today_outlined,
                            'Calendar & due dates',
                          ),
                        ],
                        illustration: _PriorityIllustration(),
                      ),
                      _IntroPage(
                        index: 2,
                        eyebrow: 'PERSONALIZED TO YOU',
                        title: 'Your profile.\n',
                        highlight: 'Synced with Nova.',
                        description:
                            'Set up your work, study, and learning focus just '
                            'like on the web — with real-time alerts and Nova guidance.',
                        features: [
                          (
                            Icons.person_outline_rounded,
                            'Profile & Nova setup',
                          ),
                          (
                            Icons.notifications_active_outlined,
                            'Real-time alerts',
                          ),
                        ],
                        illustration: _ProgressIllustration(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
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
                                radius: 22,
                                child: SizedBox(
                                  width: 44,
                                  height: 32,
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: motionDuration(context),
                                      width: selected ? 26 : 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? wm.brand
                                            : wm.borderStrong,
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
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _page == 2
                              ? widget.onGetStarted
                              : () => _goTo(_page + 1),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 56),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  _page == 2 ? 'Get Started' : 'Continue',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(Icons.arrow_forward_rounded, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: widget.onSignIn,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(fontSize: 13, color: wm.textMuted),
                            children: [
                              const TextSpan(text: 'Already have an account? '),
                              TextSpan(
                                text: 'Sign In',
                                style: TextStyle(
                                  color: wm.brandForeground,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
