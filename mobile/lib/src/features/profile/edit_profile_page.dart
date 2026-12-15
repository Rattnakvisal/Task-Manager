import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app.dart';
import '../../models/app_user.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../widgets/otp_verification_dialog.dart';
import '../../widgets/profile_photo_sheet.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/workspace_page_header.dart';
import 'account_security_page.dart';

part 'profile_editor_widgets.dart';

/// Dedicated full-screen editor for all user account, personal, work,
/// study, skills/interests, and Nova AI preferences (`PATCH /profile`).
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    required this.state,
    this.initialFocusSection,
  });

  final AppState state;

  /// Optional hint (`personal`, `work`, `study`, `skills`, `ai`) to auto-scroll
  /// toward the requested section after opening.
  final String? initialFocusSection;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final _personalKey = GlobalKey();
  final _workKey = GlobalKey();
  final _studyKey = GlobalKey();
  final _skillsKey = GlobalKey();
  final _aiKey = GlobalKey();

  late final TextEditingController _name;
  late final TextEditingController _headline;
  late final TextEditingController _city;
  late final TextEditingController _country;
  late final TextEditingController _bio;

  late final TextEditingController _jobTitle;
  late final TextEditingController _company;
  late final TextEditingController _industry;

  late final TextEditingController _institution;
  late final TextEditingController _fieldOfStudy;

  late final TextEditingController _skills;
  late final TextEditingController _interests;
  late final TextEditingController _website;
  late final TextEditingController _otherNeeds;

  late List<String> _profileSections;
  String? _workStatus;
  String? _studyStatus;
  String? _educationLevel;
  String? _occupation;
  String? _experienceLevel;
  late List<String> _learningInterests;
  late List<String> _assistanceAreas;

  bool _busy = false;
  String? _error;
  String? _pendingOtpToken;

  AppState get state => widget.state;
  bool get _isKm => state.isKhmer;
  String _t(String en, String km) => _isKm ? km : en;

  @override
  void initState() {
    super.initState();
    final user = state.user;
    final profile = user?.profile ?? const UserProfileData();
    final ai = user?.aiPreference;

    _name = TextEditingController(text: user?.name ?? '');
    _headline = TextEditingController(text: profile.headline ?? '');
    _city = TextEditingController(text: profile.city ?? '');
    _country = TextEditingController(text: profile.country ?? '');
    _bio = TextEditingController(text: profile.bio ?? '');

    _profileSections = List<String>.from(profile.profileSections);
    _workStatus = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.workStatuses,
      profile.workStatus,
    );
    _jobTitle = TextEditingController(text: profile.jobTitle ?? '');
    _company = TextEditingController(text: profile.company ?? '');
    _industry = TextEditingController(text: profile.industry ?? '');

    _studyStatus = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.studyStatuses,
      profile.studyStatus,
    );
    _educationLevel = WorkspaceProfileOptions.safeValue(
      WorkspaceProfileOptions.educationLevels,
      profile.educationLevel,
    );
    _institution = TextEditingController(text: profile.institution ?? '');
    _fieldOfStudy = TextEditingController(text: profile.fieldOfStudy ?? '');

    _skills = TextEditingController(text: profile.skills.join(', '));
    _interests = TextEditingController(text: profile.interests.join(', '));
    _website = TextEditingController(text: profile.website ?? '');

    _occupation = ai != null
        ? WorkspaceProfileOptions.safeValue(
                WorkspaceProfileOptions.occupations,
                ai.occupation,
              ) ??
              'other'
        : null;
    _experienceLevel = ai != null
        ? WorkspaceProfileOptions.safeValue(
                WorkspaceProfileOptions.experienceLevels,
                ai.experienceLevel,
              ) ??
              'beginner'
        : null;
    _learningInterests = List<String>.from(ai?.learningInterests ?? const []);
    _assistanceAreas = List<String>.from(ai?.assistanceAreas ?? const []);
    _otherNeeds = TextEditingController(text: ai?.otherNeeds ?? '');

    if (widget.initialFocusSection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSection(widget.initialFocusSection!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _name.dispose();
    _headline.dispose();
    _city.dispose();
    _country.dispose();
    _bio.dispose();
    _jobTitle.dispose();
    _company.dispose();
    _industry.dispose();
    _institution.dispose();
    _fieldOfStudy.dispose();
    _skills.dispose();
    _interests.dispose();
    _website.dispose();
    _otherNeeds.dispose();
    super.dispose();
  }

  void _scrollToSection(String section) {
    final targetKey = switch (section) {
      'personal' => _personalKey,
      'work' => _workKey,
      'study' => _studyKey,
      'skills' => _skillsKey,
      'ai' => _aiKey,
      _ => null,
    };
    final ctx = targetKey?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openPhotoOptions() async {
    if (_busy) return;
    final changed = await showProfilePhotoOptionsModal(context, state: state);
    if (changed && mounted) {
      setState(() {});
    }
  }

  String? _nullableText(TextEditingController controller) {
    final trimmed = controller.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  List<String> _parseCommaList(String raw) {
    final seen = <String>{};
    final out = <String>[];
    for (final part in raw.split(RegExp(r'[,\n]+'))) {
      final cleaned = part.trim();
      if (cleaned.isEmpty) continue;
      final lower = cleaned.toLowerCase();
      if (seen.add(lower)) {
        out.add(cleaned);
        if (out.length >= 20) break;
      }
    }
    return out;
  }

  void _toggleCommaSuggestion(TextEditingController controller, String label) {
    if (_busy) return;
    final items = _parseCommaList(controller.text);
    final idx = items.indexWhere(
      (item) => item.toLowerCase() == label.toLowerCase(),
    );
    if (idx >= 0) {
      items.removeAt(idx);
    } else {
      items.add(label);
    }
    setState(() {
      controller.text = items.join(', ');
    });
  }

  void _toggleListOption(List<String> list, String value) {
    if (_busy) return;
    setState(() {
      if (list.contains(value)) {
        list.remove(value);
      } else {
        list.add(value);
      }
    });
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'headline': _nullableText(_headline),
      'city': _nullableText(_city),
      'country': _nullableText(_country),
      'bio': _nullableText(_bio),
      'work_status': _workStatus,
      'job_title': _nullableText(_jobTitle),
      'company': _nullableText(_company),
      'industry': _nullableText(_industry),
      'study_status': _studyStatus,
      'education_level': _educationLevel,
      'institution': _nullableText(_institution),
      'field_of_study': _nullableText(_fieldOfStudy),
      'skills': _parseCommaList(_skills.text),
      'interests': _parseCommaList(_interests.text),
      'website': _nullableText(_website),
    };

    if (_profileSections.isNotEmpty) {
      payload['profile_sections'] = List<String>.from(_profileSections);
    }
    if (_occupation != null) {
      payload['occupation'] = _occupation;
    }
    if (_experienceLevel != null) {
      payload['experience_level'] = _experienceLevel;
    }
    if (_learningInterests.isNotEmpty) {
      payload['learning_interests'] = List<String>.from(_learningInterests);
    }
    if (_assistanceAreas.isNotEmpty) {
      payload['assistance_areas'] = List<String>.from(_assistanceAreas);
    }
    final note = _nullableText(_otherNeeds);
    if (note != null || state.user?.aiPreference != null) {
      payload['other_needs'] = note;
    }

    try {
      var token = _pendingOtpToken;
      if (token == null || token.isEmpty) {
        token = await requestAndVerifyAccountOtp(
          context,
          state: state,
          purpose: 'profile_update',
          title: _t('Verify Profile Update', 'ផ្ទៀងផ្ទាត់ការកែប្រែព័ត៌មាន'),
          onBeforeDialog: () {
            if (mounted) setState(() => _busy = false);
          },
        );
      }
      if (token == null || !mounted) return;
      _pendingOtpToken = token;
      if (mounted) setState(() => _busy = true);

      await state.updateFullProfile(payload, otpVerificationToken: token);
      _pendingOtpToken = null;
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (error.statusCode == 422) {
        _pendingOtpToken = null;
      }
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not update your profile. Please try again.',
            'មិនអាចរក្សាទុកព័ត៌មានប្រវត្តិរូបបានទេ។ សូមព្យាយាមម្តងទៀត។',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = state.user?.email ?? '';
    final horizontalPad =
        (MediaQuery.sizeOf(context).width - 640).clamp(32.0, double.infinity) /
        2;

    final wm = context.wm;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: wm.bgPrimary,
        appBar: AppBar(
          backgroundColor: wm.bgPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: BackButton(
            key: const ValueKey('edit-profile-back'),
            color: wm.textPrimary,
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton(
                key: const ValueKey('edit-profile-language-toggle'),
                onPressed: _busy
                    ? null
                    : () => setState(() => state.toggleLanguage()),
                child: Text(
                  _isKm ? 'ខ្មែរ' : 'EN',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: wm.brandForeground,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Form(
          key: _form,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(horizontalPad, 4, horizontalPad, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkspacePageHeader(
                  eyebrow: _t('ACCOUNT PROFILE', 'ព័ត៌មានគណនី'),
                  title: _t('Edit profile', 'កែប្រែប្រវត្តិរូប'),
                  subtitle: _t(
                    'Update your personal, work, study, and AI information',
                    'កែប្រែព័ត៌មានផ្ទាល់ខ្លួន ការងារ ការសិក្សា និង Nova AI របស់អ្នក',
                  ),
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _name,
                  builder: (context, value, _) {
                    final trimmed = value.text.trim();
                    final previewName = trimmed.isEmpty
                        ? (state.user?.name ?? 'Work-Mind User')
                        : trimmed;
                    final avatarUrl = state.user?.profile.avatarUrl;
                    final hasPhoto =
                        avatarUrl != null && avatarUrl.trim().isNotEmpty;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: wm.isDark
                              ? [wm.bgElevated, wm.brandSoftBg]
                              : const [Color(0xFFF5F3FF), Color(0xFFEEF2FF)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: wm.brandSoftBorder),
                      ),
                      child: Row(
                        children: [
                          UserAvatar(
                            name: previewName,
                            avatarUrl: avatarUrl,
                            size: 58,
                            showShadow: true,
                            showCameraBadge: true,
                            onTap: _busy ? null : _openPhotoOptions,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  previewName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: wm.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: wm.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    InkWell(
                                      key: const ValueKey(
                                        'edit-profile-photo-button',
                                      ),
                                      onTap: _busy ? null : _openPhotoOptions,
                                      borderRadius: BorderRadius.circular(999),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: wm.bgElevated,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: wm.brandSoftBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              CupertinoIcons.camera_fill,
                                              size: 12,
                                              color: wm.brandForeground,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              hasPhoto
                                                  ? _t(
                                                      'Change photo',
                                                      'ប្តូររូបភាព',
                                                    )
                                                  : _t(
                                                      'Add photo',
                                                      'បន្ថែមរូបភាព',
                                                    ),
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: wm.brandForeground,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                _EditorSectionCard(
                  key: _personalKey,
                  title: _t('Personal Information', 'ព័ត៌មានផ្ទាល់ខ្លួន'),
                  children: [
                    _FieldLabel(text: _t('FULL NAME', 'ឈ្មោះពេញ')),
                    TextFormField(
                      key: const ValueKey('edit-profile-name-field'),
                      controller: _name,
                      enabled: !_busy,
                      maxLength: 100,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: _inputDecoration(
                        hint: _t(
                          'Enter your full name',
                          'បញ្ចូលឈ្មោះពេញរបស់អ្នក',
                        ),
                        icon: CupertinoIcons.person_fill,
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? _t(
                              'Please enter your name.',
                              'សូមបញ្ចូលឈ្មោះរបស់អ្នក។',
                            )
                          : null,
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(text: _t('SIGN-IN EMAIL', 'អ៊ីមែលគណនី')),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: wm.inputFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: wm.inputBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.mail_solid,
                            size: 17,
                            color: wm.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SelectableText(
                              email,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: wm.textSecondary,
                              ),
                            ),
                          ),
                          InkWell(
                            key: const ValueKey('edit-profile-change-email'),
                            onTap: _busy
                                ? null
                                : () async {
                                    await Navigator.of(context).push<void>(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AccountSecurityPage(
                                          state: state,
                                        ),
                                      ),
                                    );
                                    if (mounted) setState(() {});
                                  },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: wm.brandSoftBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: wm.brandSoftBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.pencil,
                                    size: 11,
                                    color: wm.brandForeground,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _t('Change', 'ប្តូរ'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: wm.brandForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: _t('HEADLINE', 'ចំណងជើង / មុខតំណែង')),
                    TextFormField(
                      controller: _headline,
                      enabled: !_busy,
                      maxLength: 160,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t(
                          'e.g. Software Developer · UI/UX Student',
                          'ឧ. អ្នកអភិវឌ្ឍន៍កម្មវិធី · និស្សិត',
                        ),
                        icon: CupertinoIcons.person_crop_rectangle_fill,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stack = constraints.maxWidth < 340;
                        final cityField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FieldLabel(text: _t('CITY', 'ទីក្រុង / ខេត្ត')),
                            TextFormField(
                              controller: _city,
                              enabled: !_busy,
                              maxLength: 100,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                hint: _t('e.g. Phnom Penh', 'ឧ. ភ្នំពេញ'),
                                icon: CupertinoIcons.location_solid,
                              ),
                            ),
                          ],
                        );
                        final countryField = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FieldLabel(text: _t('COUNTRY', 'ប្រទេស')),
                            TextFormField(
                              controller: _country,
                              enabled: !_busy,
                              maxLength: 100,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDecoration(
                                hint: _t('e.g. Cambodia', 'ឧ. កម្ពុជា'),
                                icon: CupertinoIcons.globe,
                              ),
                            ),
                          ],
                        );
                        if (stack) {
                          return Column(
                            children: [
                              cityField,
                              const SizedBox(height: 6),
                              countryField,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: cityField),
                            const SizedBox(width: 12),
                            Expanded(child: countryField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(text: _t('ABOUT YOU / BIO', 'អំពីអ្នក')),
                    TextFormField(
                      controller: _bio,
                      enabled: !_busy,
                      maxLength: 1500,
                      minLines: 2,
                      maxLines: 4,
                      decoration: _inputDecoration(
                        hint: _t(
                          'Share a short bio or your current goals',
                          'សរសេរសេចក្តីសង្ខេបខ្លីៗអំពីអ្នក ឬគោលដៅបច្ចុប្បន្ន',
                        ),
                        icon: CupertinoIcons.text_quote,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(
                      text: _t('PROFILE SECTIONS', 'ផ្នែកប្រវត្តិរូប'),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.profileSections)
                          FilterChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _profileSections.contains(option.value),
                            onSelected: _busy
                                ? null
                                : (_) => _toggleListOption(
                                    _profileSections,
                                    option.value,
                                  ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EditorSectionCard(
                  key: _workKey,
                  title: _t('Work Information', 'ព័ត៌មានការងារ'),
                  children: [
                    _FieldLabel(text: _t('WORK STATUS', 'ស្ថានភាពការងារ')),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.workStatuses)
                          ChoiceChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _workStatus == option.value,
                            onSelected: _busy
                                ? null
                                : (selected) => setState(
                                    () => _workStatus = selected
                                        ? option.value
                                        : null,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: _t('ROLE / JOB TITLE', 'តួនាទី')),
                    TextFormField(
                      controller: _jobTitle,
                      enabled: !_busy,
                      maxLength: 120,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t(
                          'e.g. Software Developer',
                          'ឧ. អ្នកអភិវឌ្ឍន៍កម្មវិធី',
                        ),
                        icon: CupertinoIcons.briefcase_fill,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(text: _t('COMPANY', 'ក្រុមហ៊ុន / ស្ថាប័ន')),
                    TextFormField(
                      controller: _company,
                      enabled: !_busy,
                      maxLength: 120,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t('Company or organization', 'ឈ្មោះក្រុមហ៊ុន'),
                        icon: CupertinoIcons.building_2_fill,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(text: _t('INDUSTRY', 'វិស័យ')),
                    TextFormField(
                      controller: _industry,
                      enabled: !_busy,
                      maxLength: 120,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t('e.g. Technology, Finance', 'ឧ. បច្ចេកវិទ្យា'),
                        icon: CupertinoIcons.layers_fill,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EditorSectionCard(
                  key: _studyKey,
                  title: _t('Study Information', 'ព័ត៌មានការសិក្សា'),
                  children: [
                    _FieldLabel(text: _t('STUDY STATUS', 'ស្ថានភាពការសិក្សា')),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.studyStatuses)
                          ChoiceChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _studyStatus == option.value,
                            onSelected: _busy
                                ? null
                                : (selected) => setState(
                                    () => _studyStatus = selected
                                        ? option.value
                                        : null,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: _t('EDUCATION LEVEL', 'កម្រិតការសិក្សា')),
                    DropdownButtonFormField<String>(
                      initialValue: _educationLevel,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        hint: _t(
                          'Select education level',
                          'ជ្រើសរើសកម្រិតសិក្សា',
                        ),
                        icon: CupertinoIcons.book_fill,
                      ),
                      items: [
                        for (final option
                            in WorkspaceProfileOptions.educationLevels)
                          DropdownMenuItem(
                            value: option.value,
                            child: Text(option.displayLabel(khmer: _isKm)),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (val) => setState(() => _educationLevel = val),
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: _t('INSTITUTION', 'សាលា ឬសាកលវិទ្យាល័យ')),
                    TextFormField(
                      controller: _institution,
                      enabled: !_busy,
                      maxLength: 160,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t(
                          'School, college, or university',
                          'ឈ្មោះសាលា ឬស្ថាប័នសិក្សា',
                        ),
                        icon: CupertinoIcons.rosette,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FieldLabel(text: _t('FIELD OF STUDY', 'ជំនាញសិក្សា')),
                    TextFormField(
                      controller: _fieldOfStudy,
                      enabled: !_busy,
                      maxLength: 160,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: _t(
                          'e.g. Software Engineering',
                          'ឧ. វិស្វកម្មសូហ្វវែរ',
                        ),
                        icon: CupertinoIcons.doc_text_fill,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EditorSectionCard(
                  key: _skillsKey,
                  title: _t(
                    'Skills, Interests & Portfolio',
                    'ជំនាញ ចំណាប់អារម្មណ៍ និង Portfolio',
                  ),
                  children: [
                    _FieldLabel(text: _t('SKILLS', 'ជំនាញ (ប្រើក្បៀស)')),
                    TextFormField(
                      controller: _skills,
                      enabled: !_busy,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: 'Laravel, Flutter, PostgreSQL',
                        icon: CupertinoIcons.chevron_left_slash_chevron_right,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final skill
                            in WorkspaceProfileOptions.suggestedDevSkills)
                          ActionChip(
                            label: Text(skill),
                            onPressed: _busy
                                ? null
                                : () => _toggleCommaSuggestion(_skills, skill),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: _t('INTERESTS', 'ចំណាប់អារម្មណ៍ (ប្រើក្បៀស)'),
                    ),
                    TextFormField(
                      controller: _interests,
                      enabled: !_busy,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: 'AI & Tech, Productivity, UI/UX Design',
                        icon: CupertinoIcons.heart_fill,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final interest
                            in WorkspaceProfileOptions.suggestedInterests)
                          ActionChip(
                            label: Text(interest),
                            onPressed: _busy
                                ? null
                                : () => _toggleCommaSuggestion(
                                    _interests,
                                    interest,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: _t('WEBSITE / PORTFOLIO', 'គេហទំព័រ / PORTFOLIO'),
                    ),
                    TextFormField(
                      controller: _website,
                      enabled: !_busy,
                      maxLength: 255,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: _inputDecoration(
                        hint: 'https://yourportfolio.com',
                        icon: CupertinoIcons.globe,
                      ),
                      validator: (value) {
                        final raw = (value ?? '').trim();
                        if (raw.isEmpty) return null;
                        final uri = Uri.tryParse(raw);
                        if (uri == null ||
                            (uri.scheme != 'http' && uri.scheme != 'https') ||
                            uri.host.isEmpty) {
                          return _t(
                            'Enter a valid http:// or https:// URL.',
                            'សូមបញ្ចូល URL ត្រឹមត្រូវ (http:// ឬ https://)។',
                          );
                        }
                        return null;
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EditorSectionCard(
                  key: _aiKey,
                  title: _t('Nova AI Personalization', 'ការកំណត់ Nova AI'),
                  children: [
                    _FieldLabel(text: _t('MAIN ROLE', 'តួនាទីសំខាន់')),
                    DropdownButtonFormField<String>(
                      initialValue: _occupation,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        hint: _t('Select occupation', 'ជ្រើសរើសមុខរបរ'),
                        icon: CupertinoIcons.sparkles,
                      ),
                      items: [
                        for (final option
                            in WorkspaceProfileOptions.occupations)
                          DropdownMenuItem(
                            value: option.value,
                            child: Text(option.displayLabel(khmer: _isKm)),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (val) => setState(() => _occupation = val),
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: _t('EXPERIENCE LEVEL', 'កម្រិតបទពិសោធន៍'),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.experienceLevels)
                          ChoiceChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _experienceLevel == option.value,
                            onSelected: _busy
                                ? null
                                : (selected) => setState(
                                    () => _experienceLevel = selected
                                        ? option.value
                                        : null,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: _t('LEARNING INTERESTS', 'ប្រធានបទចង់រៀន'),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.learningInterests)
                          FilterChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _learningInterests.contains(option.value),
                            onSelected: _busy
                                ? null
                                : (_) => _toggleListOption(
                                    _learningInterests,
                                    option.value,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(
                      text: _t('HELP AREAS', 'ផ្នែកដែលចង់ឱ្យ Nova ជួយ'),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final option
                            in WorkspaceProfileOptions.assistanceAreas)
                          FilterChip(
                            label: Text(option.displayLabel(khmer: _isKm)),
                            selected: _assistanceAreas.contains(option.value),
                            onSelected: _busy
                                ? null
                                : (_) => _toggleListOption(
                                    _assistanceAreas,
                                    option.value,
                                  ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _FieldLabel(text: _t('GOALS / NOTE', 'គោលដៅ / កំណត់ចំណាំ')),
                    TextFormField(
                      controller: _otherNeeds,
                      enabled: !_busy,
                      maxLength: 1000,
                      minLines: 2,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        hint: _t(
                          'Any extra context or goals for Nova AI',
                          'គោលដៅបន្ថែម ឬកំណត់ចំណាំសម្រាប់ Nova AI',
                        ),
                        icon: CupertinoIcons.chat_bubble_text_fill,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: wm.bgElevated,
            border: Border(top: BorderSide(color: wm.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                12,
                horizontalPad,
                12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: wm.dangerBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: wm.dangerBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.exclamationmark_triangle_fill,
                              size: 16,
                              color: wm.dangerFg,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: wm.dangerFg,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: WorkMindSecondaryButton(
                          label: _t('Cancel', 'បោះបង់'),
                          onTap: _busy
                              ? null
                              : () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: WorkMindGradientButton(
                          label: _busy
                              ? _t('Saving…', 'កំពុងរក្សាទុក…')
                              : _t('Save changes', 'រក្សាទុកការផ្លាស់ប្តូរ'),
                          palette: WorkMindModalPalette.brand,
                          busy: _busy,
                          onTap: _busy ? null : _save,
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

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    final wm = context.wm;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: wm.textFaint),
      filled: true,
      fillColor: wm.inputFill,
      prefixIcon: Icon(icon, size: 17, color: wm.brandForeground),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: wm.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: wm.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: wm.brand, width: 1.7),
      ),
    );
  }
}
