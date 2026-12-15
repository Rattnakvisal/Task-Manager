import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../models/app_user.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../widgets/motion.dart';
import '../../widgets/user_avatar.dart';

part 'workspace_setup_background.dart';
part 'workspace_setup_footer.dart';
part 'workspace_setup_header.dart';
part 'workspace_setup_identity.dart';
part 'workspace_setup_preferences.dart';
part 'workspace_setup_widgets.dart';

/// Multi-step workspace profile and Nova AI onboarding screen mirroring the web flow.
class WorkspaceOnboardingScreen extends StatefulWidget {
  const WorkspaceOnboardingScreen({
    super.key,
    required this.state,
    this.allowDismiss = false,
    this.initialStep = 0,
  });

  final AppState state;
  final bool allowDismiss;
  final int initialStep;

  @override
  State<WorkspaceOnboardingScreen> createState() =>
      _WorkspaceOnboardingScreenState();
}

class _WorkspaceOnboardingScreenState extends State<WorkspaceOnboardingScreen> {
  void _updateView(VoidCallback update) => setState(update);

  final _scrollController = ScrollController();

  late final TextEditingController _name;
  late final TextEditingController _headline;
  late final TextEditingController _bio;
  late final TextEditingController _city;
  late final TextEditingController _country;
  late final TextEditingController _jobTitle;
  late final TextEditingController _company;
  late final TextEditingController _industry;
  late final TextEditingController _institution;
  late final TextEditingController _fieldOfStudy;
  late final TextEditingController _skills;
  late final TextEditingController _interests;
  late final TextEditingController _website;
  late final TextEditingController _otherNeeds;

  late Set<String> _sections;
  final Set<String> _expandedCards = {'work', 'study', 'other'};
  String? _workStatus;
  String? _studyStatus;
  String? _educationLevel;
  String _occupation = 'software_it';
  String _experienceLevel = 'beginner';
  late Set<String> _learningInterests;
  late Set<String> _assistanceAreas;

  int _step = 0;
  int _stepDirection = 1;
  bool _saving = false;
  bool _signingOut = false;
  String? _error;

  bool get _isKm => widget.state.isKhmer;

  String _t(String en, String km) => wmText(_isKm, en, km);

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep.clamp(0, 2);
    final user = widget.state.user;
    final profile = user?.profile ?? const UserProfileData();
    final pref = user?.aiPreference;

    _name = TextEditingController(text: user?.name ?? '');
    _headline = TextEditingController(text: profile.headline ?? '');
    _bio = TextEditingController(text: profile.bio ?? '');
    _city = TextEditingController(text: profile.city ?? '');
    _country = TextEditingController(text: profile.country ?? '');
    _jobTitle = TextEditingController(text: profile.jobTitle ?? '');
    _company = TextEditingController(text: profile.company ?? '');
    _industry = TextEditingController(text: profile.industry ?? '');
    _institution = TextEditingController(text: profile.institution ?? '');
    _fieldOfStudy = TextEditingController(text: profile.fieldOfStudy ?? '');
    _skills = TextEditingController(text: profile.skills.join(', '));
    _interests = TextEditingController(text: profile.interests.join(', '));
    _website = TextEditingController(text: profile.website ?? '');
    _otherNeeds = TextEditingController(text: pref?.otherNeeds ?? '');

