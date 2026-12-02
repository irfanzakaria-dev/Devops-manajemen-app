import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' as sqf;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../features/work_notes/models/work_note.dart';
import '../../features/releases/models/release_request.dart';
import '../../features/reminders/models/reminder_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static sqf.Database? _database;
  static Future<sqf.Database>? _initFuture;
  static Future<void>? _webSeedFuture;

  static const String _webNotesKey = 'web_cache_work_notes_v2';
  static const String _webReleasesKey = 'web_cache_releases_v2';
  static const String _webRemindersKey = 'web_cache_reminders_v2';
  static const String _webSeededKey = 'web_cache_seeded_v2';

  DatabaseHelper._internal();

  Future<sqf.Database> get database {
    if (_database != null) return Future.value(_database!);
    _initFuture ??= _initDatabase().then((db) {
      _database = db;
      return db;
    }).whenComplete(() => _initFuture = null);
    return _initFuture!;
  }

  Future<sqf.Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      sqf.databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await sqf.getDatabasesPath();
    final path = join(dbPath, 'devops_management.db');

    return await sqf.openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(sqf.Database db, int version) async {
    await db.execute('''
      CREATE TABLE work_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id TEXT,
        workspace TEXT NOT NULL DEFAULT 'acme-platform',
        title TEXT NOT NULL,
        description TEXT,
        category TEXT,
        assigned_role TEXT,
        author_name TEXT,
        status TEXT,
        priority TEXT,
        git_branch TEXT,
        created_at TEXT,
        updated_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await _createReleaseAndReminderTables(db);
    await _seedInitialData(db);
  }

  Future<void> _onUpgrade(sqf.Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _addColumnIfMissing(db, 'work_notes', 'remote_id TEXT');
      await _addColumnIfMissing(db, 'work_notes', "workspace TEXT NOT NULL DEFAULT 'acme-platform'");
      await _addColumnIfMissing(db, 'work_notes', 'updated_at TEXT');
      await _addColumnIfMissing(db, 'work_notes', 'is_synced INTEGER NOT NULL DEFAULT 0');
      await _addColumnIfMissing(db, 'work_notes', 'is_deleted INTEGER NOT NULL DEFAULT 0');
      await db.execute("UPDATE work_notes SET updated_at = created_at WHERE updated_at IS NULL");

      await _createReleaseAndReminderTables(db);
      await _seedDefaultReleasesAndRemindersIfEmpty(db);
    }
  }

  Future<void> _addColumnIfMissing(sqf.Database db, String table, String columnDef) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {
      // Kolom sudah ada
    }
  }

  Future<void> _createReleaseAndReminderTables(sqf.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS release_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id TEXT,
        workspace TEXT NOT NULL DEFAULT 'acme-platform',
        repo_name TEXT NOT NULL,
        version_tag TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        submitted_by TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending_qa',
        qa_notes TEXT DEFAULT '',
        qa_by TEXT DEFAULT '',
        approved_by TEXT DEFAULT '',
        created_at TEXT,
        updated_at TEXT,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reminders (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 1,
        category TEXT NOT NULL DEFAULT 'Standup',
        days_summary TEXT NOT NULL DEFAULT 'Senin - Jumat'
      )
    ''');
  }

  List<WorkNote> _defaultSampleNotes({String workspace = 'acme-platform'}) {
    final now = DateTime.now();
    return [
      WorkNote(
        workspace: workspace,
        title: 'Membuat Form Login & Validasi Token GitHub',
        description: 'Autentikasi berbasis GitHub Personal Access Token dan pemilihan peran tim IT.',
        category: 'Fitur Baru',
        assignedRole: 'developer',
        authorName: 'Sarah Chen (Developer)',
        status: 'done',
        priority: 'Tinggi',
        gitBranch: 'feature/auth-login',
        createdAt: now.subtract(const Duration(hours: 3)).toIso8601String(),
      ),
      WorkNote(
        workspace: workspace,
        title: 'Integrasi Database SQLite Lokal (Offline-First)',
        description: 'Menyimpan catatan kerja dan aktivitas tim langsung di memori perangkat.',
        category: 'DevOps & Server',
        assignedRole: 'developer',
        authorName: 'Sarah Chen (Developer)',
        status: 'in_progress',
        priority: 'Kritis',
        gitBranch: 'feature/sqlite-local-db',
        createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
      ),
      WorkNote(
        workspace: workspace,
        title: 'Uji Coba Pengujian Fitur Offline & Online Sync',
        description: 'Pastikan data tetap aman saat offline dan tersinkron saat terhubung Supabase.',
        category: 'Pengujian',
        assignedRole: 'qa',
        authorName: 'Raka Pratama (QA)',
        status: 'ready_for_qa',
        priority: 'Tinggi',
        gitBranch: 'test/offline-verification',
        createdAt: now.subtract(const Duration(minutes: 30)).toIso8601String(),
      ),
      WorkNote(
        workspace: workspace,
        title: 'Persetujuan Rilis Aplikasi Versi v1.2.0',
        description: 'Meninjau checklist pengujian dari QA sebelum aplikasi dirilis ke produksi.',
        category: 'DevOps & Server',
        assignedRole: 'lead',
        authorName: 'Alex Morgan (Lead)',
        status: 'todo',
        priority: 'Sedang',
        gitBranch: 'release/v1.2.0',
        createdAt: now.toIso8601String(),
      ),
    ];
  }

  List<ReleaseRequest> _defaultSampleReleases({String workspace = 'acme-platform'}) {
    final now = DateTime.now().toIso8601String();
    return [
      ReleaseRequest(
        workspace: workspace,
        repoName: 'devops-api',
        versionTag: 'v1.2.0',
        title: 'Rilis Sinkronisasi Cloud & Auth GitHub',
        description: 'Integrasi backend Supabase + validasi token GitHub + mode gelap/terang.',
        submittedBy: 'Sarah Chen (Developer)',
        status: 'qa_passed',
        qaBy: 'Raka Pratama (QA)',
        qaNotes: 'Semua pengujian autentikasi, SQLite, dan notifikasi berjalan normal.',
        createdAt: now,
      ),
      ReleaseRequest(
        workspace: workspace,
        repoName: 'mobile-client',
        versionTag: 'v1.2.1-rc1',
        title: 'Perbaikan Background Task WorkManager',
        description: 'Menambahkan sinkronisasi berkala di latar belakang.',
        submittedBy: 'Sarah Chen (Developer)',
        status: 'pending_qa',
        createdAt: now,
      ),
    ];
  }

  List<ReminderItem> _defaultSampleReminders() {
    return [
      ReminderItem(
        id: 101,
        title: 'Daily Standup Meeting Tim IT',
        description: 'Sinkronisasi progres harian antar Developer, QA, dan Lead.',
        hour: 9,
        minute: 0,
        isEnabled: true,
        category: 'Standup',
        daysSummary: 'Senin - Jumat',
      ),
      ReminderItem(
        id: 102,
        title: 'Jadwal Pengujian & Verifikasi QA',
        description: 'Memeriksa build staging dan menandatangani sign-off rilis.',
        hour: 15,
        minute: 30,
        isEnabled: true,
        category: 'Pengujian QA',
        daysSummary: 'Senin - Jumat',
      ),
      ReminderItem(
        id: 103,
        title: 'Pengingat Isi Catatan Kerja Harian',
        description: 'Perbarui tugas koding hari ini ke dalam database SQLite.',
        hour: 17,
        minute: 0,
        isEnabled: true,
        category: 'Catatan Kerja',
        daysSummary: 'Senin - Jumat',
      ),
    ];
  }

  Future<void> _seedInitialData(sqf.Database db) async {
    for (final note in _defaultSampleNotes()) {
      await db.insert('work_notes', note.toMap());
    }
    await _seedDefaultReleasesAndRemindersIfEmpty(db);
  }

  Future<void> _seedDefaultReleasesAndRemindersIfEmpty(sqf.Database db) async {
    final existingReleases = await db.query('release_requests', limit: 1);
    if (existingReleases.isEmpty) {
      for (final rel in _defaultSampleReleases()) {
        await db.insert('release_requests', rel.toMap());
      }
    }

    final existingReminders = await db.query('reminders', limit: 1);
    if (existingReminders.isEmpty) {
      for (final item in _defaultSampleReminders()) {
        await db.insert('reminders', item.toMap());
      }
    }
  }

  // ==========================================
  // WEB FALLBACK STORAGE (SharedPreferences)
  // ==========================================

  Future<void> _ensureWebSeeded() {
    _webSeedFuture ??= _runWebSeed().whenComplete(() => _webSeedFuture = null);
    return _webSeedFuture!;
  }

  Future<void> _runWebSeed() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_webSeededKey) == true) return;

    int noteId = 1;
    final notes = _defaultSampleNotes().map((n) => n.copyWith(id: noteId++).toMap()).toList();
    int relId = 1;
    final releases = _defaultSampleReleases().map((r) => r.copyWith(id: relId++).toMap()).toList();
    final reminders = _defaultSampleReminders().map((r) => r.toMap()).toList();

    await prefs.setString(_webNotesKey, jsonEncode(notes));
    await prefs.setString(_webReleasesKey, jsonEncode(releases));
    await prefs.setString(_webRemindersKey, jsonEncode(reminders));
    await prefs.setBool(_webSeededKey, true);
  }

  Future<List<Map<String, dynamic>>> _readWebList(String key) async {
    await _ensureWebSeeded();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _writeWebList(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  // ==========================================
  // CRUD WORK NOTES & SYNC
  // ==========================================

  Future<List<WorkNote>> getAllNotes({String? workspace}) async {
    if (kIsWeb) {
      final list = (await _readWebList(_webNotesKey)).map(WorkNote.fromMap).where((n) => !n.isDeleted);
      final filtered = workspace != null ? list.where((n) => n.workspace == workspace).toList() : list.toList();
      filtered.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
      return filtered;
    }

    final db = await database;
    final maps = await db.query(
      'work_notes',
      where: workspace != null ? 'is_deleted = 0 AND workspace = ?' : 'is_deleted = 0',
      whereArgs: workspace != null ? [workspace] : null,
      orderBy: 'id DESC',
    );
    return maps.map(WorkNote.fromMap).toList();
  }

  Future<List<WorkNote>> getUnsyncedNotes({String? workspace}) async {
    if (kIsWeb) {
      final list = (await _readWebList(_webNotesKey)).map(WorkNote.fromMap).where((n) => !n.isSynced);
      return workspace != null ? list.where((n) => n.workspace == workspace).toList() : list.toList();
    }

    final db = await database;
    final maps = await db.query(
      'work_notes',
      where: workspace != null ? 'is_synced = 0 AND workspace = ?' : 'is_synced = 0',
      whereArgs: workspace != null ? [workspace] : null,
      orderBy: 'id ASC',
    );
    return maps.map(WorkNote.fromMap).toList();
  }

  Future<int> insertNote(WorkNote note) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final nextId = items.isEmpty
          ? 1
          : items.map((e) => (e['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      items.add(note.copyWith(id: nextId, updatedAt: now, isSynced: false).toMap());
      await _writeWebList(_webNotesKey, items);
      return nextId;
    }

    final db = await database;
    return await db.insert(
      'work_notes',
      note.copyWith(updatedAt: now, isSynced: false).toMap(),
    );
  }

  Future<int> updateNote(WorkNote note) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final idx = items.indexWhere((e) => e['id'] == note.id);
      if (idx == -1) return 0;
      items[idx] = note.copyWith(updatedAt: now, isSynced: false).toMap();
      await _writeWebList(_webNotesKey, items);
      return 1;
    }

    final db = await database;
    return await db.update(
      'work_notes',
      note.copyWith(updatedAt: now, isSynced: false).toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> updateNoteStatus(int id, String newStatus) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final idx = items.indexWhere((e) => e['id'] == id);
      if (idx == -1) return 0;
      items[idx]['status'] = newStatus;
      items[idx]['updated_at'] = now;
      items[idx]['is_synced'] = 0;
      await _writeWebList(_webNotesKey, items);
      return 1;
    }

    final db = await database;
    return await db.update(
      'work_notes',
      {
        'status': newStatus,
        'updated_at': now,
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteNote(int id) async {
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final idx = items.indexWhere((e) => e['id'] == id);
      if (idx == -1) return 0;
      final remoteId = items[idx]['remote_id'] as String?;
      if (remoteId == null || remoteId.isEmpty) {
        items.removeAt(idx);
      } else {
        items[idx]['is_deleted'] = 1;
        items[idx]['is_synced'] = 0;
        items[idx]['updated_at'] = DateTime.now().toIso8601String();
      }
      await _writeWebList(_webNotesKey, items);
      return 1;
    }

    final db = await database;
    final existing = await db.query('work_notes', where: 'id = ?', whereArgs: [id], limit: 1);
    if (existing.isEmpty) return 0;
    final remoteId = existing.first['remote_id'] as String?;

    if (remoteId == null || remoteId.isEmpty) {
      return await db.delete('work_notes', where: 'id = ?', whereArgs: [id]);
    }

    return await db.update(
      'work_notes',
      {
        'is_deleted': 1,
        'is_synced': 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markNoteSynced(int localId, String remoteId, {bool hardDeleteIfDeleted = true}) async {
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final idx = items.indexWhere((e) => e['id'] == localId);
      if (idx == -1) return;
      if (hardDeleteIfDeleted && (items[idx]['is_deleted'] as int? ?? 0) == 1) {
        items.removeAt(idx);
      } else {
        items[idx]['remote_id'] = remoteId;
        items[idx]['is_synced'] = 1;
      }
      await _writeWebList(_webNotesKey, items);
      return;
    }

    final db = await database;
    if (hardDeleteIfDeleted) {
      final rows = await db.query('work_notes', where: 'id = ?', whereArgs: [localId], limit: 1);
      if (rows.isNotEmpty && (rows.first['is_deleted'] as int? ?? 0) == 1) {
        await db.delete('work_notes', where: 'id = ?', whereArgs: [localId]);
        return;
      }
    }
    await db.update(
      'work_notes',
      {'remote_id': remoteId, 'is_synced': 1},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> upsertWorkNoteFromRemote(WorkNote remoteNote) async {
    if (remoteNote.remoteId == null) return;
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      final idx = items.indexWhere((e) => e['remote_id'] == remoteNote.remoteId);
      if (remoteNote.isDeleted) {
        if (idx != -1) {
          items.removeAt(idx);
          await _writeWebList(_webNotesKey, items);
        }
        return;
      }
      if (idx == -1) {
        final nextId = items.isEmpty
            ? 1
            : items.map((e) => (e['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        items.add(remoteNote.copyWith(id: nextId, isSynced: true).toMap());
      } else {
        final local = WorkNote.fromMap(items[idx]);
        final remoteTime = DateTime.tryParse(remoteNote.updatedAt);
        final localTime = DateTime.tryParse(local.updatedAt);
        final remoteIsNewer = remoteTime != null && localTime != null && remoteTime.isAfter(localTime);
        if (local.isSynced || remoteIsNewer) {
          items[idx] = remoteNote.copyWith(id: local.id, isSynced: true).toMap();
        }
      }
      await _writeWebList(_webNotesKey, items);
      return;
    }

    final db = await database;
    final existing = await db.query(
      'work_notes',
      where: 'remote_id = ?',
      whereArgs: [remoteNote.remoteId],
      limit: 1,
    );

    if (remoteNote.isDeleted) {
      if (existing.isNotEmpty) {
        await db.delete('work_notes', where: 'remote_id = ?', whereArgs: [remoteNote.remoteId]);
      }
      return;
    }

    if (existing.isEmpty) {
      await db.insert('work_notes', remoteNote.copyWith(isSynced: true).toMap());
    } else {
      final local = WorkNote.fromMap(existing.first);
      final remoteTime = DateTime.tryParse(remoteNote.updatedAt);
      final localTime = DateTime.tryParse(local.updatedAt);
      final remoteIsNewer = remoteTime != null && localTime != null && remoteTime.isAfter(localTime);

      if (local.isSynced || remoteIsNewer) {
        await db.update(
          'work_notes',
          remoteNote.copyWith(id: local.id, isSynced: true).toMap(),
          where: 'id = ?',
          whereArgs: [local.id],
        );
      }
    }
  }

  Future<void> resetSampleNotes(String workspace) async {
    if (kIsWeb) {
      final items = await _readWebList(_webNotesKey);
      items.removeWhere((e) => e['workspace'] == workspace);
      int nextId = items.isEmpty
          ? 1
          : items.map((e) => (e['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      for (final note in _defaultSampleNotes(workspace: workspace)) {
        items.add(note.copyWith(id: nextId++).toMap());
      }
      await _writeWebList(_webNotesKey, items);
      return;
    }

    final db = await database;
    await db.delete('work_notes', where: 'workspace = ?', whereArgs: [workspace]);
    for (final note in _defaultSampleNotes(workspace: workspace)) {
      await db.insert('work_notes', note.toMap());
    }
  }

  // ==========================================
  // CRUD RELEASE REQUESTS & SYNC
  // ==========================================

  Future<List<ReleaseRequest>> getReleases({String? workspace}) async {
    if (kIsWeb) {
      final list = (await _readWebList(_webReleasesKey)).map(ReleaseRequest.fromMap);
      final filtered = workspace != null ? list.where((r) => r.workspace == workspace).toList() : list.toList();
      filtered.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
      return filtered;
    }

    final db = await database;
    final maps = await db.query(
      'release_requests',
      where: workspace != null ? 'workspace = ?' : null,
      whereArgs: workspace != null ? [workspace] : null,
      orderBy: 'id DESC',
    );
    return maps.map(ReleaseRequest.fromMap).toList();
  }

  Future<List<ReleaseRequest>> getUnsyncedReleases({String? workspace}) async {
    if (kIsWeb) {
      final list = (await _readWebList(_webReleasesKey)).map(ReleaseRequest.fromMap).where((r) => !r.isSynced);
      return workspace != null ? list.where((r) => r.workspace == workspace).toList() : list.toList();
    }

    final db = await database;
    final maps = await db.query(
      'release_requests',
      where: workspace != null ? 'is_synced = 0 AND workspace = ?' : 'is_synced = 0',
      whereArgs: workspace != null ? [workspace] : null,
      orderBy: 'id ASC',
    );
    return maps.map(ReleaseRequest.fromMap).toList();
  }

  Future<int> insertRelease(ReleaseRequest release) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      final items = await _readWebList(_webReleasesKey);
      final nextId = items.isEmpty
          ? 1
          : items.map((e) => (e['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      items.add(release.copyWith(id: nextId, updatedAt: now, isSynced: false).toMap());
      await _writeWebList(_webReleasesKey, items);
      return nextId;
    }

    final db = await database;
    return await db.insert(
      'release_requests',
      release.copyWith(updatedAt: now, isSynced: false).toMap(),
    );
  }

  Future<int> updateReleaseStatus({
    required int id,
    required String status,
    String? qaNotes,
    String? qaBy,
    String? approvedBy,
  }) async {
    final now = DateTime.now().toIso8601String();
    if (kIsWeb) {
      final items = await _readWebList(_webReleasesKey);
      final idx = items.indexWhere((e) => e['id'] == id);
      if (idx == -1) return 0;
      items[idx]['status'] = status;
      items[idx]['updated_at'] = now;
      items[idx]['is_synced'] = 0;
      if (qaNotes != null) items[idx]['qa_notes'] = qaNotes;
      if (qaBy != null) items[idx]['qa_by'] = qaBy;
      if (approvedBy != null) items[idx]['approved_by'] = approvedBy;
      await _writeWebList(_webReleasesKey, items);
      return 1;
    }

    final db = await database;
    final data = <String, dynamic>{
      'status': status,
      'updated_at': now,
      'is_synced': 0,
    };
    if (qaNotes != null) data['qa_notes'] = qaNotes;
    if (qaBy != null) data['qa_by'] = qaBy;
    if (approvedBy != null) data['approved_by'] = approvedBy;

    return await db.update(
      'release_requests',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markReleaseSynced(int localId, String remoteId) async {
    if (kIsWeb) {
      final items = await _readWebList(_webReleasesKey);
      final idx = items.indexWhere((e) => e['id'] == localId);
      if (idx == -1) return;
      items[idx]['remote_id'] = remoteId;
      items[idx]['is_synced'] = 1;
      await _writeWebList(_webReleasesKey, items);
      return;
    }

    final db = await database;
    await db.update(
      'release_requests',
      {'remote_id': remoteId, 'is_synced': 1},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> upsertReleaseFromRemote(ReleaseRequest remoteRelease) async {
    if (remoteRelease.remoteId == null) return;
    if (kIsWeb) {
      final items = await _readWebList(_webReleasesKey);
      final idx = items.indexWhere((e) => e['remote_id'] == remoteRelease.remoteId);
      if (idx == -1) {
        final nextId = items.isEmpty
            ? 1
            : items.map((e) => (e['id'] as int?) ?? 0).reduce((a, b) => a > b ? a : b) + 1;
        items.add(remoteRelease.copyWith(id: nextId, isSynced: true).toMap());
      } else {
        final local = ReleaseRequest.fromMap(items[idx]);
        final remoteTime = DateTime.tryParse(remoteRelease.updatedAt);
        final localTime = DateTime.tryParse(local.updatedAt);
        final remoteIsNewer = remoteTime != null && localTime != null && remoteTime.isAfter(localTime);
        if (local.isSynced || remoteIsNewer) {
          items[idx] = remoteRelease.copyWith(id: local.id, isSynced: true).toMap();
        }
      }
      await _writeWebList(_webReleasesKey, items);
      return;
    }

    final db = await database;
    final existing = await db.query(
      'release_requests',
      where: 'remote_id = ?',
      whereArgs: [remoteRelease.remoteId],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert('release_requests', remoteRelease.copyWith(isSynced: true).toMap());
    } else {
      final local = ReleaseRequest.fromMap(existing.first);
      final remoteTime = DateTime.tryParse(remoteRelease.updatedAt);
      final localTime = DateTime.tryParse(local.updatedAt);
      final remoteIsNewer = remoteTime != null && localTime != null && remoteTime.isAfter(localTime);

      if (local.isSynced || remoteIsNewer) {
        await db.update(
          'release_requests',
          remoteRelease.copyWith(id: local.id, isSynced: true).toMap(),
          where: 'id = ?',
          whereArgs: [local.id],
        );
      }
    }
  }

  // ==========================================
  // CRUD REMINDERS (PERSISTENT IN SQLITE / WEB)
  // ==========================================

  Future<List<ReminderItem>> getReminders() async {
    if (kIsWeb) {
      final list = (await _readWebList(_webRemindersKey)).map(ReminderItem.fromMap).toList();
      list.sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
      return list;
    }

    final db = await database;
    final maps = await db.query('reminders', orderBy: 'hour ASC, minute ASC');
    return maps.map(ReminderItem.fromMap).toList();
  }

  Future<void> upsertReminder(ReminderItem item) async {
    if (kIsWeb) {
      final items = await _readWebList(_webRemindersKey);
      final idx = items.indexWhere((e) => e['id'] == item.id);
      if (idx == -1) {
        items.add(item.toMap());
      } else {
        items[idx] = item.toMap();
      }
      await _writeWebList(_webRemindersKey, items);
      return;
    }

    final db = await database;
    await db.insert(
      'reminders',
      item.toMap(),
      conflictAlgorithm: sqf.ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteReminder(int id) async {
    if (kIsWeb) {
      final items = await _readWebList(_webRemindersKey);
      items.removeWhere((e) => e['id'] == id);
      await _writeWebList(_webRemindersKey, items);
      return;
    }

    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
