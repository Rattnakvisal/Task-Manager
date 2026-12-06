part of 'profile_view.dart';

class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({
    super.key,
    required this.state,
    required this.onEditProfile,
    required this.onOpenSetupStep,
  });

  final AppState state;
  final Future<void> Function({String? section}) onEditProfile;
  final Future<void> Function(int step) onOpenSetupStep;

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  String _selectedTab = 'all';

  AppState get state => widget.state;

  Future<void> _openPhotoPicker() async {
    final changed = await showProfilePhotoOptionsModal(context, state: state);
    if (changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (state.user?.profile.avatarUrl?.isNotEmpty ?? false)
                ? (state.isKhmer
                      ? 'បានអាប់ដេតរូបភាពប្រវត្តិរូប។'
                      : 'Profile photo updated.')
                : (state.isKhmer
                      ? 'បានលុបរូបភាពប្រវត្តិរូប។'
                      : 'Profile photo removed.'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final isKm = state.isKhmer;
        String t(String en, String km) => isKm ? km : en;
        final notSet = t('Not set', 'មិនទាន់បំពេញ');

        final user = state.user;
        final profile = user?.profile ?? const UserProfileData();
        final aiPreference = user?.aiPreference;
        final email = user?.email ?? t('No email available', 'មិនមានអ៊ីមែល');
        final totalTasks = state.tasks.length;
        final completedTasks = state.tasks.where((t) => t.completed).length;
        final streakCount = state.streak.streakCount > 0
            ? state.streak.streakCount
            : (user?.syncSummary.currentStreak ?? 0);
        final sectionLabels = profile.profileSections
            .map(
              (section) =>
                  WorkspaceProfileOptions.labelFor(
                    WorkspaceProfileOptions.profileSections,
                    section,
                    khmer: isKm,
                  ) ??
                  section,
            )
            .toList();

        final showPersonal =
            _selectedTab == 'all' || _selectedTab == 'personal';
        final showWorkStudy =
            _selectedTab == 'all' || _selectedTab == 'work_study';
        final showSkillsAi =
            _selectedTab == 'all' || _selectedTab == 'skills_ai';

        final wm = context.wm;
        return Scaffold(
          backgroundColor: wm.bgPrimary,
          appBar: AppBar(
            backgroundColor: wm.bgPrimary,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: const BackButton(key: ValueKey('manage-profile-back')),
            title: Text(
              t('Manage Profile', 'គ្រប់គ្រងប្រវត្តិរូប'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: wm.textPrimary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => widget.onEditProfile(),
                child: Text(
                  t('Edit profile', 'កែប្រែប្រវត្តិរូប'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: wm.brandForeground,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProfileHeroCard(
                      name: user?.name ?? 'Work-Mind User',
                      avatarUrl: profile.avatarUrl,
                      email: email,
                      headline: profile.headline,
                      location: profile.locationLabel,
                      completionPercentage: profile.completionPercentage,
                      completedTasks: completedTasks,
                      totalTasks: totalTasks,
                      streakDays: streakCount,
                      isVerified: user?.onboardingCompleted == true,
                      isKhmer: isKm,
                      onEdit: () => widget.onEditProfile(),
                      onPickPhoto: _openPhotoPicker,
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final tab in [
                            ('all', t('Overview', 'ទូទៅ')),
                            ('personal', t('Personal', 'ផ្ទាល់ខ្លួន')),
                            (
                              'work_study',
                              t('Work & Study', 'ការងារ និងសិក្សា'),
                            ),
                            ('skills_ai', t('Skills & AI', 'ជំនាញ និង AI')),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _ManageFilterChip(
                                key: ValueKey('manage-filter-${tab.$1}'),
                                label: tab.$2,
                                selected: _selectedTab == tab.$1,
                                onTap: () =>
                                    setState(() => _selectedTab = tab.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (showPersonal) ...[
                      _detailsSectionHeader(
                        t('PERSONAL INFORMATION', 'ព័ត៌មានផ្ទាល់ខ្លួន'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () =>
                            widget.onEditProfile(section: 'personal'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StructuredDetailRow(
                              icon: CupertinoIcons.person_fill,
                              tint: const Color(0xFF5B4DFF),
                              label: t('Full name', 'ឈ្មោះពេញ'),
                              value: user?.name ?? notSet,
                              muted: user?.name == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.mail_solid,
                              tint: const Color(0xFF0EA5E9),
                              label: t('Email address', 'អ៊ីមែលគណនី'),
                              value: email,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.person_crop_rectangle_fill,
                              tint: const Color(0xFF4F46E5),
                              label: t('Headline', 'មុខតំណែង / ចំណងជើង'),
                              value: profile.headline ?? notSet,
                              muted: profile.headline == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.location_solid,
                              tint: const Color(0xFF0EA5E9),
                              label: t('City', 'ទីក្រុង / ខេត្ត'),
                              value: profile.city ?? notSet,
                              muted: profile.city == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.globe,
                              tint: const Color(0xFF0D9488),
                              label: t('Country', 'ប្រទេស'),
                              value: profile.country ?? notSet,
                              muted: profile.country == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.text_quote,
                              tint: const Color(0xFF8B5CF6),
                              label: t('About you', 'អំពីអ្នក'),
                              value: profile.bio ?? notSet,
                              multiline: true,
                              muted: profile.bio == null,
                            ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.square_grid_2x2_fill,
                              tint: const Color(0xFFF59E0B),
                              label: t('Focus areas', 'ផ្នែកប្រវត្តិរូប'),
                              value: sectionLabels.isNotEmpty
                                  ? sectionLabels.join(' · ')
                                  : notSet,
                              muted: sectionLabels.isEmpty,
                            ),
                            const _HairlineDivider(),
                            Row(
                              children: [
                                _IconSquircle(
                                  icon: CupertinoIcons.checkmark_shield_fill,
                                  color: const Color(0xFF10B981),
                                  size: 34,
                                  iconSize: 17,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t('Account status', 'ស្ថានភាពគណនី'),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: wm.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        user != null
                                            ? t(
                                                'Member #${user.id} · Active & synced',
                                                'សមាជិក #${user.id} · សកម្ម និង Sync',
                                              )
                                            : t(
                                                'Active & synced',
                                                'សកម្ម និង Sync',
                                              ),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: wm.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  flex: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: wm.successBg,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: wm.successBorder,
                                      ),
                                    ),
                                    child: Text(
                                      user?.onboardingCompleted == true
                                          ? t('Verified', 'បានផ្ទៀងផ្ទាត់')
                                          : t('Pending setup', 'មិនទាន់រៀបចំ'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: wm.successFg,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (showWorkStudy) ...[
                      _detailsSectionHeader(
                        t('WORK & STUDY', 'ការងារ និងការសិក្សា'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () => widget.onEditProfile(section: 'work'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.briefcase_fill,
                              tint: const Color(0xFF4338CA),
                              title: t('Work', 'ការងារ'),
                              badge:
                                  WorkspaceProfileOptions.labelFor(
                                    WorkspaceProfileOptions.workStatuses,
                                    profile.workStatus,
                                    khmer: isKm,
                                  ) ??
                                  notSet,
                              rows: [
                                (
                                  t('Role', 'តួនាទី'),
                                  profile.jobTitle ?? notSet,
                                  profile.jobTitle == null,
                                ),
                                (
                                  t('Company', 'ក្រុមហ៊ុន'),
                                  profile.company ?? notSet,
                                  profile.company == null,
                                ),
                                (
                                  t('Industry', 'វិស័យ'),
                                  profile.industry ?? notSet,
                                  profile.industry == null,
                                ),
                              ],
                            ),
                            const _HairlineDivider(),
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.book_fill,
                              tint: const Color(0xFF0EA5E9),
                              title: t('Study', 'ការសិក្សា'),
                              badge:
                                  WorkspaceProfileOptions.labelFor(
                                    WorkspaceProfileOptions.studyStatuses,
                                    profile.studyStatus,
                                    khmer: isKm,
                                  ) ??
                                  notSet,
                              rows: [
                                (
                                  t('Education', 'កម្រិតសិក្សា'),
                                  WorkspaceProfileOptions.labelFor(
                                        WorkspaceProfileOptions.educationLevels,
                                        profile.educationLevel,
                                        khmer: isKm,
                                      ) ??
                                      profile.educationLevel ??
                                      notSet,
                                  profile.educationLevel == null,
                                ),
                                (
                                  t('Institution', 'សាលា ឬស្ថាប័ន'),
                                  profile.institution ?? notSet,
                                  profile.institution == null,
                                ),
                                (
                                  t('Field of study', 'ជំនាញសិក្សា'),
                                  profile.fieldOfStudy ?? notSet,
                                  profile.fieldOfStudy == null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    if (showSkillsAi) ...[
                      _detailsSectionHeader(
                        t('SKILLS & NOVA AI', 'ជំនាញ និង NOVA AI'),
                        actionLabel: t('Edit', 'កែប្រែ'),
                        onAction: () => widget.onEditProfile(section: 'skills'),
                      ),
                      Container(
                        decoration: wm.cardDecoration(radius: 22),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ProfileGroupBlock(
                              icon: CupertinoIcons.sparkles,
                              tint: const Color(0xFF7C3AED),
                              title: t(
                                'Nova personalization',
                                'ការកំណត់ Nova AI',
                              ),
                              badge: aiPreference != null
                                  ? WorkspaceProfileOptions.labelFor(
                                      WorkspaceProfileOptions.experienceLevels,
                                      aiPreference.experienceLevel,
                                      khmer: isKm,
                                    )
                                  : notSet,
                              rows: [
                                (
                                  t('Main role', 'តួនាទីសំខាន់'),
                                  aiPreference != null
                                      ? (WorkspaceProfileOptions.labelFor(
                                              WorkspaceProfileOptions
                                                  .occupations,
                                              aiPreference.occupation,
                                              khmer: isKm,
                                            ) ??
                                            aiPreference.occupation)
                                      : notSet,
                                  aiPreference == null,
                                ),
                                (
                                  t('Learning', 'ចង់រៀន'),
                                  aiPreference != null &&
                                          aiPreference
                                              .learningInterests
                                              .isNotEmpty
                                      ? aiPreference.learningInterests
                                            .map(
                                              (item) =>
                                                  WorkspaceProfileOptions.labelFor(
                                                    WorkspaceProfileOptions
                                                        .learningInterests,
                                                    item,
                                                    khmer: isKm,
                                                  ) ??
                                                  item,
                                            )
                                            .join(', ')
                                      : notSet,
                                  aiPreference == null ||
                                      aiPreference.learningInterests.isEmpty,
                                ),
                                (
                                  t('Help areas', 'ជំនួយ'),
                                  aiPreference != null &&
                                          aiPreference
                                              .assistanceAreas
                                              .isNotEmpty
                                      ? aiPreference.assistanceAreas
                                            .map(
                                              (item) =>
                                                  WorkspaceProfileOptions.labelFor(
                                                    WorkspaceProfileOptions
                                                        .assistanceAreas,
                                                    item,
                                                    khmer: isKm,
                                                  ) ??
                                                  item,
                                            )
                                            .join(', ')
                                      : notSet,
                                  aiPreference == null ||
                                      aiPreference.assistanceAreas.isEmpty,
                                ),
                                (
                                  t('Goals / note', 'គោលដៅ / កំណត់ចំណាំ'),
                                  aiPreference?.otherNeeds ?? notSet,
                                  aiPreference?.otherNeeds == null,
                                ),
                              ],
                            ),
                            const _HairlineDivider(),
                            if (profile.skills.isNotEmpty)
                              _TagChipGroup(
                                icon: CupertinoIcons
                                    .chevron_left_slash_chevron_right,
                                tint: wm.infoFg,
                                label: t('Skills', 'ជំនាញ'),
                                tags: profile.skills,
                                bgColor: wm.infoBg,
                                fgColor: wm.infoFg,
                              )
                            else
                              _StructuredDetailRow(
                                icon: CupertinoIcons
                                    .chevron_left_slash_chevron_right,
                                tint: wm.infoFg,
                                label: t('Skills', 'ជំនាញ'),
                                value: notSet,
                                muted: true,
                              ),
                            const _HairlineDivider(),
                            if (profile.interests.isNotEmpty)
                              _TagChipGroup(
                                icon: CupertinoIcons.heart_fill,
                                tint: const Color(0xFFE11D48),
                                label: t('Interests', 'ចំណាប់អារម្មណ៍'),
                                tags: profile.interests,
                                bgColor: wm.violetBg,
                                fgColor: wm.violetFg,
                              )
                            else
                              _StructuredDetailRow(
                                icon: CupertinoIcons.heart_fill,
                                tint: const Color(0xFFE11D48),
                                label: t('Interests', 'ចំណាប់អារម្មណ៍'),
                                value: notSet,
                                muted: true,
                              ),
                            const _HairlineDivider(),
                            _StructuredDetailRow(
                              icon: CupertinoIcons.globe,
                              tint: const Color(0xFF0D9488),
                              label: t(
                                'Website / portfolio',
                                'គេហទំព័រ / Portfolio',
                              ),
                              value: profile.website ?? notSet,
                              muted: profile.website == null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => widget.onOpenSetupStep(0),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: wm.bgElevated,
                        foregroundColor: wm.brandForeground,
                        side: BorderSide(color: wm.brandSoftBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(
                        CupertinoIcons.slider_horizontal_3,
                        size: 18,
                      ),
                      label: Text(
                        t(
                          'Open step-by-step setup wizard',
                          'បើកកម្មវិធីរៀបចំប្រវត្តិរូបតាមជំហាន',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailsSectionHeader(
    String title, {
    String? actionLabel,
    VoidCallback? onAction,
  }) => Builder(
    builder: (context) {
      final wm = context.wm;
      return Padding(
        padding: const EdgeInsets.only(left: 4, right: 2, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: wm.textMuted,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
