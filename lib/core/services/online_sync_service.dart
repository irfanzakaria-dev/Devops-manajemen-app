import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/supabase_config.dart';
import '../database/db_helper.dart';
import '../../features/auth/models/user_session.dart';
import '../../features/work_notes/models/work_note.dart';
import '../../features/releases/models/release_request.dart';
import 'github_service.dart';

class TeamMember {
  final String username;
  final String displayName;
  final String avatarUrl;
  final String role;
  final String workspace;
  final String lastActive;

  TeamMember({
    required this.username,
    required this.displayName,
    required this.avatarUrl,
    required this.role,
    required this.workspace,
    required this.lastActive,
  });

  factory TeamMember.fromSupabaseJson(Map<String, dynamic> json) {
    return TeamMember(
      username: (json['username'] ?? '').toString(),
      displayName: (json['display_name'] ?? json['username'] ?? '').toString(),
      avatarUrl: (json['avatar_url'] ?? '').toString(),
      role: (json['role'] ?? 'developer').toString(),
      workspace: (json['workspace'] ?? '').toString(),
      lastActive: (json['last_active'] ?? '').toString(),
    );
  }
}

class SupabaseTestResult {
  final bool success;
  final String message;

  SupabaseTestResult({required this.success, required this.message});
}

class OnlineSyncService extends ChangeNotifier {
  static final OnlineSyncService instance = OnlineSyncService._internal();
  OnlineSyncService._internal();

  bool _isSyncing = false;
  bool _isOnline = true;
  DateTime? _lastSyncTime;
  String _lastSyncMessage = 'Belum pernah sinkronisasi online';
  int _syncedItemCount = 0;
  List<GitHubCommitItem> _recentCommits = [];
  List<TeamMember> _teamMembers = [];

  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  bool get isBackendConfigured => SupabaseConfig.instance.isConfigured;
  DateTime? get lastSyncTime => _lastSyncTime;
  String get lastSyncMessage => _lastSyncMessage;
  int get syncedItemCount => _syncedItemCount;
  List<GitHubCommitItem> get recentCommits => _recentCommits;
  List<TeamMember> get teamMembers => _teamMembers;

  String get lastSyncTimeFormatted {
    if (_lastSyncTime == null) return 'Belum sinkron';
    final now = DateTime.now();
    final diff = now.difference(_lastSyncTime!);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${_lastSyncTime!.day}/${_lastSyncTime!.month} ${_lastSyncTime!.hour}:${_lastSyncTime!.minute.toString().padLeft(2, '0')}';
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTime = prefs.getString('last_sync_timestamp');
    if (savedTime != null) {
      _lastSyncTime = DateTime.tryParse(savedTime);
    }
    _lastSyncMessage = prefs.getString('last_sync_message') ??
        (SupabaseConfig.instance.isConfigured
            ? 'Siap sinkronisasi ke Supabase Cloud'
            : 'Supabase belum dikonfigurasi (atur di Pengaturan)');
    _syncedItemCount = prefs.getInt('synced_item_count') ?? 0;

    fetchLiveGitHubCommits();
  }

