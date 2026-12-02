class TaskReminder {
  const TaskReminder({
    required this.taskId,
    required this.title,
    required this.endDate,
    this.read = false,
  });

  factory TaskReminder.fromJson(Map<String, dynamic> json) => TaskReminder(
    taskId: (json['task_id'] as num).toInt(),
    title: json['title'] as String,
    endDate: DateTime.parse(json['end_date'] as String),
    read: json['read'] == true,
  );

  final int taskId;
  final String title;
  final DateTime endDate;
  final bool read;

  TaskReminder markRead() =>
      TaskReminder(taskId: taskId, title: title, endDate: endDate, read: true);

  Map<String, dynamic> toJson() => {
    'task_id': taskId,
    'title': title,
    'end_date': endDate.toIso8601String(),
    'read': read,
  };
}
