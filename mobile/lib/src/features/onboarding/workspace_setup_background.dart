part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupBackground on _WorkspaceOnboardingScreenState {
  int _countFilled(List<bool> values) => values.where((v) => v).length;

  Widget _buildStepTwo() {
    final activeSkills = _parsedList(_skills.text)
        .map((s) => s.toLowerCase())
        .toSet();
    final activeInterests = _parsedList(_interests.text)
        .map((s) => s.toLowerCase())
        .toSet();

    final workFilled = _countFilled([
      (_workStatus ?? '').isNotEmpty,
      _jobTitle.text.trim().isNotEmpty,
      _company.text.trim().isNotEmpty,
      _industry.text.trim().isNotEmpty,
    ]);
    final studyFilled = _countFilled([
      (_studyStatus ?? '').isNotEmpty,
      (_educationLevel ?? '').isNotEmpty,
      _institution.text.trim().isNotEmpty,
      _fieldOfStudy.text.trim().isNotEmpty,
    ]);
    final otherFilled = _countFilled([
      activeSkills.isNotEmpty,
      activeInterests.isNotEmpty,
      _website.text.trim().isNotEmpty,
    ]);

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
            'Choose at least one area. Tap any card below to expand or collapse details.',
            'ជ្រើសរើសយ៉ាងហោចណាស់មួយផ្នែក។ ចុចលើកាតខាងក្រោមដើម្បីបើក ឬបិទព័ត៌មានលម្អិត។',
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
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _updateView(() {
                      if (_sections.contains(option.value)) {
                        _sections.remove(option.value);
                      } else {
                        _sections.add(option.value);
                        _expandedCards.add(option.value);
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        if (_sections.contains('work')) ...[
          const SizedBox(height: 14),
          _CollapsibleContextCard(
            eyebrow: _t('WORK CONTEXT', 'ព័ត៌មានការងារ'),
            title: _t('Work information', 'ព័ត៌មានការងារ'),
            badgeText: workFilled > 0
                ? '$workFilled / 4'
                : _t('Optional', 'ស្រេចចិត្ត'),
            highlighted: workFilled > 0,
            expanded: _expandedCards.contains('work'),
            onToggleExpand: () => _updateView(() {
              if (!_expandedCards.remove('work')) {
                _expandedCards.add('work');
              }
            }),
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
                      prefixIcon: const Icon(CupertinoIcons.briefcase),
                      hintText: _t('Select work status', 'ជ្រើសរើសស្ថានភាព'),
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.workStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) =>
                        _updateView(() => _workStatus = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Job title', 'តួនាទី ឬមុខតំណែង'),
                  child: TextField(
                    controller: _jobTitle,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(CupertinoIcons.person_badge_plus),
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
                      prefixIcon: const Icon(CupertinoIcons.building_2_fill),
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
                      prefixIcon: const Icon(CupertinoIcons.chart_bar),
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
          _CollapsibleContextCard(
            eyebrow: _t('STUDY CONTEXT', 'ព័ត៌មានការសិក្សា'),
            title: _t('Study information', 'ព័ត៌មានការសិក្សា'),
            badgeText: studyFilled > 0
                ? '$studyFilled / 4'
                : _t('Optional', 'ស្រេចចិត្ត'),
            highlighted: studyFilled > 0,
            expanded: _expandedCards.contains('study'),
            onToggleExpand: () => _updateView(() {
              if (!_expandedCards.remove('study')) {
                _expandedCards.add('study');
              }
            }),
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
                      prefixIcon: const Icon(CupertinoIcons.book),
                      hintText: _t('Select study status', 'ជ្រើសរើសស្ថានភាព'),
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.studyStatuses)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) =>
                        _updateView(() => _studyStatus = value),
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
                      prefixIcon: const Icon(Icons.school_outlined),
                      hintText: _t(
                        'Select education level',
                        'ជ្រើសរើសកម្រិតសិក្សា',
                      ),
                    ),
                    items: [
                      for (final opt in WorkspaceProfileOptions.educationLevels)
                        DropdownMenuItem(
                          value: opt.value,
                          child: Text(opt.displayLabel(khmer: _isKm)),
                        ),
                    ],
                    onChanged: (value) =>
                        _updateView(() => _educationLevel = value),
                  ),
                ),
                const SizedBox(height: 12),
                _LabeledField(
                  label: _t('Institution', 'សាលា ឬស្ថាប័នសិក្សា'),
                  child: TextField(
                    controller: _institution,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.account_balance_outlined),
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
                      prefixIcon: const Icon(CupertinoIcons.compass),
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
          _CollapsibleContextCard(
            eyebrow: _t('SKILLS & PORTFOLIO', 'ជំនាញ និងចំណាប់អារម្មណ៍'),
            title: _t('Skills and interests', 'ជំនាញ និងចំណាប់អារម្មណ៍'),
            badgeText: otherFilled > 0
                ? '$otherFilled / 3'
                : _t('Optional', 'ស្រេចចិត្ត'),
            highlighted: otherFilled > 0,
            expanded: _expandedCards.contains('other'),
            onToggleExpand: () => _updateView(() {
              if (!_expandedCards.remove('other')) {
                _expandedCards.add('other');
              }
            }),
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
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _toggleSuggestedTag(_skills, skill);
                        },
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
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _toggleSuggestedTag(_interests, interest);
                        },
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
                      prefixIcon: Icon(CupertinoIcons.link),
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
}
