class AiChatEntry {
  const AiChatEntry({
    this.id,
    required this.role,
    required this.message,
    this.actionType,
    this.actionData,
    this.time,
  });

  factory AiChatEntry.fromJson(Map<String, dynamic> json) => AiChatEntry(
    id: (json['id'] as num?)?.toInt(),
    role: json['role'] as String? ?? 'assistant',
    message: json['message'] as String? ?? '',
    actionType: json['action_type'] as String?,
    actionData: json['action_data'] is Map
        ? Map<String, dynamic>.from(json['action_data'] as Map)
        : null,
    time: json['time'] as String?,
  );

  final int? id;
  final String role;
  final String message;
  final String? actionType;
  final Map<String, dynamic>? actionData;
  final String? time;

  bool get isUser => role == 'user';
  bool get isDraft => actionType == 'task_draft' && actionData != null;
  bool get isCreated => actionType == 'task_created' && actionData != null;

  AiChatEntry copyWith({
    int? id,
    String? role,
    String? message,
    String? actionType,
    Map<String, dynamic>? actionData,
    String? time,
  }) => AiChatEntry(
    id: id ?? this.id,
    role: role ?? this.role,
    message: message ?? this.message,
    actionType: actionType ?? this.actionType,
    actionData: actionData ?? this.actionData,
    time: time ?? this.time,
  );
}

class AiStandupData {
  const AiStandupData({
    required this.headline,
    required this.summary,
    required this.focusAdvice,
    this.overdueCount = 0,
    this.dueTodayCount = 0,
    this.highPriorityCount = 0,
    this.completionRate = 0,
    this.focusTaskTitle,
    this.focusTaskId,
  });

  factory AiStandupData.fromJson(Map<String, dynamic> json) {
    final focusTask = json['focus_task'] is Map
        ? Map<String, dynamic>.from(json['focus_task'] as Map)
        : null;

    return AiStandupData(
      headline: json['headline'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      focusAdvice: json['action_recommendation'] as String? ??
          json['focus_advice'] as String? ??
          json['summary'] as String? ??
          '',
      overdueCount: (json['overdue_count'] as num?)?.toInt() ?? 0,
      dueTodayCount: (json['due_today_count'] as num?)?.toInt() ?? 0,
      highPriorityCount: (json['urgent_count'] as num?)?.toInt() ?? 0,
      completionRate: (json['completion_rate'] as num?)?.toInt() ?? 0,
      focusTaskTitle: focusTask?['title'] as String?,
      focusTaskId: (focusTask?['id'] as num?)?.toInt(),
    );
  }

  final String headline;
  final String summary;
  final String focusAdvice;
  final int overdueCount;
  final int dueTodayCount;
  final int highPriorityCount;
  final int completionRate;
  final String? focusTaskTitle;
  final int? focusTaskId;
}

class AiAnalysisData {
  const AiAnalysisData({
    required this.title,
    required this.description,
    this.suggestedCategory,
    this.suggestedPriority,
    this.planType = 'auto',
    this.outcome,
    this.summary,
    this.estimatedMinutes,
    this.subtasks = const [],
    this.suggestedTags = const [],
    this.source = 'smart_heuristic',
  });

  factory AiAnalysisData.fromJson(Map<String, dynamic> json) => AiAnalysisData(
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    suggestedCategory: json['suggested_category'] as String?,
    suggestedPriority: json['suggested_priority'] as String?,
    planType: json['plan_type'] as String? ?? 'auto',
    outcome: json['outcome'] as String?,
    summary: json['summary'] as String?,
    estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt(),
    subtasks: (json['subtasks'] as List? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(),
    suggestedTags: (json['suggested_tags'] as List? ?? [])
        .map((tag) => '$tag')
        .where((tag) => tag.trim().isNotEmpty)
        .toList(),
    source: json['source'] as String? ?? 'smart_heuristic',
  );

  final String title;
  final String description;
  final String? suggestedCategory;
  final String? suggestedPriority;
  final String planType;
  final String? outcome;
  final String? summary;
  final int? estimatedMinutes;
  final List<Map<String, dynamic>> subtasks;
  final List<String> suggestedTags;
  final String source;
}
