part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupPreferences on _WorkspaceOnboardingScreenState {
  IconData _learningIcon(String value) => switch (value) {
    'technology' => CupertinoIcons.desktopcomputer,
    'languages' => CupertinoIcons.chat_bubble_2,
    'business' => CupertinoIcons.briefcase,
    'design_creative' => CupertinoIcons.paintbrush,
    'finance' => CupertinoIcons.money_dollar_circle,
    'marketing_sales' => CupertinoIcons.graph_circle,
    'leadership' => CupertinoIcons.person_2,
    'health_wellness' => CupertinoIcons.heart,
    'academic' => CupertinoIcons.book,
    'life_skills' => CupertinoIcons.lightbulb,
    _ => CupertinoIcons.sparkles,
  };

  IconData _assistIcon(String value) => switch (value) {
    'learning' => CupertinoIcons.book_fill,
    'work' => CupertinoIcons.briefcase_fill,
    'personal' => CupertinoIcons.person_crop_circle,
    'career' => CupertinoIcons.arrow_up_right_circle,
    'technical' => CupertinoIcons.wrench_fill,
    'writing_translation' => CupertinoIcons.pencil_outline,
    'planning' => CupertinoIcons.calendar_today,
    _ => CupertinoIcons.sparkles,
  };

  Widget _buildStepThree({
    required String displayName,
    required String displayEmail,
    required String headlinePreview,
    required String locationPreview,
  }) {
    final wm = context.wm;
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

    final occupationLabel =
        WorkspaceProfileOptions.labelFor(
          WorkspaceProfileOptions.occupations,
          _occupation,
          khmer: _isKm,
        ) ??
        _occupation;
    final experienceLabel =
        WorkspaceProfileOptions.labelFor(
          WorkspaceProfileOptions.experienceLevels,
          _experienceLevel,
          khmer: _isKm,
        ) ??
        _experienceLevel;

    final expMeta = {
      'beginner': (
        CupertinoIcons.sparkles,
        _t('Guided steps', 'ណែនាំជាជំហាន'),
      ),
      'intermediate': (
        CupertinoIcons.rocket_fill,
        _t('Balanced tips', 'តុល្យភាពល្អ'),
      ),
      'advanced': (
        CupertinoIcons.bolt_fill,
        _t('Fast & concise', 'រហ័ស និងស៊ីជម្រៅ'),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NovaPreviewCard(
          displayName: displayName,
          occupationLabel: occupationLabel,
          experienceLabel: experienceLabel,
          assistanceLabels: assistanceLabels,
          isKm: _isKm,
        ),
        const SizedBox(height: 14),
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
                  decoration: const InputDecoration(
                    prefixIcon: Icon(CupertinoIcons.person_crop_square),
                  ),
                  items: [
                    for (final opt in WorkspaceProfileOptions.occupations)
                      DropdownMenuItem(
                        value: opt.value,
                        child: Text(opt.displayLabel(khmer: _isKm)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) _updateView(() => _occupation = value);
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _t('EXPERIENCE LEVEL *', 'កម្រិតបទពិសោធន៍ *'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (
                    var i = 0;
                    i < WorkspaceProfileOptions.experienceLevels.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final opt =
                              WorkspaceProfileOptions.experienceLevels[i];
                          final selected = _experienceLevel == opt.value;
                          final meta = expMeta[opt.value]!;
                          return InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _updateView(() => _experienceLevel = opt.value);
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: motionDuration(context, 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? wm.brandSoftBg : wm.bgSubtle,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected ? wm.brand : wm.border,
                                  width: selected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    meta.$1,
                                    size: 16,
                                    color: selected
                                        ? wm.brandForeground
                                        : wm.textMuted,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    opt.displayLabel(khmer: _isKm),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? wm.brandForeground
                                          : wm.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    meta.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: wm.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _t('WHAT DO YOU WANT TO LEARN? *', 'តើអ្នកចង់រៀនអ្វីខ្លះ? *'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in WorkspaceProfileOptions.learningInterests)
                    FilterChip(
                      avatar: Icon(
                        _learningIcon(opt.value),
                        size: 14,
                        color: _learningInterests.contains(opt.value)
                            ? wm.brandForeground
                            : wm.textMuted,
                      ),
                      label: Text(opt.displayLabel(khmer: _isKm)),
                      selected: _learningInterests.contains(opt.value),
                      onSelected: (selected) {
                        HapticFeedback.selectionClick();
                        _updateView(() {
                          if (selected) {
                            _learningInterests.add(opt.value);
                          } else {
                            _learningInterests.remove(opt.value);
                          }
                        });
                      },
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
                  color: wm.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opt in WorkspaceProfileOptions.assistanceAreas)
                    FilterChip(
                      avatar: Icon(
                        _assistIcon(opt.value),
                        size: 14,
                        color: _assistanceAreas.contains(opt.value)
                            ? wm.brandForeground
                            : wm.textMuted,
                      ),
                      label: Text(opt.displayLabel(khmer: _isKm)),
                      selected: _assistanceAreas.contains(opt.value),
                      onSelected: (selected) {
                        HapticFeedback.selectionClick();
                        _updateView(() {
                          if (selected) {
                            _assistanceAreas.add(opt.value);
                          } else {
                            _assistanceAreas.remove(opt.value);
                          }
                        });
                      },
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
              _SummaryRow(
                label: _t('Full name', 'ឈ្មោះពេញ'),
                value: displayName,
              ),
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
                value: '$occupationLabel · $experienceLabel',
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
            color: wm.successBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: wm.successBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                CupertinoIcons.lock_shield_fill,
                color: wm.successFg,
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
                    color: wm.successFg,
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
}
