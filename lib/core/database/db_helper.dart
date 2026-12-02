import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../features/work_notes/models/work_note.dart';
import '../../features/releases/models/release_request.dart';
import '../../features/reminders/models/reminder_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'devops_management.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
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

  Future<void> _addColumnIfMissing(Database db, String table, String columnDef) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {
      // Kolom sudah ada
    }
  }

  Future<void> _createReleaseAndReminderTables(Database db) async {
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

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now();
    final sampleNotes = [
      WorkNote(
        workspace: 'acme-platform',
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
        workspace: 'acme-platform',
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
        workspace: 'acme-platform',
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
        workspace: 'acme-platform',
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

    for (final note in sampleNotes) {
      await db.insert('work_notes', note.toMap());
    }

    await _seedDefaultReleasesAndRemindersIfEmpty(db);
  }

  Future<void> _seedDefaultReleasesAndRemindersIfEmpty(Database db) async {
    final existingReleases = await db.query('release_requests', limit: 1);
    if (existingReleases.isEmpty) {
      final now = DateTime.now().toIso8601String();
      await db.insert(
        'release_requests',
        ReleaseRequest(
          workspace: 'acme-platform',
          repoName: 'devops-api',
          versionTag: 'v1.2.0',
          title: 'Rilis Sinkronisasi Cloud & Auth GitHub',
          description: 'Integrasi backend Supabase + validasi token GitHub + mode gelap/terang.',
          submittedBy: 'Sarah Chen (Developer)',
          status: 'qa_passed',
          qaBy: 'Raka Pratama (QA)',
          qaNotes: 'Semua pengujian autentikasi, SQLite, dan notifikasi berjalan normal.',
          createdAt: now,
        ).toMap(),
      );
      await db.insert(
        'release_requests',
        ReleaseRequest(
          workspace: 'acme-platform',
          repoName: 'mobile-client',
          versionTag: 'v1.2.1-rc1',
          title: 'Perbaikan Background Task WorkManager',
          description: 'Menambahkan sinkronisasi berkala di latar belakang.',
          submittedBy: 'Sarah Chen (Developer)',
          status: 'pending_qa',
          createdAt: now,
        ).toMap(),
      );
    }

    final existingReminders = await db.query('reminders', limit: 1);
    if (existingReminders.isEmpty) {
      final defaults = [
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
      for (final item in defaults) {
        await db.insert('reminders', item.toMap());
      }
    }
  }

  // ==========================================
  // CRUD WORK NOTES & SYNC
  // ==========================================

  Future<List<WorkNote>> getAllNotes({String? workspace}) async {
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
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return await db.insert(
      'work_notes',
      note.copyWith(updatedAt: now, isSynced: false).toMap(),
    );
  }

  Future<int> updateNote(WorkNote note) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return await db.update(
      'work_notes',
      note.copyWith(updatedAt: now, isSynced: false).toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> updateNoteStatus(int id, String newStatus) async {
    final db = await database;
    return await db.update(
      'work_notes',
      {
        'status': newStatus,
        'updated_at': DateTime.now().toIso8601String(),
        'is_synced': 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await database;
    final existing = await db.query('work_notes', where: 'id = ?', whereArgs: [id], limit: 1);
    if (existing.isEmpty) return 0;
    final remoteId = existing.first['remote_id'] as String?;

    // Jika belum pernah masuk Supabase, boleh langsung hapus permanen dari SQLite
    if (remoteId == null || remoteId.isEmpty) {
      return await db.delete('work_notes', where: 'id = ?', whereArgs: [id]);
    }

    // Jika sudah ada di Supabase, tandai soft delete agar ikut terhapus di server saat sync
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

  // ==========================================
  // CRUD RELEASE REQUESTS & SYNC
  // ==========================================

  Future<List<ReleaseRequest>> getReleases({String? workspace}) async {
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
    final db = await database;
    final now = DateTime.now().toIso8601String();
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
    final db = await database;
    final data = <String, dynamic>{
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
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
  // CRUD REMINDERS (PERSISTENT IN SQLITE)
  // ==========================================

  Future<List<ReminderItem>> getReminders() async {
    final db = await database;
    final maps = await db.query('reminders', orderBy: 'hour ASC, minute ASC');
    return maps.map(ReminderItem.fromMap).toList();
  }

  Future<void> upsertReminder(ReminderItem item) async {
    final db = await database;
    await db.insert(
      'reminders',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteReminder(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
