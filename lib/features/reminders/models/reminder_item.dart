class ReminderItem {
  final int id;
  final String title;
  final String description;
  int hour;
  int minute;
  bool isEnabled;
  final String category;
  final String daysSummary;

  ReminderItem({
    required this.id,
    required this.title,
    required this.description,
    required this.hour,
    required this.minute,
    this.isEnabled = true,
    required this.category,
    this.daysSummary = 'Senin - Jumat',
  });

  String get formattedTime {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m WIB';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'hour': hour,
      'minute': minute,
      'is_enabled': isEnabled ? 1 : 0,
      'category': category,
      'days_summary': daysSummary,
    };
  }

  factory ReminderItem.fromMap(Map<String, dynamic> map) {
    return ReminderItem(
      id: map['id'] as int,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      hour: map['hour'] as int? ?? 9,
      minute: map['minute'] as int? ?? 0,
      isEnabled: (map['is_enabled'] as int? ?? 1) == 1,
      category: map['category'] as String? ?? 'Standup',
      daysSummary: map['days_summary'] as String? ?? 'Senin - Jumat',
    );
  }
}
