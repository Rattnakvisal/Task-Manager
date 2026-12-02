class WorkspaceChoiceOption {
  const WorkspaceChoiceOption(this.value, this.label, {this.subtitle});

  final String value;
  final String label;
  final String? subtitle;
}

class WorkspaceProfileOptions {
  WorkspaceProfileOptions._();

  static const profileSections = [
    WorkspaceChoiceOption(
      'work',
      'Work',
      subtitle: 'Career, company, and professional goals',
    ),
    WorkspaceChoiceOption(
      'study',
      'Study',
      subtitle: 'Education, courses, and learning goals',
    ),
    WorkspaceChoiceOption(
      'other',
      'Personal growth',
      subtitle: 'Skills, interests, and portfolio',
    ),
  ];

  static const workStatuses = [
    WorkspaceChoiceOption('employed', 'Employed'),
    WorkspaceChoiceOption('self_employed', 'Self-employed'),
    WorkspaceChoiceOption('freelancer', 'Freelancer'),
    WorkspaceChoiceOption('looking_for_work', 'Looking for work'),
    WorkspaceChoiceOption('not_working', 'Not currently working'),
  ];

  static const studyStatuses = [
    WorkspaceChoiceOption('student', 'Student'),
    WorkspaceChoiceOption('self_learning', 'Self-learning'),
    WorkspaceChoiceOption('graduated', 'Graduated'),
    WorkspaceChoiceOption('not_studying', 'Not currently studying'),
  ];

  static const educationLevels = [
    WorkspaceChoiceOption('high_school', 'High school'),
    WorkspaceChoiceOption('associate', 'Associate'),
    WorkspaceChoiceOption('bachelor', 'Bachelor'),
    WorkspaceChoiceOption('master', 'Master'),
    WorkspaceChoiceOption('doctorate', 'Doctorate'),
    WorkspaceChoiceOption('professional', 'Professional training'),
    WorkspaceChoiceOption('other', 'Other'),
  ];

  static const occupations = [
    WorkspaceChoiceOption('student', 'Student'),
    WorkspaceChoiceOption('software_it', 'Software / IT'),
    WorkspaceChoiceOption('education', 'Education'),
    WorkspaceChoiceOption('business', 'Business'),
    WorkspaceChoiceOption('design_creative', 'Design / Creative'),
    WorkspaceChoiceOption('marketing_sales', 'Marketing / Sales'),
    WorkspaceChoiceOption('finance', 'Finance'),
    WorkspaceChoiceOption('healthcare', 'Healthcare'),
    WorkspaceChoiceOption('engineering', 'Engineering'),
    WorkspaceChoiceOption('government_ngo', 'Government / NGO'),
    WorkspaceChoiceOption('freelancer', 'Freelancer'),
    WorkspaceChoiceOption('other', 'Other'),
  ];

  static const experienceLevels = [
    WorkspaceChoiceOption('beginner', 'Beginner'),
    WorkspaceChoiceOption('intermediate', 'Intermediate'),
    WorkspaceChoiceOption('advanced', 'Advanced'),
  ];

  static const learningInterests = [
    WorkspaceChoiceOption('technology', 'Technology'),
    WorkspaceChoiceOption('languages', 'Languages'),
    WorkspaceChoiceOption('business', 'Business'),
    WorkspaceChoiceOption('design_creative', 'Design'),
    WorkspaceChoiceOption('finance', 'Finance'),
    WorkspaceChoiceOption('marketing_sales', 'Marketing'),
    WorkspaceChoiceOption('leadership', 'Leadership'),
    WorkspaceChoiceOption('health_wellness', 'Wellness'),
    WorkspaceChoiceOption('academic', 'Academic'),
    WorkspaceChoiceOption('life_skills', 'Life skills'),
    WorkspaceChoiceOption('other', 'Other'),
  ];

  static const assistanceAreas = [
    WorkspaceChoiceOption('learning', 'Learning'),
    WorkspaceChoiceOption('work', 'Work'),
    WorkspaceChoiceOption('personal', 'Personal'),
    WorkspaceChoiceOption('career', 'Career'),
    WorkspaceChoiceOption('technical', 'Technical help'),
    WorkspaceChoiceOption('writing_translation', 'Writing & translation'),
    WorkspaceChoiceOption('planning', 'Planning'),
    WorkspaceChoiceOption('creativity', 'Creativity'),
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

  static String? labelFor(List<WorkspaceChoiceOption> options, String? value) {
    if (value == null || value.trim().isEmpty) return null;
    for (final option in options) {
      if (option.value == value) return option.label;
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

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.onboardingCompleted = true,
    this.onboardingCompletedAt,
    this.profile = const UserProfileData(),
    this.aiPreference,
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
  );

  final int id;
  final String name;
  final String email;
  final bool onboardingCompleted;
  final String? onboardingCompletedAt;
  final UserProfileData profile;
  final AiPreferenceData? aiPreference;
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
