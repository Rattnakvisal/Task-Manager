part of 'workspace_onboarding_screen.dart';

extension _WorkspaceSetupIdentity on _WorkspaceOnboardingScreenState {
  Widget _buildStepOne(String email) {
    final wm = context.wm;
    final headlinePresets = _isKm
        ? const [
            ('Software Developer', 'software_it'),
            ('និស្សិតសាកលវិទ្យាល័យ', 'student'),
            ('អ្នករចនា UI/UX', 'design_creative'),
            ('Freelancer', 'freelancer'),
            ('អ្នកគ្រប់គ្រងគម្រោង', 'business'),
          ]
        : const [
            ('Software Developer', 'software_it'),
            ('University Student', 'student'),
            ('UI/UX Designer', 'design_creative'),
            ('Freelancer', 'freelancer'),
            ('Product Builder', 'business'),
          ];

    final quickLocations = _isKm
        ? const [
            ('ភ្នំពេញ', 'កម្ពុជា'),
            ('សៀមរាប', 'កម្ពុជា'),
            ('Phnom Penh', 'Cambodia'),
          ]
        : const [
            ('Phnom Penh', 'Cambodia'),
            ('Siem Reap', 'Cambodia'),
            ('Remote', 'Global'),
          ];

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
                  Icon(CupertinoIcons.mail_solid, size: 16, color: wm.infoFg),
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
                prefixIcon: const Icon(CupertinoIcons.person),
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
                prefixIcon: const Icon(CupertinoIcons.sparkles),
                hintText: _t(
                  'e.g. Software Developer, student, or freelancer',
                  'ឧ. អ្នកអភិវឌ្ឍន៍កម្មវិធី និស្សិត ឬ Freelancer',
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (presetLabel, presetOccupation) in headlinePresets)
                _QuickPresetChip(
                  label: presetLabel,
                  selected: _headline.text.trim() == presetLabel,
                  icon: _headline.text.trim() == presetLabel
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.plus_circle,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _updateView(() {
                      _headline.text = presetLabel;
                      _occupation = presetOccupation;
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          _LabeledField(
            label: _t('A little about you', 'អំពីអ្នកបន្តិច'),
            child: TextField(
              controller: _bio,
              maxLines: 3,
              decoration: InputDecoration(
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 42),
                  child: Icon(CupertinoIcons.text_quote),
                ),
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
                    prefixIcon: const Icon(CupertinoIcons.location),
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
                    prefixIcon: const Icon(CupertinoIcons.globe),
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
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (cityVal, countryVal) in quickLocations)
                _QuickPresetChip(
                  label: '$cityVal, $countryVal',
                  selected:
                      _city.text.trim() == cityVal &&
                      _country.text.trim() == countryVal,
                  icon: CupertinoIcons.map_pin_ellipse,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _updateView(() {
                      _city.text = cityVal;
                      _country.text = countryVal;
                    });
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