  Future<SupabaseTestResult> testSupabaseConnection({
    required String url,
    required String anonKey,
  }) async {
    var cleanUrl = url.trim();
    if (cleanUrl.endsWith('/')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }
    final cleanKey = anonKey.trim();

    if (!cleanUrl.startsWith('https://') || cleanKey.length < 20) {
      return SupabaseTestResult(
        success: false,
        message: 'Format URL (https://...) atau Anon Key tidak valid.',
      );
    }

    try {
      final uri = Uri.parse('$cleanUrl/rest/v1/work_notes?select=id&limit=1');
      final response = await http.get(
        uri,
        headers: {
          'apikey': cleanKey,
          'Authorization': 'Bearer $cleanKey',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return SupabaseTestResult(
          success: true,
          message: 'Terhubung ke Supabase PostgreSQL dan tabel work_notes siap!',
        );
      } else if (response.statusCode == 404 || response.body.contains('does not exist')) {
        return SupabaseTestResult(
          success: false,
          message: 'Proyek Supabase aktif, tetapi tabel belum dibuat. Jalankan file supabase/schema.sql di SQL Editor Supabase.',
        );
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        return SupabaseTestResult(
          success: false,
          message: 'Anon Key ditolak oleh Supabase (HTTP ${response.statusCode}).',
        );
      } else {
        return SupabaseTestResult(
          success: false,
          message: 'Respons server HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } on SocketException {
      return SupabaseTestResult(
        success: false,
        message: 'Tidak ada koneksi internet atau URL Supabase tidak dapat dijangkau.',
      );
    } catch (e) {
      return SupabaseTestResult(
        success: false,
        message: 'Gagal menguji koneksi: $e',
      );
    }
  }

  Future<void> syncUserProfile() async {
    final cfg = SupabaseConfig.instance;
    final session = UserSession.instance;
    if (!cfg.isConfigured || !session.isAuthenticated) return;

    try {
      final uri = cfg.restUri('team_members', {'on_conflict': 'username,workspace'});
      await http
          .post(
            uri,
            headers: cfg.headers(mergeDuplicates: true),
            body: jsonEncode({
              'username': session.username,
              'display_name': session.displayName,
              'avatar_url': session.avatarUrl,
              'role': session.role.name,
              'workspace': session.workspace,
              'selected_repos': session.selectedRepos,
              'last_active': DateTime.now().toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Abaikan jika offline saat update kehadiran
    }
  }

  /// Sinkronisasi 2 Arah penuh (SQLite Lokal <-> Supabase PostgreSQL + GitHub API)
  Future<bool> syncAll() async {
    if (_isSyncing) return false;
    _isSyncing = true;
    notifyListeners();

    final cfg = SupabaseConfig.instance;
    final session = UserSession.instance;
    final workspace = session.workspace;

    try {
      // Selalu tarik komit terbaru dari GitHub
      await fetchLiveGitHubCommits();

      if (!cfg.isConfigured) {
        _lastSyncMessage =
            'GitHub OK · Atur URL & Key Supabase di Pengaturan agar sinkron antar-HP';
        _isSyncing = false;
        notifyListeners();
        return false;
      }

      // 1. Upsert profil & role user saat ini ke Supabase team_members
      await syncUserProfile();

      // 2. Push & Pull Work Notes (Catatan Kerja)
      final pushedNotes = await _pushWorkNotes(cfg, workspace);
      final pulledNotes = await _pullWorkNotes(cfg, workspace);

      // 3. Push & Pull Release Requests (Estafet Rilis Dev -> QA -> Lead)
      final pushedReleases = await _pushReleases(cfg, workspace);
      final pulledReleases = await _pullReleases(cfg, workspace);

      // 4. Tarik daftar anggota tim aktif di workspace yang sama
      await _pullTeamMembers(cfg, workspace);

      _isOnline = true;
      _lastSyncTime = DateTime.now();
      _syncedItemCount = pulledNotes + pulledReleases;
      _lastSyncMessage =
          'Sync 2 arah sukses · ↑${pushedNotes + pushedReleases} kirim, ↓${pulledNotes + pulledReleases} tarik';

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_timestamp', _lastSyncTime!.toIso8601String());
      await prefs.setString('last_sync_message', _lastSyncMessage);
      await prefs.setInt('synced_item_count', _syncedItemCount);

      _isSyncing = false;
      notifyListeners();
      return true;
    } on SocketException {
      _isOnline = false;
      _lastSyncMessage = 'Offline: Perubahan disimpan di SQLite lokal';
      _isSyncing = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isOnline = false;
      _lastSyncMessage = 'Gagal sinkron ke Supabase: $e';
      _isSyncing = false;
      notifyListeners();
      return false;
    }
  }

  /// Alias untuk kompatibilitas panggilan sebelumnya
  Future<bool> syncLocalTasksToCloud() => syncAll();

  Future<int> _pushWorkNotes(SupabaseConfig cfg, String workspace) async {
    final unsynced = await DatabaseHelper.instance.getUnsyncedNotes(workspace: workspace);
    int count = 0;

    for (final note in unsynced) {
      if (note.remoteId == null || note.remoteId!.isEmpty) {
        if (note.isDeleted) {
          if (note.id != null) {
            await DatabaseHelper.instance.markNoteSynced(note.id!, '');
          }
          continue;
        }
        final res = await http
            .post(
              cfg.restUri('work_notes'),
              headers: cfg.headers(returnRepresentation: true),
              body: jsonEncode(note.toSupabaseJson()),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200 || res.statusCode == 201) {
          final rows = jsonDecode(res.body) as List<dynamic>;
          if (rows.isNotEmpty && note.id != null) {
            final remoteId = (rows.first as Map<String, dynamic>)['id'].toString();
            await DatabaseHelper.instance.markNoteSynced(note.id!, remoteId);
            count++;
          }
        }
      } else {
        final res = await http
            .patch(
              cfg.restUri('work_notes', {'id': 'eq.${note.remoteId}'}),
              headers: cfg.headers(returnRepresentation: true),
              body: jsonEncode(note.toSupabaseJson()),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200 || res.statusCode == 204) {
          if (note.id != null) {
            await DatabaseHelper.instance.markNoteSynced(note.id!, note.remoteId!);
            count++;
          }
        }
      }
    }
    return count;
  }

  Future<int> _pullWorkNotes(SupabaseConfig cfg, String workspace) async {
    final res = await http
        .get(
          cfg.restUri('work_notes', {
            'workspace': 'eq.$workspace',
            'order': 'updated_at.desc',
          }),
          headers: cfg.headers(),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode} saat mengambil work_notes');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    for (final item in list) {
      final remoteNote = WorkNote.fromSupabaseJson(item as Map<String, dynamic>);
      await DatabaseHelper.instance.upsertWorkNoteFromRemote(remoteNote);
    }
    return list.length;
  }

  Future<int> _pushReleases(SupabaseConfig cfg, String workspace) async {
    final unsynced = await DatabaseHelper.instance.getUnsyncedReleases(workspace: workspace);
    int count = 0;

    for (final release in unsynced) {
      if (release.remoteId == null || release.remoteId!.isEmpty) {
        final res = await http
            .post(
              cfg.restUri('release_requests'),
              headers: cfg.headers(returnRepresentation: true),
              body: jsonEncode(release.toSupabaseJson()),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200 || res.statusCode == 201) {
          final rows = jsonDecode(res.body) as List<dynamic>;
          if (rows.isNotEmpty && release.id != null) {
            final remoteId = (rows.first as Map<String, dynamic>)['id'].toString();
            await DatabaseHelper.instance.markReleaseSynced(release.id!, remoteId);
            count++;
          }
        }
      } else {
        final res = await http
            .patch(
              cfg.restUri('release_requests', {'id': 'eq.${release.remoteId}'}),
              headers: cfg.headers(returnRepresentation: true),
              body: jsonEncode(release.toSupabaseJson()),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200 || res.statusCode == 204) {
          if (release.id != null) {
            await DatabaseHelper.instance.markReleaseSynced(release.id!, release.remoteId!);
            count++;
          }
        }
      }
    }
    return count;
  }

  Future<int> _pullReleases(SupabaseConfig cfg, String workspace) async {
    final res = await http
        .get(
          cfg.restUri('release_requests', {
            'workspace': 'eq.$workspace',
            'order': 'updated_at.desc',
          }),
          headers: cfg.headers(),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode} saat mengambil release_requests');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    for (final item in list) {
      final remoteRelease = ReleaseRequest.fromSupabaseJson(item as Map<String, dynamic>);
      await DatabaseHelper.instance.upsertReleaseFromRemote(remoteRelease);
    }
    return list.length;
  }

  Future<void> _pullTeamMembers(SupabaseConfig cfg, String workspace) async {
    final res = await http
        .get(
          cfg.restUri('team_members', {
            'workspace': 'eq.$workspace',
            'order': 'last_active.desc',
          }),
          headers: cfg.headers(),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List<dynamic>;
      _teamMembers = list
          .map((item) => TeamMember.fromSupabaseJson(item as Map<String, dynamic>))
          .toList();
    }
  }

  Future<void> fetchLiveGitHubCommits() async {
    final session = UserSession.instance;
    String owner = 'irfanzakaria-dev';
    String repo = 'Devops-manajemen-app';

    if (session.hasGithubToken && session.selectedRepos.isNotEmpty) {
      owner = session.workspace;
      repo = session.selectedRepos.first;
    }

    var commits = await GitHubService.instance.fetchCommits(
      owner: owner,
      repo: repo,
      token: session.hasGithubToken ? session.githubToken : null,
    );

    // Jika repo pilihan user kosong / tidak punya akses, fallback ke repo proyek ini sebagai referensi
    if (commits.isEmpty && (owner != 'irfanzakaria-dev' || repo != 'Devops-manajemen-app')) {
      commits = await GitHubService.instance.fetchCommits(
        owner: 'irfanzakaria-dev',
        repo: 'Devops-manajemen-app',
        token: session.hasGithubToken ? session.githubToken : null,
      );
    }

    if (commits.isNotEmpty) {
      _recentCommits = commits;
      _isOnline = true;
      notifyListeners();
    }
  }
}
