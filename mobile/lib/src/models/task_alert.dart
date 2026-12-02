class TaskAlert {
  const TaskAlert({
    required this.notificationId,
    required this.event,
    required this.title,
    required this.message,
    this.taskId,
    this.priority,
    this.status,
    this.category,
    this.source,
    this.read = false,
    this.createdAt,
    this.timeAgo,
  });

  factory TaskAlert.fromJson(Map<String, dynamic> json) {
    final rawTaskId = json['task_id'];
    final parsedTaskId = rawTaskId is int
        ? rawTaskId
        : int.tryParse('${rawTaskId ?? ''}');
    final event = '${json['event'] ?? 'task_created'}';
    final rawMessage = json['message'] as String?;

    return TaskAlert(
      notificationId: '${json['notification_id'] ?? json['id'] ?? ''}',
      event: event,
      taskId: parsedTaskId,
      title: '${json['title'] ?? 'Task alert'}',
      message: rawMessage != null && rawMessage.trim().isNotEmpty
          ? rawMessage
          : _defaultMessageForEvent(event),
      priority: json['priority'] as String?,
      status: json['status'] as String?,
      category: json['category'] as String?,
      source: json['source'] as String?,
      read: json['read'] == true,
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'),
      timeAgo: json['time_ago'] as String?,
    );
  }

  final String notificationId;
  final String event;
  final int? taskId;
  final String title;
  final String message;
  final String? priority;
  final String? status;
  final String? category;
  final String? source;
  final bool read;
  final DateTime? createdAt;
  final String? timeAgo;

  Map<String, dynamic> toJson() => {
    'notification_id': notificationId,
    'event': event,
    'title': title,
    'message': message,
    'task_id': taskId,
    'priority': priority,
    'status': status,
    'category': category,
    'source': source,
    'read': read,
    'created_at': createdAt?.toIso8601String(),
  };

  TaskAlert copyWith({bool? read}) => TaskAlert(
    notificationId: notificationId,
    event: event,
    taskId: taskId,
    title: title,
    message: message,
    priority: priority,
    status: status,
    category: category,
    source: source,
    read: read ?? this.read,
    createdAt: createdAt,
    timeAgo: timeAgo,
  );

  static String _defaultMessageForEvent(String event) => switch (event) {
    'ai_task_created' => 'Created by Nova AI',
    'task_completed' => 'Marked as completed',
    'task_updated' => 'Task details updated',
    'task_reminder' => 'Upcoming deadline reminder',
    'test_alert' => 'Real-time alert test',
    _ => 'New task created',
  };
}
