part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupPreferences on _WorkspaceOnboardingScreenState {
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
                    if (value != null) _updateView(() => _occupation = value);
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
                  for (
                    var i = 0;
                    i < WorkspaceProfileOptions.experienceLevels.length;
                    i++
                  ) ...[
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
                        selected:
                            _experienceLevel ==
                            WorkspaceProfileOptions.experienceLevels[i].value,
                        onSelected: (_) => _updateView(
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
                _t('WHAT DO YOU WANT TO LEARN? *', 'តើអ្នកចង់រៀនអ្វីខ្លះ? *'),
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
                      onSelected: (selected) => _updateView(() {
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
                      onSelected: (selected) => _updateView(() {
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
}
