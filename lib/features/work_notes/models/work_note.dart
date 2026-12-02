class WorkNote {
  final int? id;
  final String? remoteId;
  final String workspace;
  final String title;
  final String description;
  final String category;
  final String assignedRole; // 'lead', 'developer', 'qa'
  final String authorName;
  final String status; // 'todo', 'in_progress', 'ready_for_qa', 'done'
  final String priority; // 'Rendah', 'Sedang', 'Tinggi', 'Kritis'
  final String gitBranch;
  final String createdAt;
  final String updatedAt;
  final bool isSynced;
  final bool isDeleted;

  WorkNote({
    this.id,
    this.remoteId,
    this.workspace = 'acme-platform',
    required this.title,
    required this.description,
    required this.category,
    required this.assignedRole,
    required this.authorName,
    required this.status,
    required this.priority,
    required this.gitBranch,
    required this.createdAt,
    String? updatedAt,
    this.isSynced = false,
    this.isDeleted = false,
  }) : updatedAt = updatedAt ?? createdAt;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'workspace': workspace,
      'title': title,
      'description': description,
      'category': category,
      'assigned_role': assignedRole,
      'author_name': authorName,
      'status': status,
      'priority': priority,
      'git_branch': gitBranch,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_synced': isSynced ? 1 : 0,
      'is_deleted': isDeleted ? 1 : 0,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      if (remoteId != null && remoteId!.isNotEmpty) 'id': remoteId,
      'workspace': workspace,
      'title': title,
      'description': description,
      'category': category,
      'assigned_role': assignedRole,
      'author_name': authorName,
      'status': status,
      'priority': priority,
      'git_branch': gitBranch,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_deleted': isDeleted,
    };
  }

  factory WorkNote.fromMap(Map<String, dynamic> map) {
    final created = map['created_at'] as String? ?? DateTime.now().toIso8601String();
    return WorkNote(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      workspace: map['workspace'] as String? ?? 'acme-platform',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? 'Fitur Baru',
      assignedRole: map['assigned_role'] as String? ?? 'developer',
      authorName: map['author_name'] as String? ?? 'Tim IT',
      status: map['status'] as String? ?? 'todo',
      priority: map['priority'] as String? ?? 'Sedang',
      gitBranch: map['git_branch'] as String? ?? 'main',
      createdAt: created,
      updatedAt: map['updated_at'] as String? ?? created,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
    );
  }

  factory WorkNote.fromSupabaseJson(Map<String, dynamic> json) {
    final created = json['created_at'] as String? ?? DateTime.now().toIso8601String();
    return WorkNote(
      remoteId: json['id']?.toString(),
      workspace: json['workspace'] as String? ?? 'acme-platform',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Fitur Baru',
      assignedRole: json['assigned_role'] as String? ?? 'developer',
      authorName: json['author_name'] as String? ?? 'Tim IT',
      status: json['status'] as String? ?? 'todo',
      priority: json['priority'] as String? ?? 'Sedang',
      gitBranch: json['git_branch'] as String? ?? 'main',
      createdAt: created,
      updatedAt: json['updated_at'] as String? ?? created,
      isSynced: true,
      isDeleted: json['is_deleted'] == true,
    );
  }

  WorkNote copyWith({
    int? id,
    String? remoteId,
    String? workspace,
    String? title,
    String? description,
    String? category,
    String? assignedRole,
    String? authorName,
    String? status,
    String? priority,
    String? gitBranch,
    String? createdAt,
    String? updatedAt,
    bool? isSynced,
    bool? isDeleted,
  }) {
    return WorkNote(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      workspace: workspace ?? this.workspace,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      assignedRole: assignedRole ?? this.assignedRole,
      authorName: authorName ?? this.authorName,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      gitBranch: gitBranch ?? this.gitBranch,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
