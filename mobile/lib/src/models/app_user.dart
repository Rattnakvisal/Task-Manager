class WorkspaceChoiceOption {
  const WorkspaceChoiceOption(
    this.value,
    this.label, {
    this.subtitle,
    this.labelKm,
    this.subtitleKm,
  });

  final String value;
  final String label;
  final String? subtitle;
  final String? labelKm;
  final String? subtitleKm;

  String displayLabel({bool khmer = false}) =>
      khmer ? (labelKm ?? label) : label;

  String? displaySubtitle({bool khmer = false}) =>
      khmer ? (subtitleKm ?? subtitle) : subtitle;
}

class WorkspaceProfileOptions {
  WorkspaceProfileOptions._();

  static const profileSections = [
    WorkspaceChoiceOption(
      'work',
      'Work',
      subtitle: 'Career, company, and professional goals',
      labelKm: 'ការងារ',
      subtitleKm: 'អាជីព ក្រុមហ៊ុន និងគោលដៅវិជ្ជាជីវៈ',
    ),
    WorkspaceChoiceOption(
      'study',
      'Study',
      subtitle: 'Education, courses, and learning goals',
      labelKm: 'ការសិក្សា',
      subtitleKm: 'ការអប់រំ វគ្គសិក្សា និងគោលដៅរៀនសូត្រ',
    ),
    WorkspaceChoiceOption(
      'other',
      'Personal growth',
      subtitle: 'Skills, interests, and portfolio',
      labelKm: 'ការអភិវឌ្ឍខ្លួន',
      subtitleKm: 'ជំនាញ ចំណាប់អារម្មណ៍ និង Portfolio',
    ),
  ];

  static const workStatuses = [
    WorkspaceChoiceOption('employed', 'Employed', labelKm: 'កំពុងបម្រើការងារ'),
    WorkspaceChoiceOption(
      'self_employed',
      'Self-employed',
      labelKm: 'ធ្វើការងារខ្លួនឯង',
    ),
    WorkspaceChoiceOption(
      'freelancer',
      'Freelancer',
      labelKm: 'អ្នកធ្វើការឯករាជ្យ (Freelancer)',
    ),
    WorkspaceChoiceOption(
      'looking_for_work',
      'Looking for work',
      labelKm: 'កំពុងស្វែងរកការងារ',
    ),
    WorkspaceChoiceOption(
      'not_working',
      'Not currently working',
      labelKm: 'មិនទាន់ធ្វើការងារបច្ចុប្បន្ន',
    ),
  ];

  static const studyStatuses = [
    WorkspaceChoiceOption('student', 'Student', labelKm: 'និស្សិត / សិស្ស'),
    WorkspaceChoiceOption(
      'self_learning',
      'Self-learning',
      labelKm: 'ស្វ័យសិក្សា',
    ),
    WorkspaceChoiceOption(
      'graduated',
      'Graduated',
      labelKm: 'បានបញ្ចប់ការសិក្សា',
    ),
    WorkspaceChoiceOption(
      'not_studying',
      'Not currently studying',
      labelKm: 'មិនកំពុងសិក្សាបច្ចុប្បន្ន',
    ),
  ];

  static const educationLevels = [
    WorkspaceChoiceOption('high_school', 'High school', labelKm: 'វិទ្យាល័យ'),
    WorkspaceChoiceOption(
      'associate',
      'Associate',
      labelKm: 'បរិញ្ញាបត្ររង',
    ),
    WorkspaceChoiceOption('bachelor', 'Bachelor', labelKm: 'បរិញ្ញាបត្រ'),
    WorkspaceChoiceOption('master', 'Master', labelKm: 'អនុបណ្ឌិត'),
    WorkspaceChoiceOption('doctorate', 'Doctorate', labelKm: 'បណ្ឌិត'),
    WorkspaceChoiceOption(
      'professional',
      'Professional training',
      labelKm: 'វគ្គបណ្តុះបណ្តាលវិជ្ជាជីវៈ',
    ),
    WorkspaceChoiceOption('other', 'Other', labelKm: 'ផ្សេងៗ'),
  ];