    _sections = profile.profileSections.isNotEmpty
        ? profile.profileSections.toSet()
        : {'work', 'study', 'other'};
    _workStatus = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.workStatuses,
      profile.workStatus,
    );
    _studyStatus = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.studyStatuses,
      profile.studyStatus,
    );
    _educationLevel = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.educationLevels,
      profile.educationLevel,
    );
    if (pref != null &&
        WorkspaceProfileOptions.safeValue(
              WorkspaceProfileOptions.occupations,
              pref.occupation,
            ) !=
            null) {
      _occupation = pref.occupation;
    }
    if (pref != null &&
        WorkspaceProfileOptions.safeValue(
              WorkspaceProfileOptions.experienceLevels,
              pref.experienceLevel,
            ) !=
            null) {
      _experienceLevel = pref.experienceLevel;
    }
    _learningInterests = pref != null && pref.learningInterests.isNotEmpty
        ? pref.learningInterests.toSet()
        : {'technology'};
    _assistanceAreas = pref != null && pref.assistanceAreas.isNotEmpty
        ? pref.assistanceAreas.toSet()
        : {'learning', 'planning'};

    for (final c in _previewControllers) {
      c.addListener(_onIdentityPreviewChanged);
    }
  }

  List<TextEditingController> get _previewControllers => [
    _name,
    _headline,
    _bio,
    _city,
    _country,
    _jobTitle,
    _company,
    _industry,
    _institution,
    _fieldOfStudy,
    _skills,
    _interests,
    _website,
  ];

  void _onIdentityPreviewChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _previewControllers) {
      c.removeListener(_onIdentityPreviewChanged);
    }
    for (final c in [
      _name,
      _headline,
      _bio,
      _city,
      _country,
      _jobTitle,
      _company,
      _industry,
      _institution,
      _fieldOfStudy,
      _skills,
      _interests,
      _website,
      _otherNeeds,
    ]) {
      c.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: motionDuration(context),
        curve: Curves.easeOutCubic,
      );
    }
  }

  int _liveCompletionPercent() {
    final fields = <bool>[
      _name.text.trim().isNotEmpty,
      _headline.text.trim().isNotEmpty,
      _bio.text.trim().isNotEmpty,
      _city.text.trim().isNotEmpty,
      _country.text.trim().isNotEmpty,
    ];
    if (_sections.contains('work')) {
      fields.addAll([
        (_workStatus ?? '').isNotEmpty,
        _jobTitle.text.trim().isNotEmpty,
        _company.text.trim().isNotEmpty,
        _industry.text.trim().isNotEmpty,
      ]);
    }
    if (_sections.contains('study')) {
      fields.addAll([
        (_studyStatus ?? '').isNotEmpty,
        (_educationLevel ?? '').isNotEmpty,
        _institution.text.trim().isNotEmpty,
        _fieldOfStudy.text.trim().isNotEmpty,
      ]);
    }
    if (_sections.contains('other')) {
      fields.addAll([
        _parsedList(_skills.text).isNotEmpty,
        _parsedList(_interests.text).isNotEmpty,
        _website.text.trim().isNotEmpty,
      ]);
    }
    final completed = fields.where((hasValue) => hasValue).length;
    return ((completed / fields.length) * 100).round();
  }

  bool _validateStep(int step) {
    if (step == 0) {
      if (_name.text.trim().isEmpty) {
        setState(
          () => _error = _t(
            'Please enter your full name to continue.',
            'សូមបញ្ចូលឈ្មោះពេញរបស់អ្នកដើម្បីបន្ត។',
          ),
        );
        return false;
      }
      if (_name.text.trim().length > 100) {
        setState(
          () => _error = _t(
            'Full name must not exceed 100 characters.',
            'ឈ្មោះពេញមិនត្រូវលើសពី ១០០ តួអក្សរទេ។',
          ),
        );
        return false;
      }
    } else if (step == 1) {
      if (_sections.isEmpty) {
        setState(
          () => _error = _t(
            'Choose at least one profile area (Work, Study, or Personal growth).',
            'សូមជ្រើសរើសយ៉ាងហោចណាស់មួយផ្នែក (ការងារ, ការសិក្សា ឬការអភិវឌ្ឍខ្លួន)។',
          ),
        );
        return false;
      }
      final rawUrl = _website.text.trim();
      if (_sections.contains('other') && rawUrl.isNotEmpty) {
        final uri = Uri.tryParse(rawUrl);
        final valid =
            uri != null &&
            uri.hasAuthority &&
            (uri.scheme == 'http' || uri.scheme == 'https');
        if (!valid) {
          setState(
            () => _error = _t(
              'Enter a valid website URL starting with https:// or http://.',
              'សូមបញ្ចូល URL គេហទំព័រដែលត្រឹមត្រូវ ដោយចាប់ផ្តើមពី https:// ឬ http://។',
            ),
          );
          return false;
        }
      }
    } else if (step == 2) {
      if (_occupation.trim().isEmpty) {
        setState(
          () => _error = _t(
            'Please select your main role.',
            'សូមជ្រើសរើសតួនាទីសំខាន់របស់អ្នក។',
          ),
        );
        return false;
      }
      if (_learningInterests.isEmpty || _assistanceAreas.isEmpty) {
        setState(
          () => _error = _t(
            'Choose at least one learning interest and one way Nova can help.',
            'សូមជ្រើសរើសចំណាប់អារម្មណ៍ចង់រៀន និងរបៀបដែល Nova អាចជួយយ៉ាងហោចណាស់មួយ។',
          ),
        );
        return false;
      }
    }
    if (_error != null) setState(() => _error = null);
    return true;
  }

  void _goToStep(int next) {
    if (next == _step || next < 0 || next > 2) return;
    if (next > _step && !_validateStep(_step)) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _stepDirection = next > _step ? 1 : -1;
      _step = next;
      _error = null;
    });
    _scrollToTop();
  }

  Future<void> _submit() async {
    if (_saving) return;
    for (var s = 0; s <= 2; s++) {
      if (!_validateStep(s)) {
        setState(() => _step = s);
        _scrollToTop();
        HapticFeedback.heavyImpact();
        return;
      }
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    final includeWork = _sections.contains('work');
    final includeStudy = _sections.contains('study');
    final includeOther = _sections.contains('other');

    String? nullable(TextEditingController c) {
      final v = c.text.trim();
      return v.isEmpty ? null : v;
    }

    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'headline': nullable(_headline),
      'bio': nullable(_bio),
      'city': nullable(_city),
      'country': nullable(_country),
      'profile_sections': _sections.toList(),
      if (includeWork) ...{
        'work_status': _workStatus,
        'job_title': nullable(_jobTitle),
        'company': nullable(_company),
        'industry': nullable(_industry),
      },
      if (includeStudy) ...{
        'study_status': _studyStatus,
        'education_level': _educationLevel,
        'institution': nullable(_institution),
        'field_of_study': nullable(_fieldOfStudy),
      },
      if (includeOther) ...{
        'skills': _skills.text.trim(),
        'interests': _interests.text.trim(),
        'website': nullable(_website),
      },
      'occupation': _occupation,
      'experience_level': _experienceLevel,
      'learning_interests': _learningInterests.toList(),
      'assistance_areas': _assistanceAreas.toList(),
      'other_needs': nullable(_otherNeeds),
    };

    try {
      await widget.state.completeWorkspaceOnboarding(payload);
      if (!mounted) return;
      if (widget.allowDismiss) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      _scrollToTop();
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = _t(
          'Could not save your workspace profile right now. Please try again.',
          'មិនអាចរក្សាទុកព័ត៌មានប្រវត្តិរូបរបស់អ្នកបានទេឥឡូវនេះ។ សូមព្យាយាមម្តងទៀត។',
        ),
      );
      _scrollToTop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await widget.state.logout();
    } catch (_) {
      await widget.state.clearSession();
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  List<String> _parsedList(String raw) => raw
      .split(RegExp(r'[,\n]+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  void _toggleSuggestedTag(TextEditingController controller, String tag) {
    final current = _parsedList(controller.text);
    final lower = tag.toLowerCase();
    final exists = current.any((item) => item.toLowerCase() == lower);
    if (exists) {
      current.removeWhere((item) => item.toLowerCase() == lower);
    } else {
      current.add(tag);
    }
    controller.text = current.join(', ');
    setState(() {});
  }

  void _handleBackNavigation() {
    if (_saving) return;
    if (_step > 0) {
      _goToStep(_step - 1);
      return;
    }
    if (widget.allowDismiss) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _error = _t(
        'Complete your profile setup or tap Sign out to switch accounts.',
        'សូមបំពេញការរៀបចំប្រវត្តិរូប ឬចុច ចាកចេញ ដើម្បីប្តូរគណនី។',
      );
    });
    _scrollToTop();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final user = widget.state.user;
        final displayName = _name.text.trim().isEmpty
            ? (user?.name ?? _t('Member', 'សមាជិក'))
            : _name.text.trim();
        final displayEmail = user?.email ?? '';
        final locationPreview = [
          _city.text.trim(),
          _country.text.trim(),
        ].where((p) => p.isNotEmpty).join(', ');
        final headlinePreview = _headline.text.trim();
        final completionPct = _liveCompletionPercent();

        return PopScope(
          canPop: widget.allowDismiss && _step == 0 && !_saving,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBackNavigation();
          },
          child: Scaffold(
            backgroundColor: context.wm.bgPrimary,
            body: Column(
              children: [
                _buildStickyTopHeader(completionPct: completionPct),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_step == 0) ...[
                                _buildIdentityHeroBanner(
                                  displayName: displayName,
                                  displayEmail: displayEmail,
                                  headlinePreview: headlinePreview,
                                  locationPreview: locationPreview,
                                  completionPct: completionPct,
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (_error != null) _buildErrorBanner(_error!),
                              AnimatedSwitcher(
                                duration: motionDuration(context, 280),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                layoutBuilder: (current, previous) => Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    for (final child in previous)
                                      ExcludeSemantics(
                                        child: IgnorePointer(child: child),
                                      ),
                                    ?current,
                                  ],
                                ),
                                transitionBuilder: (child, animation) {
                                  final isIncoming =
                                      child.key == ValueKey<int>(_step);
                                  final beginX = isIncoming
                                      ? 0.06 * _stepDirection
                                      : -0.04 * _stepDirection;
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: Offset(beginX, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: KeyedSubtree(
                                  key: ValueKey<int>(_step),
                                  child: switch (_step) {
                                    0 => _buildStepOne(displayEmail),
                                    1 => _buildStepTwo(),
                                    _ => _buildStepThree(
                                      displayName: displayName,
                                      displayEmail: displayEmail,
                                      headlinePreview: headlinePreview,
                                      locationPreview: locationPreview,
                                    ),
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _buildFooter(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorBanner(String message) {
    final wm = context.wm;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: wm.dangerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: wm.dangerBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_circle_fill,
            color: wm.dangerFg,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: wm.dangerFg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
