class ReleaseRequest {
  final int? id;
  final String? remoteId;
  final String workspace;
  final String repoName;
  final String versionTag;
  final String title;
  final String description;
  final String submittedBy;
  final String status; // 'pending_qa', 'qa_passed', 'qa_rejected', 'approved', 'rejected'
  final String qaNotes;
  final String qaBy;
  final String approvedBy;
  final String createdAt;
  final String updatedAt;
  final bool isSynced;

  ReleaseRequest({
    this.id,
    this.remoteId,
    required this.workspace,
    required this.repoName,
    required this.versionTag,
    required this.title,
    required this.description,
    required this.submittedBy,
    this.status = 'pending_qa',
    this.qaNotes = '',
    this.qaBy = '',
    this.approvedBy = '',
    required this.createdAt,
    String? updatedAt,
    this.isSynced = false,
  }) : updatedAt = updatedAt ?? createdAt;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'workspace': workspace,
      'repo_name': repoName,
      'version_tag': versionTag,
      'title': title,
      'description': description,
      'submitted_by': submittedBy,
      'status': status,
      'qa_notes': qaNotes,
      'qa_by': qaBy,
      'approved_by': approvedBy,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      if (remoteId != null && remoteId!.isNotEmpty) 'id': remoteId,
      'workspace': workspace,
      'repo_name': repoName,
      'version_tag': versionTag,
      'title': title,
      'description': description,
      'submitted_by': submittedBy,
      'status': status,
      'qa_notes': qaNotes,
      'qa_by': qaBy,
      'approved_by': approvedBy,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory ReleaseRequest.fromMap(Map<String, dynamic> map) {
    final created = map['created_at'] as String? ?? DateTime.now().toIso8601String();
    return ReleaseRequest(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      workspace: map['workspace'] as String? ?? 'acme-platform',
      repoName: map['repo_name'] as String? ?? 'mobile-client',
      versionTag: map['version_tag'] as String? ?? 'v1.0.0',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      submittedBy: map['submitted_by'] as String? ?? 'Developer',
      status: map['status'] as String? ?? 'pending_qa',
      qaNotes: map['qa_notes'] as String? ?? '',
      qaBy: map['qa_by'] as String? ?? '',
      approvedBy: map['approved_by'] as String? ?? '',
      createdAt: created,
      updatedAt: map['updated_at'] as String? ?? created,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
    );
  }

  factory ReleaseRequest.fromSupabaseJson(Map<String, dynamic> json) {
    final created = json['created_at'] as String? ?? DateTime.now().toIso8601String();
    return ReleaseRequest(
      remoteId: json['id']?.toString(),
      workspace: json['workspace'] as String? ?? 'acme-platform',
      repoName: json['repo_name'] as String? ?? 'mobile-client',
      versionTag: json['version_tag'] as String? ?? 'v1.0.0',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      submittedBy: json['submitted_by'] as String? ?? 'Developer',
      status: json['status'] as String? ?? 'pending_qa',
      qaNotes: json['qa_notes'] as String? ?? '',
      qaBy: json['qa_by'] as String? ?? '',
      approvedBy: json['approved_by'] as String? ?? '',
      createdAt: created,
      updatedAt: json['updated_at'] as String? ?? created,
      isSynced: true,
    );
  }

  ReleaseRequest copyWith({
    int? id,
    String? remoteId,
    String? workspace,
    String? repoName,
    String? versionTag,
    String? title,
    String? description,
    String? submittedBy,
    String? status,
    String? qaNotes,
    String? qaBy,
    String? approvedBy,
    String? createdAt,
    String? updatedAt,
    bool? isSynced,
  }) {
    return ReleaseRequest(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      workspace: workspace ?? this.workspace,
      repoName: repoName ?? this.repoName,
      versionTag: versionTag ?? this.versionTag,
      title: title ?? this.title,
      description: description ?? this.description,
      submittedBy: submittedBy ?? this.submittedBy,
      status: status ?? this.status,
      qaNotes: qaNotes ?? this.qaNotes,
      qaBy: qaBy ?? this.qaBy,
      approvedBy: approvedBy ?? this.approvedBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
