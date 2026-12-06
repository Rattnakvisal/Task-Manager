import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../widgets/motion.dart';
import '../widgets/user_avatar.dart';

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
  String? _workStatus;
  String? _studyStatus;
  String? _educationLevel;
  String _occupation = 'software_it';
  String _experienceLevel = 'beginner';
  late Set<String> _learningInterests;
  late Set<String> _assistanceAreas;

  int _step = 0;
  bool _saving = false;
  bool _signingOut = false;
  String? _error;

  bool get _isKm => widget.state.isKhmer;

  String _t(String en, String km) => _isKm ? km : en;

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
        final valid = uri != null &&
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
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeroHeader(
                          displayName: displayName,
                          displayEmail: displayEmail,
                          headlinePreview: headlinePreview,
                          locationPreview: locationPreview,
                          completionPct: completionPct,
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_error != null) _buildErrorBanner(_error!),
                                  if (_step == 0) _buildStepOne(displayEmail),
                                  if (_step == 1) _buildStepTwo(),
                                  if (_step == 2)
                                    _buildStepThree(
                                      displayName: displayName,
                                      displayEmail: displayEmail,
                                      headlinePreview: headlinePreview,
                                      locationPreview: locationPreview,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildHeroHeader({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
    required int completionPct,
  }) {
    final steps = [
      (_t('About you', 'អំពីអ្នក'), _t('Profile details', 'ព័ត៌មានផ្ទាល់ខ្លួន')),
      (_t('Your world', 'ពិភពរបស់អ្នក'), _t('Work & study', 'ការងារ និងការសិក្សា')),
      (_t('Meet Nova', 'ស្គាល់ Nova'), _t('AI setup', 'កំណត់ AI')),
    ];
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D4ED8), Color(0xFF4338CA), Color(0xFF6D28D9)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      CupertinoIcons.checkmark_seal_fill,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _t('WorkMind Setup', 'ការរៀបចំ WorkMind'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: _t('Switch language', 'ប្តូរភាសា'),
                    child: InkWell(
                      key: const ValueKey('onboarding-language-toggle'),
                      onTap: _saving ? null : widget.state.toggleLanguage,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.globe,
                              size: 13.5,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isKm ? 'ខ្មែរ' : 'EN',
                              style: const TextStyle(
                                color: Colors.white,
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
                  if (widget.allowDismiss)
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      icon: const Icon(CupertinoIcons.xmark, size: 14),
                      label: Text(_t('Close', 'បិទ')),
                    )
                  else
                    TextButton(
                      onPressed: _signingOut ? null : _signOut,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withValues(alpha: 0.9),
                      ),
                      child: Text(
                        _signingOut
                            ? _t('Signing out…', 'កំពុងចាកចេញ…')
                            : _t('Sign out', 'ចាកចេញ'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _t('Let’s make WorkMind yours', 'តោះរៀបចំ WorkMind ឱ្យសមនឹងអ្នក'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  'Welcome, $displayName. Keep your personal, work, study, and Nova context clear across web and mobile.',
                  'សូមស្វាគមន៍ $displayName។ បំពេញព័ត៌មានផ្ទាល់ខ្លួន ការងារ ការសិក្សា និង Nova ដើម្បីប្រើប្រាស់រួមគ្នាលើ Web និង Mobile។',
                ),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.84),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          name: displayName,
                          avatarUrl: widget.state.user?.profile.avatarUrl,
                          size: 42,
                          fontSize: 14,
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF4338CA),
                          borderWidth: 0,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              if (displayEmail.isNotEmpty)
                                Text(
                                  displayEmail,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11.5,
                                  ),
                                ),
                              if (headlinePreview.isNotEmpty ||
                                  locationPreview.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    [
                                      if (headlinePreview.isNotEmpty)
                                        headlinePreview,
                                      if (locationPreview.isNotEmpty)
                                        locationPreview,
                                    ].join(' · '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFA5F3FC),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$completionPct%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (completionPct / 100).clamp(0.05, 1.0),
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF67E8F9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: i <= _step + 1 ? () => _goToStep(i) : null,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: i == _step
                                ? Colors.white
                                : Colors.white.withValues(
                                    alpha: i < _step ? 0.2 : 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i < _step
                                      ? const Color(0xFF10B981)
                                      : i == _step
                                      ? const Color(0xFF4338CA)
                                      : Colors.white.withValues(alpha: 0.24),
                                ),
                                child: Text(
                                  i < _step ? '✓' : '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      steps[i].$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: i == _step
                                            ? const Color(0xFF1E1B4B)
                                            : Colors.white,
                                      ),
                                    ),
                                    Text(
                                      steps[i].$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: i == _step
                                            ? const Color(0xFF64748B)
                                            : Colors.white.withValues(
                                                alpha: 0.72,
                                              ),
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
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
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

  Widget _buildStepOne(String email) {
    final wm = context.wm;
    return _SectionCard(
      eyebrow: _t('STEP 1 OF 3', 'ជំហាន ១ នៃ ៣'),
      title: _t('About you', 'អំពីអ្នក'),
      subtitle: _t(
        'Start with the identity you want to use across your workspace.',
        'ចាប់ផ្តើមជាមួយព័ត៌មានអត្តសញ្ញាណដែលអ្នកចង់ប្រើក្នុង WorkMind។',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (email.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: wm.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: wm.border),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.mail_solid,
                    size: 16,
                    color: wm.infoFg,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t('ACCOUNT EMAIL', 'អ៊ីមែលគណនី'),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: wm.textMuted,
                          ),
                        ),
                        Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: wm.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: wm.successBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _t('Active', 'កំពុងដំណើរការ'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: wm.successFg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        _LabeledField(
          label: _t('Full name *', 'ឈ្មោះពេញ *'),
          child: TextField(
            key: const ValueKey('onboarding-name-field'),
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: _t('Your full name', 'ឈ្មោះពេញរបស់អ្នក'),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: _t('Headline', 'ចំណងជើង / មុខតំណែង'),
          child: TextField(
            key: const ValueKey('onboarding-headline-field'),
            controller: _headline,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: _t(
                'e.g. Software Developer, student, or freelancer',
                'ឧ. អ្នកអភិវឌ្ឍន៍កម្មវិធី និស្សិត ឬ Freelancer',
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: _t('A little about you', 'អំពីអ្នកបន្តិច'),
          child: TextField(
            controller: _bio,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: _t(
                'Your goals, background, and what matters to you…',
                'គោលដៅ ប្រវត្តិ និងអ្វីដែលសំខាន់សម្រាប់អ្នក…',
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 360;
            final cityField = _LabeledField(
              label: _t('City', 'ទីក្រុង / ខេត្ត'),
              child: TextField(
                controller: _city,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: _t('Phnom Penh', 'ភ្នំពេញ'),
                ),
              ),
            );
            final countryField = _LabeledField(
              label: _t('Country', 'ប្រទេស'),
              child: TextField(
                controller: _country,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: _t('Cambodia', 'កម្ពុជា'),
                ),
              ),
            );
            if (narrow) {
              return Column(
                children: [
                  cityField,
                  const SizedBox(height: 14),
                  countryField,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: cityField),
                const SizedBox(width: 12),
                Expanded(child: countryField),
              ],
            );
          },
        ),
      ],
    ),
  );
  }

  Widget _buildStepTwo() {
    final activeSkills = _parsedList(_skills.text)
        .map((s) => s.toLowerCase())
        .toSet();
    final activeInterests = _parsedList(_interests.text)
        .map((s) => s.toLowerCase())
        .toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          eyebrow: _t('STEP 2 OF 3', 'ជំហាន ២ នៃ ៣'),
          title: _t(
            'What describes your world?',
            'តើអ្វីដែលពិពណ៌នាអំពីជីវិតប្រចាំថ្ងៃរបស់អ្នក?',
          ),
          subtitle: _t(
            'Choose at least one area. You can update these details anytime from Profile.',
            'ជ្រើសរើសយ៉ាងហោចណាស់មួយផ្នែក។ អ្នកអាចកែប្រែព័ត៌មានទាំងនេះគ្រប់ពេលក្នុង Profile។',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _t('I USE WORKMIND FOR *', 'ខ្ញុំប្រើ WORKMIND សម្រាប់ *'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: context.wm.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              for (final option in WorkspaceProfileOptions.profileSections) ...[
                _AreaToggleCard(
                  selected: _sections.contains(option.value),
                  icon: option.value == 'work'
                      ? CupertinoIcons.briefcase_fill
                      : option.value == 'study'
                      ? CupertinoIcons.book_fill
                      : CupertinoIcons.sparkles,
                  title: option.displayLabel(khmer: _isKm),
                  subtitle: option.displaySubtitle(khmer: _isKm) ?? '',
                  onTap: () => setState(() {
                    if (_sections.contains(option.value)) {
                      _sections.remove(option.value);
                    } else {
                      _sections.add(option.value);
                    }
                  }),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        if (_sections.contains('work')) ...[
          const SizedBox(height: 14),
          _SectionCard(
            eyebrow: _t('WORK CONTEXT', 'ព័ត៌មានការងារ'),
            title: _t('Work information', 'ព័ត៌មានការងារ'),
            child: Column(
              children: [
                _LabeledField(
                  label: _t('Work status', 'ស្ថានភាពការងារ'),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('work-status-$_isKm-$_workStatus'),
                    initialValue: WorkspaceProfileOptions.safeValue(
                      WorkspaceProfileOptions.workStatuses,
                      _workStatus,
                    ),
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: _t('Select work status', 'ជ្រើសរើសស្ថានភាព'),
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.workStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _workStatus = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Job title', 'តួនាទី ឬមុខតំណែង'),
                  child: TextField(
                    controller: _jobTitle,
                    decoration: InputDecoration(
                      hintText: _t(
                        'e.g. Software Developer',
                        'ឧ. Software Developer',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Company', 'ក្រុមហ៊ុន ឬស្ថាប័ន'),
                  child: TextField(
                    controller: _company,
                    decoration: InputDecoration(
                      hintText: _t(
                        'Company or organization',
                        'ឈ្មោះក្រុមហ៊ុន ឬស្ថាប័ន',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Industry', 'វិស័យ'),
                  child: TextField(
                    controller: _industry,
                    decoration: InputDecoration(
                      hintText: _t(
                        'e.g. Technology & Finance',
                        'ឧ. បច្ចេកវិទ្យា និងហិរញ្ញវត្ថុ',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_sections.contains('study')) ...[
          const SizedBox(height: 14),
          _SectionCard(
            eyebrow: _t('STUDY CONTEXT', 'ព័ត៌មានការសិក្សា'),
            title: _t('Study information', 'ព័ត៌មានការសិក្សា'),
            child: Column(
              children: [
                _LabeledField(
                  label: _t('Study status', 'ស្ថានភាពសិក្សា'),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('study-status-$_isKm-$_studyStatus'),
                    initialValue: WorkspaceProfileOptions.safeValue(
                      WorkspaceProfileOptions.studyStatuses,
                      _studyStatus,
                    ),
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: _t('Select study status', 'ជ្រើសរើសស្ថានភាព'),
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.studyStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _studyStatus = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Education level', 'កម្រិតសិក្សា'),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('edu-level-$_isKm-$_educationLevel'),
                    initialValue: WorkspaceProfileOptions.safeValue(
                      WorkspaceProfileOptions.educationLevels,
                      _educationLevel,
                    ),
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: _t(
                        'Select education level',
                        'ជ្រើសរើសកម្រិតសិក្សា',
                      ),
                    ),
                    items: [
                      for (final opt
                          in WorkspaceProfileOptions.educationLevels)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _educationLevel = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Institution', 'សាលា ឬស្ថាប័នសិក្សា'),
                  child: TextField(
                    controller: _institution,
                    decoration: InputDecoration(
                      hintText: _t(
                        'University or training center',
                        'សាកលវិទ្យាល័យ ឬមជ្ឈមណ្ឌលបណ្តុះបណ្តាល',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Field of study', 'មុខវិជ្ជា / ជំនាញសិក្សា'),
                  child: TextField(
                    controller: _fieldOfStudy,
                    decoration: InputDecoration(
                      hintText: _t(
                        'e.g. Software Engineering / IT',
                        'ឧ. Software Engineering / IT',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_sections.contains('other')) ...[
          const SizedBox(height: 14),
          _SectionCard(
            eyebrow: _t('SKILLS & PORTFOLIO', 'ជំនាញ និងចំណាប់អារម្មណ៍'),
            title: _t('Skills and interests', 'ជំនាញ និងចំណាប់អារម្មណ៍'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LabeledField(
                  label: _t(
                    'Skills (comma-separated)',
                    'ជំនាញ (បំបែកដោយសញ្ញាក្បៀស)',
                  ),
                  child: TextField(
                    controller: _skills,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Laravel, Flutter, PostgreSQL, Git',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final skill
                        in WorkspaceProfileOptions.suggestedDevSkills)
                      FilterChip(
                        label: Text(skill),
                        selected: activeSkills.contains(skill.toLowerCase()),
                        onSelected: (_) =>
                            _toggleSuggestedTag(_skills, skill),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _LabeledField(
                  label: _t(
                    'Interests (comma-separated)',
                    'ចំណាប់អារម្មណ៍ (បំបែកដោយសញ្ញាក្បៀស)',
                  ),
                  child: TextField(
                    controller: _interests,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'AI, System Architecture, DevOps',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  key: const ValueKey('onboarding-interest-chips'),
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final interest
                        in WorkspaceProfileOptions.suggestedInterests)
                      FilterChip(
                        label: Text(interest),
                        selected: activeInterests.contains(
                          interest.toLowerCase(),
                        ),
                        onSelected: (_) =>
                            _toggleSuggestedTag(_interests, interest),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Website or portfolio', 'គេហទំព័រ ឬ Portfolio'),
                  child: TextField(
                    controller: _website,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      hintText: 'https://github.com/your-handle',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepThree({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
  }) {
    final parsedSkills = _parsedList(_skills.text);
    final parsedInterests = _parsedList(_interests.text);
    final selectedAreaLabels = _sections
        .map(
          (area) => WorkspaceProfileOptions.labelFor(
            WorkspaceProfileOptions.profileSections,
            area,
            khmer: _isKm,
          ),
        )
        .whereType<String>()
        .join(', ');
    final learningLabels = _learningInterests
        .map(
          (item) => WorkspaceProfileOptions.labelFor(
            WorkspaceProfileOptions.learningInterests,
            item,
            khmer: _isKm,
          ),
        )
        .whereType<String>()
        .join(', ');
    final assistanceLabels = _assistanceAreas
        .map(
          (item) => WorkspaceProfileOptions.labelFor(
            WorkspaceProfileOptions.assistanceAreas,
            item,
            khmer: _isKm,
          ),
        )
        .whereType<String>()
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          eyebrow: _t('STEP 3 OF 3', 'ជំហាន ៣ នៃ ៣'),
          title: _t('Personalize Nova', 'កំណត់ Nova សម្រាប់អ្នក'),
          subtitle: _t(
            'This creates Nova’s personalization profile alongside your WorkMind account.',
            'ជំហាននេះនឹងបង្កើតទម្រង់កំណត់ផ្ទាល់ខ្លួនរបស់ Nova ជាមួយគណនី WorkMind របស់អ្នក។',
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LabeledField(
                label: _t('Your main role *', 'តួនាទីសំខាន់របស់អ្នក *'),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('occupation-$_isKm-$_occupation'),
                  initialValue: WorkspaceProfileOptions.safeValue(
                    WorkspaceProfileOptions.occupations,
                    _occupation,
                  ),
                  isExpanded: true,
                  items: [
                    for (final opt in WorkspaceProfileOptions.occupations)
                      DropdownMenuItem(
                        value: opt.value,
                        child: Text(opt.displayLabel(khmer: _isKm)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _occupation = value);
                  },
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _t('EXPERIENCE LEVEL *', 'កម្រិតបទពិសោធន៍ *'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: context.wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0;
                      i < WorkspaceProfileOptions.experienceLevels.length;
                      i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(
                            WorkspaceProfileOptions.experienceLevels[i]
                                .displayLabel(khmer: _isKm),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        selected: _experienceLevel ==
                            WorkspaceProfileOptions.experienceLevels[i].value,
                        onSelected: (_) => setState(
                          () => _experienceLevel =
                              WorkspaceProfileOptions.experienceLevels[i].value,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _t(
                  'WHAT DO YOU WANT TO LEARN? *',
                  'តើអ្នកចង់រៀនអ្វីខ្លះ? *',
                ),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: context.wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in WorkspaceProfileOptions.learningInterests)
                    FilterChip(
                      label: Text(opt.displayLabel(khmer: _isKm)),
                      selected: _learningInterests.contains(opt.value),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _learningInterests.add(opt.value);
                        } else {
                          _learningInterests.remove(opt.value);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _t(
                  'HOW SHOULD NOVA HELP? *',
                  'តើអ្នកចង់ឱ្យ Nova ជួយផ្នែកអ្វីខ្លះ? *',
                ),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: context.wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in WorkspaceProfileOptions.assistanceAreas)
                    FilterChip(
                      label: Text(opt.displayLabel(khmer: _isKm)),
                      selected: _assistanceAreas.contains(opt.value),
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _assistanceAreas.add(opt.value);
                        } else {
                          _assistanceAreas.remove(opt.value);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _LabeledField(
                label: _t(
                  'Anything else Nova should know?',
                  'តើមានអ្វីផ្សេងទៀតដែល Nova គួរដឹងទេ?',
                ),
                child: TextField(
                  controller: _otherNeeds,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: _t(
                      'e.g. Help me structure weekly software engineering study goals.',
                      'ឧ. ជួយខ្ញុំរៀបចំផែនការសិក្សា និងគោលដៅការងារប្រចាំសប្តាហ៍។',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          eyebrow: _t(
            'YOUR WORKSPACE IDENTITY',
            'អត្តសញ្ញាណកន្លែងធ្វើការរបស់អ្នក',
          ),
          title: _t('Profile Summary', 'សង្ខេបព័ត៌មានប្រវត្តិរូប'),
          subtitle: _t(
            'Confirm your clear account and learning details before finishing setup.',
            'ពិនិត្យមើលព័ត៌មានគណនី និងការសិក្សារបស់អ្នកមុនពេលបញ្ចប់។',
          ),
          trailing: Wrap(
            spacing: 6,
            children: [
              _SummaryEditChip(
                label: _t('Edit Step 1', 'កែជំហាន ១'),
                onTap: () => _goToStep(0),
              ),
              _SummaryEditChip(
                label: _t('Edit Step 2', 'កែជំហាន ២'),
                onTap: () => _goToStep(1),
              ),
            ],
          ),
          child: Column(
            children: [
              _SummaryRow(label: _t('Full name', 'ឈ្មោះពេញ'), value: displayName),
              if (displayEmail.isNotEmpty)
                _SummaryRow(label: _t('Email', 'អ៊ីមែល'), value: displayEmail),
              if (headlinePreview.isNotEmpty)
                _SummaryRow(
                  label: _t('Headline', 'មុខតំណែង'),
                  value: headlinePreview,
                ),
              if (locationPreview.isNotEmpty)
                _SummaryRow(
                  label: _t('Location', 'ទីតាំង'),
                  value: locationPreview,
                ),
              if (selectedAreaLabels.isNotEmpty)
                _SummaryRow(
                  label: _t('Focus areas', 'ផ្នែកប្រើប្រាស់'),
                  value: selectedAreaLabels,
                ),
              if (_sections.contains('work') &&
                  _jobTitle.text.trim().isNotEmpty)
                _SummaryRow(
                  label: _t('Work', 'ការងារ'),
                  value: [
                    _jobTitle.text.trim(),
                    if (_company.text.trim().isNotEmpty) _company.text.trim(),
                  ].join(' @ '),
                ),
              if (_sections.contains('study') &&
                  _institution.text.trim().isNotEmpty)
                _SummaryRow(
                  label: _t('Study', 'ការសិក្សា'),
                  value: [
                    WorkspaceProfileOptions.labelFor(
                          WorkspaceProfileOptions.educationLevels,
                          _educationLevel,
                          khmer: _isKm,
                        ) ??
                        '',
                    _institution.text.trim(),
                  ].where((p) => p.isNotEmpty).join(' · '),
                ),
              _SummaryRow(
                label: _t('Main role', 'តួនាទីសំខាន់'),
                value:
                    '${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.occupations, _occupation, khmer: _isKm) ?? _occupation} · ${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.experienceLevels, _experienceLevel, khmer: _isKm) ?? _experienceLevel}',
              ),
              if (_sections.contains('other') && parsedSkills.isNotEmpty)
                _SummaryRow(
                  label: _t('Skills', 'ជំនាញ'),
                  value: parsedSkills.join(', '),
                ),
              if (_sections.contains('other') && parsedInterests.isNotEmpty)
                _SummaryRow(
                  label: _t('Interests', 'ចំណាប់អារម្មណ៍'),
                  value: parsedInterests.join(', '),
                ),
              if (learningLabels.isNotEmpty)
                _SummaryRow(
                  label: _t('Learning', 'ការរៀនសូត្រ'),
                  value: learningLabels,
                ),
              if (assistanceLabels.isNotEmpty)
                _SummaryRow(
                  label: _t('Nova help', 'ជំនួយ Nova'),
                  value: assistanceLabels,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.wm.successBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.wm.successBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                CupertinoIcons.lock_shield_fill,
                color: context.wm.successFg,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _t(
                    'Private by design — Your profile details stay connected to your private account and help Nova tailor task suggestions and plans.',
                    'ឯកជនភាពជាចម្បង — ព័ត៌មានប្រវត្តិរូបរបស់អ្នកត្រូវបានរក្សាទុកក្នុងគណនីឯកជន និងជួយ Nova ណែនាំកិច្ចការឱ្យសមនឹងអ្នក។',
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: context.wm.successFg,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    final wm = context.wm;
    return Container(
      decoration: BoxDecoration(
        color: wm.bgElevated,
        border: Border(top: BorderSide(color: wm.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / 3,
                      minHeight: 5,
                      backgroundColor: wm.bgMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(wm.brand),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_step > 0)
                        TextButton(
                          onPressed: _saving ? null : () => _goToStep(_step - 1),
                          child: Text(_t('Back', 'ថយក្រោយ')),
                        ),
                      const Spacer(),
                      Text(
                        '${_step + 1} / 3',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: wm.textMuted,
                        ),
                      ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: FilledButton(
                        key: ValueKey(
                          _step < 2
                              ? 'onboarding-continue-button'
                              : 'onboarding-finish-button',
                        ),
                        onPressed: _saving
                            ? null
                            : _step < 2
                            ? () => _goToStep(_step + 1)
                            : _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _step < 2
                                    ? _t('Continue →', 'បន្ត →')
                                    : widget.allowDismiss
                                    ? _t('Save profile ✨', 'រក្សាទុកប្រវត្តិរូប ✨')
                                    : _t(
                                        'Finish setup ✨',
                                        'បញ្ចប់ការរៀបចំ ✨',
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
  });

  final String eyebrow, title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        eyebrow,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: wm.brandForeground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                          color: wm.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 13,
                  color: wm.textMuted,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _SummaryEditChip extends StatelessWidget {
  const _SummaryEditChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: wm.brandSoftBg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: wm.brandForeground,
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: context.wm.textSecondary,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class _AreaToggleCard extends StatelessWidget {
  const _AreaToggleCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: motionDuration(context),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? wm.brandSoftBg : wm.bgSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? wm.brand : wm.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? wm.brand : wm.bgElevated,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 18,
                color: selected ? Colors.white : wm.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: selected ? wm.brandForeground : wm.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: wm.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              color: selected ? wm.brand : wm.borderStrong,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: wm.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: wm.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