  static const occupations = [
    WorkspaceChoiceOption('student', 'Student', labelKm: 'សិស្ស / និស្សិត'),
    WorkspaceChoiceOption(
      'software_it',
      'Software / IT',
      labelKm: 'សូហ្វវែរ / IT',
    ),
    WorkspaceChoiceOption('education', 'Education', labelKm: 'អប់រំ'),
    WorkspaceChoiceOption('business', 'Business', labelKm: 'អាជីវកម្ម'),
    WorkspaceChoiceOption(
      'design_creative',
      'Design / Creative',
      labelKm: 'រចនា / ច្នៃប្រឌិត',
    ),
    WorkspaceChoiceOption(
      'marketing_sales',
      'Marketing / Sales',
      labelKm: 'ទីផ្សារ / លក់',
    ),
    WorkspaceChoiceOption('finance', 'Finance', labelKm: 'ហិរញ្ញវត្ថុ'),
    WorkspaceChoiceOption('healthcare', 'Healthcare', labelKm: 'សុខាភិបាល'),
    WorkspaceChoiceOption('engineering', 'Engineering', labelKm: 'វិស្វកម្ម'),
    WorkspaceChoiceOption(
      'government_ngo',
      'Government / NGO',
      labelKm: 'រដ្ឋាភិបាល / អង្គការ NGO',
    ),
    WorkspaceChoiceOption('freelancer', 'Freelancer', labelKm: 'Freelancer'),
    WorkspaceChoiceOption('other', 'Other', labelKm: 'ផ្សេងៗ'),
  ];

  static const experienceLevels = [
    WorkspaceChoiceOption('beginner', 'Beginner', labelKm: 'កម្រិតដំបូង'),
    WorkspaceChoiceOption(
      'intermediate',
      'Intermediate',
      labelKm: 'កម្រិតមធ្យម',
    ),
    WorkspaceChoiceOption('advanced', 'Advanced', labelKm: 'កម្រិតខ្ពស់'),
  ];

  static const learningInterests = [
    WorkspaceChoiceOption(
      'technology',
      'Technology',
      labelKm: 'បច្ចេកវិទ្យា',
    ),
    WorkspaceChoiceOption('languages', 'Languages', labelKm: 'ភាសា'),
    WorkspaceChoiceOption('business', 'Business', labelKm: 'អាជីវកម្ម'),
    WorkspaceChoiceOption('design_creative', 'Design', labelKm: 'រចនា'),
    WorkspaceChoiceOption('finance', 'Finance', labelKm: 'ហិរញ្ញវត្ថុ'),
    WorkspaceChoiceOption(
      'marketing_sales',
      'Marketing',
      labelKm: 'ទីផ្សារ',
    ),
    WorkspaceChoiceOption(
      'leadership',
      'Leadership',
      labelKm: 'ភាពជាអ្នកដឹកនាំ',
    ),
    WorkspaceChoiceOption('health_wellness', 'Wellness', labelKm: 'សុខភាព'),
    WorkspaceChoiceOption(
      'academic',
      'Academic',
      labelKm: 'ការសិក្សាស្រាវជ្រាវ',
    ),
    WorkspaceChoiceOption('life_skills', 'Life skills', labelKm: 'ជំនាញជីវិត'),
    WorkspaceChoiceOption('other', 'Other', labelKm: 'ផ្សេងៗ'),
  ];

  static const assistanceAreas = [
    WorkspaceChoiceOption('learning', 'Learning', labelKm: 'ការសិក្សា'),
    WorkspaceChoiceOption('work', 'Work', labelKm: 'ការងារ'),
    WorkspaceChoiceOption('personal', 'Personal', labelKm: 'ផ្ទាល់ខ្លួន'),
    WorkspaceChoiceOption('career', 'Career', labelKm: 'អាជីព'),
    WorkspaceChoiceOption(
      'technical',
      'Technical help',
      labelKm: 'ជំនួយបច្ចេកទេស',
    ),
    WorkspaceChoiceOption(
      'writing_translation',
      'Writing & translation',
      labelKm: 'សរសេរ & បកប្រែ',
    ),
    WorkspaceChoiceOption('planning', 'Planning', labelKm: 'រៀបចំផែនការ'),
    WorkspaceChoiceOption(
      'creativity',
      'Creativity',
      labelKm: 'គំនិតច្នៃប្រឌិត',
    ),
  ];

