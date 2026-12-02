import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../widgets/motion.dart';

/// Multi-step workspace profile and Nova AI onboarding screen mirroring the web flow.
class WorkspaceOnboardingScreen extends StatefulWidget {
  const WorkspaceOnboardingScreen({
    super.key,
    required this.state,
    this.allowDismiss = false,
  });

  final AppState state;
  final bool allowDismiss;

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

  @override
  void initState() {
    super.initState();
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
    _workStatus = profile.workStatus;
    _studyStatus = profile.studyStatus;
    _educationLevel = profile.educationLevel;
    if (pref != null && pref.occupation.isNotEmpty) {
      _occupation = pref.occupation;
    }
    if (pref != null && pref.experienceLevel.isNotEmpty) {
      _experienceLevel = pref.experienceLevel;
    }
    _learningInterests = pref != null && pref.learningInterests.isNotEmpty
        ? pref.learningInterests.toSet()
        : {'technology'};
    _assistanceAreas = pref != null && pref.assistanceAreas.isNotEmpty
        ? pref.assistanceAreas.toSet()
        : {'learning', 'planning'};

    for (final c in [_name, _headline, _city, _country]) {
      c.addListener(_onIdentityPreviewChanged);
    }
  }

  void _onIdentityPreviewChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [_name, _headline, _city, _country]) {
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

  bool _validateStep(int step) {
    if (step == 0) {
      if (_name.text.trim().isEmpty) {
        setState(() => _error = 'Please enter your full name to continue.');
        return false;
      }
      if (_name.text.trim().length > 100) {
        setState(() => _error = 'Full name must not exceed 100 characters.');
        return false;
      }
    } else if (step == 1) {
      if (_sections.isEmpty) {
        setState(
          () => _error = 'Choose at least one profile area (Work, Study, or Personal growth).',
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
            () => _error = 'Enter a valid website URL starting with https:// or http://.',
          );
          return false;
        }
      }
    } else if (step == 2) {
      if (_occupation.trim().isEmpty) {
        setState(() => _error = 'Please select your main role.');
        return false;
      }
      if (_learningInterests.isEmpty || _assistanceAreas.isEmpty) {
        setState(
          () => _error = 'Choose at least one learning interest and one way Nova can help.',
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
        () => _error = 'Could not save your workspace profile right now. Please try again.',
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

  List<String> _parsedSkills() => _skills.text
      .split(RegExp(r'[,\n]+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  void _toggleSuggestedSkill(String skill) {
    final current = _parsedSkills();
    final lower = skill.toLowerCase();
    final exists = current.any((item) => item.toLowerCase() == lower);
    if (exists) {
      current.removeWhere((item) => item.toLowerCase() == lower);
    } else {
      current.add(skill);
    }
    _skills.text = current.join(', ');
    setState(() {});
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'WM';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.state.user;
    final displayName = _name.text.trim().isEmpty
        ? (user?.name ?? 'Member')
        : _name.text.trim();
    final displayEmail = user?.email ?? '';
    final locationPreview = [
      _city.text.trim(),
      _country.text.trim(),
    ].where((p) => p.isNotEmpty).join(', ');
    final headlinePreview = _headline.text.trim();

    return Scaffold(
      backgroundColor: surfaceBg,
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
    );
  }

  Widget _buildHeroHeader({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
  }) {
    const steps = [
      ('About you', 'Profile details'),
      ('Your world', 'Work & study'),
      ('Meet Nova', 'AI setup'),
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
                  const Expanded(
                    child: Text(
                      'WorkMind Setup',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  if (widget.allowDismiss)
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                      ),
                      icon: const Icon(CupertinoIcons.xmark, size: 14),
                      label: const Text('Close'),
                    )
                  else
                    TextButton(
                      onPressed: _signingOut ? null : _signOut,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white.withValues(alpha: 0.9),
                      ),
                      child: Text(
                        _signingOut ? 'Signing out…' : 'Sign out',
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
                'Let’s make WorkMind yours',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Welcome, $displayName. Keep your personal, work, study, and Nova context clear across web and mobile.',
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
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: Colors.white,
                      child: Text(
                        _initials(displayName),
                        style: const TextStyle(
                          color: Color(0xFF4338CA),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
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
                                  if (headlinePreview.isNotEmpty) headlinePreview,
                                  if (locationPreview.isNotEmpty) locationPreview,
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

  Widget _buildErrorBanner(String message) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1F2),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFFECDD3)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          CupertinoIcons.exclamationmark_circle_fill,
          color: Color(0xFFE11D48),
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: Color(0xFF9F1239),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildStepOne(String email) => _SectionCard(
    eyebrow: 'STEP 1 OF 3',
    title: 'About you',
    subtitle: 'Start with the identity you want to use across your workspace.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (email.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.mail_solid,
                  size: 16,
                  color: Color(0xFF0EA5E9),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACCOUNT EMAIL',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        email,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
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
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF059669),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _LabeledField(
          label: 'Full name *',
          child: TextField(
            key: const ValueKey('onboarding-name-field'),
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Your full name',
            ),
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: 'Headline',
          child: TextField(
            key: const ValueKey('onboarding-headline-field'),
            controller: _headline,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'e.g. Software Developer, student, or freelancer',
            ),
          ),
        ),
        const SizedBox(height: 14),
        _LabeledField(
          label: 'A little about you',
          child: TextField(
            controller: _bio,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Your goals, background, and what matters to you…',
            ),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 360;
            final cityField = _LabeledField(
              label: 'City',
              child: TextField(
                controller: _city,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(hintText: 'Phnom Penh'),
              ),
            );
            final countryField = _LabeledField(
              label: 'Country',
              child: TextField(
                controller: _country,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(hintText: 'Cambodia'),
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

  Widget _buildStepTwo() {
    final activeSkills = _parsedSkills().map((s) => s.toLowerCase()).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          eyebrow: 'STEP 2 OF 3',
          title: 'What describes your world?',
          subtitle:
              'Choose at least one area. You can update these details anytime from Profile.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'I USE WORKMIND FOR *',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: Color(0xFF475569),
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
                  title: option.label,
                  subtitle: option.subtitle ?? '',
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
            eyebrow: 'WORK CONTEXT',
            title: 'Work information',
            child: Column(
              children: [
                _LabeledField(
                  label: 'Work status',
                  child: DropdownButtonFormField<String>(
                    initialValue: _workStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Select work status',
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.workStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                    ],
                    onChanged: (value) => setState(() => _workStatus = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Job title',
                  child: TextField(
                    controller: _jobTitle,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Software Developer',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Company',
                  child: TextField(
                    controller: _company,
                    decoration: const InputDecoration(
                      hintText: 'Company or organization',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Industry',
                  child: TextField(
                    controller: _industry,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Technology & Finance',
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
            eyebrow: 'STUDY CONTEXT',
            title: 'Study information',
            child: Column(
              children: [
                _LabeledField(
                  label: 'Study status',
                  child: DropdownButtonFormField<String>(
                    initialValue: _studyStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Select study status',
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.studyStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                    ],
                    onChanged: (value) => setState(() => _studyStatus = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Education level',
                  child: DropdownButtonFormField<String>(
                    initialValue: _educationLevel,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Select education level',
                    ),
                    items: [
                      for (final opt
                          in WorkspaceProfileOptions.educationLevels)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _educationLevel = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Institution',
                  child: TextField(
                    controller: _institution,
                    decoration: const InputDecoration(
                      hintText: 'University or training center',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Field of study',
                  child: TextField(
                    controller: _fieldOfStudy,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Software Engineering / IT',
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
            eyebrow: 'SKILLS & PORTFOLIO',
            title: 'Skills and interests',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LabeledField(
                  label: 'Skills (comma-separated)',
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
                        onSelected: (_) => _toggleSuggestedSkill(skill),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _LabeledField(
                  label: 'Interests (comma-separated)',
                  child: TextField(
                    controller: _interests,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'AI, System Architecture, DevOps',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: 'Website or portfolio',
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
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionCard(
        eyebrow: 'STEP 3 OF 3',
        title: 'Personalize Nova',
        subtitle:
            'This creates Nova’s personalization profile alongside your WorkMind account.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LabeledField(
              label: 'Your main role *',
              child: DropdownButtonFormField<String>(
                initialValue: _occupation,
                isExpanded: true,
                items: [
                  for (final opt in WorkspaceProfileOptions.occupations)
                    DropdownMenuItem(value: opt.value, child: Text(opt.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _occupation = value);
                },
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'EXPERIENCE LEVEL *',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: Color(0xFF475569),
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
                          WorkspaceProfileOptions.experienceLevels[i].label,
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
            const Text(
              'WHAT DO YOU WANT TO LEARN? *',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in WorkspaceProfileOptions.learningInterests)
                  FilterChip(
                    label: Text(opt.label),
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
            const Text(
              'HOW SHOULD NOVA HELP? *',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in WorkspaceProfileOptions.assistanceAreas)
                  FilterChip(
                    label: Text(opt.label),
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
              label: 'Anything else Nova should know?',
              child: TextField(
                controller: _otherNeeds,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Help me structure weekly software engineering study goals.',
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _SectionCard(
        eyebrow: 'YOUR WORKSPACE IDENTITY',
        title: 'Profile Summary',
        subtitle:
            'Confirm your clear account and learning details before finishing setup.',
        child: Column(
          children: [
            _SummaryRow(label: 'Full name', value: displayName),
            if (displayEmail.isNotEmpty)
              _SummaryRow(label: 'Email', value: displayEmail),
            if (headlinePreview.isNotEmpty)
              _SummaryRow(label: 'Headline', value: headlinePreview),
            if (locationPreview.isNotEmpty)
              _SummaryRow(label: 'Location', value: locationPreview),
            if (_sections.contains('work') && _jobTitle.text.trim().isNotEmpty)
              _SummaryRow(
                label: 'Work',
                value: [
                  _jobTitle.text.trim(),
                  if (_company.text.trim().isNotEmpty) _company.text.trim(),
                ].join(' @ '),
              ),
            if (_sections.contains('study') &&
                _institution.text.trim().isNotEmpty)
              _SummaryRow(
                label: 'Study',
                value: [
                  WorkspaceProfileOptions.labelFor(
                        WorkspaceProfileOptions.educationLevels,
                        _educationLevel,
                      ) ??
                      '',
                  _institution.text.trim(),
                ].where((p) => p.isNotEmpty).join(' · '),
              ),
            _SummaryRow(
              label: 'Main role',
              value:
                  '${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.occupations, _occupation) ?? _occupation} · ${WorkspaceProfileOptions.labelFor(WorkspaceProfileOptions.experienceLevels, _experienceLevel) ?? _experienceLevel}',
            ),
            if (_parsedSkills().isNotEmpty)
              _SummaryRow(
                label: 'Skills',
                value: _parsedSkills().join(', '),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              CupertinoIcons.lock_shield_fill,
              color: Color(0xFF059669),
              size: 18,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Private by design — Your profile details stay connected to your private account and help Nova tailor task suggestions and plans.',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF065F46),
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

  Widget _buildFooter() => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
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
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      brandPurple,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (_step > 0)
                      TextButton(
                        onPressed: _saving ? null : () => _goToStep(_step - 1),
                        child: const Text('Back'),
                      ),
                    const Spacer(),
                    Text(
                      '${_step + 1} / 3',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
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
                                    ? 'Continue →'
                                    : widget.allowDismiss
                                    ? 'Save profile ✨'
                                    : 'Finish setup ✨',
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String eyebrow, title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: brandPurple,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
              color: Color(0xFF0F172A),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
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
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF334155),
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
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: AnimatedContainer(
      duration: motionDuration(context),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFEEF2FF) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? brandPurple : const Color(0xFFE2E8F0),
          width: selected ? 1.6 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? brandPurple : Colors.white,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : const Color(0xFF64748B),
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
                    color: selected
                        ? const Color(0xFF312E81)
                        : const Color(0xFF0F172A),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            color: selected ? brandPurple : const Color(0xFFCBD5E1),
            size: 21,
          ),
        ],
      ),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    ),
  );
}
