import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import '../config/supabase_config.dart';
import '../../features/auth/models/user_session.dart';
import 'online_sync_service.dart';
import 'notification_service.dart';

const String periodicSyncTaskKey = 'devops_periodic_sync_task';
const String oneOffSyncTaskKey = 'devops_oneoff_sync_task';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Inisialisasi config & session di isolate latar belakang
      await SupabaseConfig.instance.init();
      await UserSession.instance.init();

      // Eksekusi sinkronisasi 2 arah SQLite <-> Supabase + GitHub
      final synced = await OnlineSyncService.instance.syncAll();

      // Kirimkan notifikasi background task
      await NotificationService.instance.init();
      await NotificationService.instance.showNotification(
        id: 888,
        title: synced
            ? '🔄 Background Task: Sinkronisasi Cloud Sukses'
            : '🔄 Background Task Selesai (Mode Lokal)',
        body: synced
            ? 'Data catatan kerja & rilis DevOps berhasil disinkronkan 2 arah dengan Supabase.'
            : 'Data tetap aman di SQLite lokal. Atur backend Supabase atau cek koneksi internet.',
      );
      return await Future.value(true);
    } catch (_) {
      return await Future.value(true);
    }
  });
}

class BackgroundTaskService {
  static final BackgroundTaskService instance = BackgroundTaskService._internal();
  BackgroundTaskService._internal();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Workmanager().initialize(
          callbackDispatcher,
        );
        _isInitialized = true;
      } catch (e) {
        debugPrint('Workmanager initialization error: $e');
      }
    } else {
      _isInitialized = true;
    }
  }

  Future<void> registerPeriodicSync({required int intervalMinutes}) async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Workmanager().cancelByUniqueName(periodicSyncTaskKey);
        final frequency = Duration(minutes: intervalMinutes < 15 ? 15 : intervalMinutes);
        await Workmanager().registerPeriodicTask(
          periodicSyncTaskKey,
          periodicSyncTaskKey,
          frequency: frequency,
          constraints: Constraints(
            networkType: NetworkType.connected,
          ),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        );
      } catch (e) {
        debugPrint('Workmanager registerPeriodicSync error: $e');
      }
    }
  }

  Future<void> cancelPeriodicSync() async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Workmanager().cancelByUniqueName(periodicSyncTaskKey);
      } catch (e) {
        debugPrint('Workmanager cancelPeriodicSync error: $e');
      }
    }
  }

  Future<void> triggerImmediateSync() async {
    final synced = await OnlineSyncService.instance.syncAll();

    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Workmanager().registerOneOffTask(
          '${oneOffSyncTaskKey}_${DateTime.now().millisecondsSinceEpoch}',
          oneOffSyncTaskKey,
          constraints: Constraints(networkType: NetworkType.connected),
        );
      } catch (e) {
        debugPrint('Workmanager triggerImmediateSync error: $e');
      }
    }

    await NotificationService.instance.showNotification(
      id: 888,
      title: synced
          ? '🔄 Background Task: Sinkronisasi Cloud Sukses'
          : '🔄 Background Task: Tersimpan Lokal',
      body: OnlineSyncService.instance.lastSyncMessage,
    );
  }
}