  static const suggestedDevSkills = [
    'Laravel',
    'Flutter',
    'PostgreSQL',
    'REST API',
    'Git & CI/CD',
    'Docker',
    'Clean Architecture',
  ];

  static const suggestedInterests = [
    'AI & Tech',
    'Software Architecture',
    'Productivity',
    'Business',
    'UI/UX Design',
    'Languages',
    'Career Growth',
  ];

  static String? safeValue(List<WorkspaceChoiceOption> options, String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return options.any((option) => option.value == value) ? value : null;
  }

  static String? labelFor(
    List<WorkspaceChoiceOption> options,
    String? value, {
    bool khmer = false,
  }) {
    if (value == null || value.trim().isEmpty) return null;
    for (final option in options) {
      if (option.value == value) return option.displayLabel(khmer: khmer);
    }
    return value;
  }
}

class UserProfileData {
  const UserProfileData({
    this.headline,
    this.bio,
    this.city,
    this.country,
    this.profileSections = const [],
    this.workStatus,
    this.jobTitle,
    this.company,
    this.industry,
    this.studyStatus,
    this.educationLevel,
    this.institution,
    this.fieldOfStudy,
    this.skills = const [],
    this.interests = const [],
    this.website,
    this.avatarUrl,
    this.completionPercentage,
  });

  factory UserProfileData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserProfileData();
    return UserProfileData(
      headline: _cleanText(json['headline']),
      bio: _cleanText(json['bio']),
      city: _cleanText(json['city']),
      country: _cleanText(json['country']),
      profileSections: _stringList(json['profile_sections']),
      workStatus: _cleanText(json['work_status']),
      jobTitle: _cleanText(json['job_title']),
      company: _cleanText(json['company']),
      industry: _cleanText(json['industry']),
      studyStatus: _cleanText(json['study_status']),
      educationLevel: _cleanText(json['education_level']),
      institution: _cleanText(json['institution']),
      fieldOfStudy: _cleanText(json['field_of_study']),
      skills: _stringList(json['skills']),
      interests: _stringList(json['interests']),
      website: _cleanText(json['website']),
      avatarUrl: _cleanText(json['avatar_url']),
      completionPercentage: json['completion_percentage'] is num
          ? (json['completion_percentage'] as num).toInt()
          : null,
    );
  }

  final String? headline;
  final String? bio;
  final String? city;
  final String? country;
  final List<String> profileSections;
  final String? workStatus;
  final String? jobTitle;
  final String? company;
  final String? industry;
  final String? studyStatus;
  final String? educationLevel;
  final String? institution;
  final String? fieldOfStudy;
  final List<String> skills;
  final List<String> interests;
  final String? website;
  final String? avatarUrl;
  final int? completionPercentage;

  String? get locationLabel {
    final parts = [city, country]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? null : parts.join(', ');
  }

  bool get hasWorkInfo => [
    workStatus,
    jobTitle,
    company,
    industry,
  ].any((value) => value != null && value.isNotEmpty);

  bool get hasStudyInfo => [
    studyStatus,
    educationLevel,
    institution,
    fieldOfStudy,
  ].any((value) => value != null && value.isNotEmpty);

  bool get hasSkillsOrInterests =>
      skills.isNotEmpty || interests.isNotEmpty || (website?.isNotEmpty ?? false);

  bool get hasExtendedDetails =>
      headline != null ||
      bio != null ||
      locationLabel != null ||
      hasWorkInfo ||
      hasStudyInfo ||
      hasSkillsOrInterests;
}

class AiPreferenceData {
  const AiPreferenceData({
    required this.occupation,
    required this.experienceLevel,
    this.learningInterests = const [],
    this.assistanceAreas = const [],
    this.otherNeeds,
  });

  factory AiPreferenceData.fromJson(Map<String, dynamic> json) =>
      AiPreferenceData(
        occupation: _cleanText(json['occupation']) ?? 'other',
        experienceLevel: _cleanText(json['experience_level']) ?? 'beginner',
        learningInterests: _stringList(json['learning_interests']),
        assistanceAreas: _stringList(json['assistance_areas']),
        otherNeeds: _cleanText(json['other_needs']),
      );

  final String occupation;
  final String experienceLevel;
  final List<String> learningInterests;
  final List<String> assistanceAreas;
  final String? otherNeeds;
}

class UserPreferencesData {
  const UserPreferencesData({
    this.language = 'en',
    this.theme = 'system',
    this.dailyFocusTarget = 4,
  });

  factory UserPreferencesData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserPreferencesData();
    final lang = _cleanText(json['language']);
    final theme = _cleanText(json['theme']);
    return UserPreferencesData(
      language: lang == 'km' ? 'km' : 'en',
      theme: theme == 'light' || theme == 'dark' ? theme! : 'system',
      dailyFocusTarget: ((json['daily_focus_target'] as num?)?.toInt() ?? 4)
          .clamp(1, 24),
    );
  }

  final String language;
  final String theme;
  final int dailyFocusTarget;
}

class SyncedSummaryData {
  const SyncedSummaryData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalActiveDays = 0,
    this.activeDates = const [],
    this.dailyTarget = 4,
    this.todaySessions = 0,
    this.todayMinutes = 0,
    this.totalSessions = 0,
    this.totalMinutes = 0,
  });

  factory SyncedSummaryData.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SyncedSummaryData();
    final streak = json['streak'] is Map
        ? Map<String, dynamic>.from(json['streak'] as Map)
        : const <String, dynamic>{};
    final focus = json['focus'] is Map
        ? Map<String, dynamic>.from(json['focus'] as Map)
        : const <String, dynamic>{};
    return SyncedSummaryData(
      currentStreak: (streak['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (streak['longest_streak'] as num?)?.toInt() ?? 0,
      totalActiveDays: (streak['total_active_days'] as num?)?.toInt() ?? 0,
      activeDates: _stringList(streak['active_dates']),
      dailyTarget: ((focus['daily_target'] as num?)?.toInt() ?? 4).clamp(1, 24),
      todaySessions: (focus['today_sessions'] as num?)?.toInt() ?? 0,
      todayMinutes: (focus['today_minutes'] as num?)?.toInt() ?? 0,
      totalSessions: (focus['total_sessions'] as num?)?.toInt() ?? 0,
      totalMinutes: (focus['total_minutes'] as num?)?.toInt() ?? 0,
    );
  }

  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final List<String> activeDates;
  final int dailyTarget;
  final int todaySessions;
  final int todayMinutes;
  final int totalSessions;
  final int totalMinutes;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.onboardingCompleted = true,
    this.onboardingCompletedAt,
    this.profile = const UserProfileData(),
    this.aiPreference,
    this.preferences = const UserPreferencesData(),
    this.syncSummary = const SyncedSummaryData(),
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    onboardingCompleted: json.containsKey('onboarding_completed')
        ? json['onboarding_completed'] == true
        : true,
    onboardingCompletedAt: _cleanText(json['onboarding_completed_at']),
    profile: UserProfileData.fromJson(
      json['profile'] is Map<String, dynamic>
          ? json['profile'] as Map<String, dynamic>
          : json['profile'] is Map
          ? Map<String, dynamic>.from(json['profile'] as Map)
          : null,
    ),
    aiPreference: json['ai_preference'] is Map
        ? AiPreferenceData.fromJson(
            Map<String, dynamic>.from(json['ai_preference'] as Map),
          )
        : null,
    preferences: UserPreferencesData.fromJson(
      json['preferences'] is Map
          ? Map<String, dynamic>.from(json['preferences'] as Map)
          : null,
    ),
    syncSummary: SyncedSummaryData.fromJson(
      json['sync_summary'] is Map
          ? Map<String, dynamic>.from(json['sync_summary'] as Map)
          : null,
    ),
  );

  final int id;
  final String name;
  final String email;
  final bool onboardingCompleted;
  final String? onboardingCompletedAt;
  final UserProfileData profile;
  final AiPreferenceData? aiPreference;
  final UserPreferencesData preferences;
  final SyncedSummaryData syncSummary;
}

String? _cleanText(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value
      .map((item) => '$item'.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}
