import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/services/settings_service.dart';
import '../../../core/services/online_sync_service.dart';
import '../../../core/services/background_task_service.dart';
import '../../../core/database/db_helper.dart';
import '../../auth/models/user_session.dart';
import '../../auth/presentation/welcome_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final session = UserSession.instance;
    final settings = SettingsService.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([settings, SupabaseConfig.instance, OnlineSyncService.instance]),
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.bg(context),
          appBar: AppBar(
            backgroundColor: AppTheme.bg(context),
            title: Text(
              'Pengaturan & Preferensi',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: AppTheme.text(context),
              ),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              children: [
                // 1. Profil Pengguna
                _buildSectionHeader(context, 'PROFIL & SESI KERJA'),
                _buildProfileCard(context, session),
                const SizedBox(height: 20),

                // 2. Backend Cloud (Supabase)
                _buildSectionHeader(context, 'BACKEND CLOUD (SUPABASE POSTGRESQL)'),
                _buildSupabaseCard(context),
                const SizedBox(height: 20),

                // 3. Tampilan Tema
                _buildSectionHeader(context, 'TAMPILAN & TEMA'),
                _buildThemeCard(context, settings),
                const SizedBox(height: 20),

                // 4. Notifikasi & Alarm
                _buildSectionHeader(context, 'PREFERENSI NOTIFIKASI & ALARM'),
                _buildNotificationPrefsCard(context, settings),
                const SizedBox(height: 20),

                // 5. Sinkronisasi & Background Task
                _buildSectionHeader(context, 'SINKRONISASI & BACKGROUND TASK'),
                _buildSyncPrefsCard(context, settings),
                const SizedBox(height: 20),

                // 6. Database SQLite Lokal
                _buildSectionHeader(context, 'DATABASE LOKAL SQLITE'),
                _buildDatabaseCard(context),
                const SizedBox(height: 20),

                // 7. Tentang Aplikasi
                _buildSectionHeader(context, 'TENTANG APLIKASI'),
                _buildAboutCard(context),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 2.0),
      child: Row(
        children: [
          Container(width: 4, height: 13, color: AppTheme.primaryMint),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppTheme.textSubtle(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context, UserSession session) {
    final role = session.role;
    Color roleColor = role == UserRole.lead
        ? AppTheme.roleLead
        : role == UserRole.developer
            ? AppTheme.roleDeveloper
            : AppTheme.roleQA;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              if (session.avatarUrl.isNotEmpty)
                CircleAvatar(
                  radius: 24,
                  backgroundImage: NetworkImage(session.avatarUrl),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: roleColor, width: 1.5),
                  ),
                  child: Icon(
                    role == UserRole.lead
                        ? Icons.shield_rounded
                        : role == UserRole.developer
                            ? Icons.code_rounded
                            : Icons.fact_check_rounded,
                    color: roleColor,
                    size: 24,
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.displayName,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.text(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${session.username} · ${session.workspace}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        color: AppTheme.textSubtle(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            role.label.toUpperCase(),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: roleColor,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (session.hasGithubToken ? AppTheme.primaryMint : AppTheme.sev2Warning)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            session.hasGithubToken ? 'GITHUB PAT AKTIF' : 'DEMO LOKAL',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: session.hasGithubToken ? AppTheme.primaryMint : AppTheme.sev2Warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: AppTheme.border(context), height: 1),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context, session),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16, color: AppTheme.sev1Critical),
              label: Text(
                'Ganti Peran / Keluar Akun',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.sev1Critical,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.sev1Critical.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupabaseCard(BuildContext context) {
    final cfg = SupabaseConfig.instance;
    final configured = cfg.isConfigured;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: configured ? AppTheme.primaryMint.withValues(alpha: 0.4) : AppTheme.sev2Warning.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                configured ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                color: configured ? AppTheme.primaryMint : AppTheme.sev2Warning,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  configured ? 'Supabase Cloud Terkonfigurasi' : 'Backend Belum Dihubungkan',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (configured ? AppTheme.primaryMint : AppTheme.sev2Warning).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  configured ? 'Aktif ✓' : 'Wajib Diatur',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: configured ? AppTheme.primaryMint : AppTheme.sev2Warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            configured
                ? 'URL: ${cfg.url}'
                : 'Masukkan Project URL & Anon Key dari supabase.com serta jalankan file supabase/schema.sql untuk sinkronisasi 2 arah antar-HP.',
            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context), height: 1.3),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showSupabaseConfigDialog(context),
              icon: const Icon(Icons.settings_ethernet_rounded, size: 16),
              label: Text(configured ? 'Ubah / Uji Koneksi Supabase' : 'Hubungkan Supabase Sekarang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryMint,
                foregroundColor: const Color(0xFF0A0E17),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSupabaseConfigDialog(BuildContext context) {
    final cfg = SupabaseConfig.instance;
    final urlCtrl = TextEditingController(text: cfg.url);
    final keyCtrl = TextEditingController(text: cfg.anonKey);
    bool isTesting = false;
    String? testStatus;
    bool testSuccess = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Konfigurasi Supabase Cloud',
                  style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text(modalCtx)),
                ),
                const SizedBox(height: 6),
                Text(
                  '1. Buat proyek gratis di supabase.com\n2. Jalankan SQL dari file supabase/schema.sql di SQL Editor\n3. Salin Project URL & Anon Public Key di bawah ini.',
                  style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(modalCtx), height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: urlCtrl,
                  style: GoogleFonts.jetBrainsMono(color: AppTheme.text(modalCtx), fontSize: 12),
                  decoration: InputDecoration(
                    labelText: 'Supabase Project URL',
                    hintText: 'https://xxxxxxxxxxxx.supabase.co',
                    filled: true,
                    fillColor: AppTheme.surfaceElevated(modalCtx),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: keyCtrl,
                  maxLines: 2,
                  style: GoogleFonts.jetBrainsMono(color: AppTheme.text(modalCtx), fontSize: 11),
                  decoration: InputDecoration(
                    labelText: 'Supabase Publishable / Anon Key',
                    hintText: 'sb_publishable_... atau eyJ...',
                    filled: true,
                    fillColor: AppTheme.surfaceElevated(modalCtx),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                if (testStatus != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (testSuccess ? AppTheme.primaryMint : AppTheme.sev1Critical).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      testStatus!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: testSuccess ? AppTheme.primaryMint : AppTheme.sev1Critical,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isTesting
                            ? null
                            : () async {
                                setModalState(() {
                                  isTesting = true;
                                  testStatus = null;
                                });
                                final res = await OnlineSyncService.instance.testSupabaseConnection(
                                  url: urlCtrl.text,
                                  anonKey: keyCtrl.text,
                                );
                                setModalState(() {
                                  isTesting = false;
                                  testSuccess = res.success;
                                  testStatus = res.message;
                                });
                              },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: AppTheme.border(modalCtx)),
                          foregroundColor: AppTheme.text(modalCtx),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(isTesting ? 'Menguji...' : 'Uji Koneksi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryMint,
                          foregroundColor: const Color(0xFF0A0E17),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: isTesting
                            ? null
                            : () async {
                                await SupabaseConfig.instance.saveCredentials(
                                  url: urlCtrl.text,
                                  anonKey: keyCtrl.text,
                                );
                                await OnlineSyncService.instance.syncAll();
                                if (modalCtx.mounted) Navigator.pop(modalCtx);
                              },
                        child: const Text('Simpan & Sinkron', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeCard(BuildContext context, SettingsService settings) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        children: [
          Icon(
            settings.isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: AppTheme.primaryMint,
            size: 22,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode Gelap (Dark Mode)',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  settings.isDarkMode ? 'Tema gelap DevOps aktif' : 'Tema terang aktif',
                  style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
                ),
              ],
            ),
          ),
          Switch(
            value: settings.isDarkMode,
            activeThumbColor: AppTheme.primaryMint,
            activeTrackColor: AppTheme.primaryMint.withValues(alpha: 0.3),
            onChanged: (val) {
              settings.setDarkMode(val);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppTheme.surfaceElevated(context),
                  content: Text(
                    val ? 'Mode Gelap diaktifkan' : 'Mode Terang diaktifkan',
                    style: TextStyle(color: AppTheme.text(context)),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationPrefsCard(BuildContext context, SettingsService settings) {
    return Material(
      color: AppTheme.surface(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppTheme.border(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.volume_up_rounded, color: AppTheme.primaryMint, size: 20),
              title: Text(
                'Bunyi Notifikasi Tim',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
              ),
              subtitle: Text(
                'Putar suara saat ada tugas baru atau approval rilis',
                style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
              ),
              value: settings.soundEnabled,
              activeThumbColor: AppTheme.primaryMint,
              activeTrackColor: AppTheme.primaryMint.withValues(alpha: 0.3),
              onChanged: (val) => settings.setSoundEnabled(val),
            ),
            Divider(color: AppTheme.border(context), height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.vibration_rounded, color: AppTheme.primaryMint, size: 20),
              title: Text(
                'Getaran Alarm & Scheduler',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
              ),
              subtitle: Text(
                'Getarkan perangkat saat alarm jadwal kerja tiba',
                style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
              ),
              value: settings.vibrationEnabled,
              activeThumbColor: AppTheme.primaryMint,
              activeTrackColor: AppTheme.primaryMint.withValues(alpha: 0.3),
              onChanged: (val) => settings.setVibrationEnabled(val),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncPrefsCard(BuildContext context, SettingsService settings) {
    final syncService = OnlineSyncService.instance;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.sync_rounded, color: AppTheme.primaryMint, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sinkronisasi Otomatis',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
                    ),
                    Text(
                      'Sinkronkan data berkala di latar belakang (WorkManager)',
                      style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
                    ),
                  ],
                ),
              ),
              Switch(
                value: settings.autoSyncEnabled,
                activeThumbColor: AppTheme.primaryMint,
                activeTrackColor: AppTheme.primaryMint.withValues(alpha: 0.3),
                onChanged: (val) async {
                  settings.setAutoSyncEnabled(val);
                  if (val) {
                    await BackgroundTaskService.instance.registerPeriodicSync(
                      intervalMinutes: settings.syncIntervalMinutes,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Background task berkala diaktifkan via WorkManager.')),
                    );
                  } else {
                    await BackgroundTaskService.instance.cancelPeriodicSync();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Background task dinonaktifkan.')),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: AppTheme.border(context), height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, color: AppTheme.primaryMint, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Interval Background Task:',
                  style: GoogleFonts.inter(fontSize: 13, color: AppTheme.text(context)),
                ),
              ),
              DropdownButton<int>(
                value: settings.syncIntervalMinutes,
                dropdownColor: AppTheme.surfaceElevated(context),
                underline: const SizedBox(),
                items: [
                  DropdownMenuItem(value: 15, child: Text('15 Menit', style: TextStyle(fontSize: 12, color: AppTheme.text(context)))),
                  DropdownMenuItem(value: 30, child: Text('30 Menit', style: TextStyle(fontSize: 12, color: AppTheme.text(context)))),
                  DropdownMenuItem(value: 60, child: Text('1 Jam', style: TextStyle(fontSize: 12, color: AppTheme.text(context)))),
                ],
                onChanged: (val) async {
                  if (val != null) {
                    settings.setSyncInterval(val);
                    if (settings.autoSyncEnabled) {
                      await BackgroundTaskService.instance.registerPeriodicSync(intervalMinutes: val);
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Interval background task diatur ke $val menit.')),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: AppTheme.border(context), height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Terakhir Sinkron:', style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textMutedColor(context))),
              Text(
                syncService.lastSyncTimeFormatted,
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mengeksekusi Background Task...')),
                );
                await BackgroundTaskService.instance.triggerImmediateSync();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppTheme.primaryMint,
                    content: Text(
                      OnlineSyncService.instance.lastSyncMessage,
                      style: const TextStyle(color: Color(0xFF0A0E17), fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.play_arrow_rounded, size: 16),
              label: const Text('Uji Eksekusi Background Task Sekarang'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.border(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                foregroundColor: AppTheme.text(context),
                textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDatabaseCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storage_rounded, color: AppTheme.primaryMint, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'devops_management.db (v2)',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryMint.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'SQLite Aktif ✓',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryMint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Database lokal menyimpan catatan kerja, pengajuan rilis, dan alarm pengingat dengan mekanisme offline-first & sinkronisasi 2 arah Supabase.',
            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context), height: 1.3),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _resetSampleData(context),
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: const Text('Reset Contoh Data Tugas SQLite'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppTheme.border(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                foregroundColor: AppTheme.text(context),
                textStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rocket_launch_rounded, color: AppTheme.primaryMint, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'DevOps Management Mobile App',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Aplikasi mobile pemantauan kerja, catatan tugas harian, dan estafet rilis tim IT berbasis 3 peran (Lead, Developer, QA) dengan GitHub API & Supabase PostgreSQL.',
            style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context), height: 1.3),
          ),
          const SizedBox(height: 12),
          Divider(color: AppTheme.border(context), height: 1),
          const SizedBox(height: 10),
          _buildInfoRow(context, 'Versi Aplikasi', '1.1.0 (Full Backend)'),
          const SizedBox(height: 6),
          _buildInfoRow(context, 'Pengembang', 'Irfan Zakaria (@irfanzakaria-dev)'),
          const SizedBox(height: 6),
          _buildInfoRow(context, 'Backend', 'Supabase REST + GitHub API'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textMutedColor(context))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
          ),
        ),
      ],
    );
  }

  void _resetSampleData(BuildContext context) async {
    final db = await DatabaseHelper.instance.database;
    final workspace = UserSession.instance.workspace;
    await db.delete('work_notes', where: 'workspace = ?', whereArgs: [workspace]);
    final sampleNotes = [
      'Membuat Form Login & Validasi Token GitHub',
      'Integrasi Database SQLite Lokal (Offline-First)',
      'Uji Coba Pengujian Fitur Offline & Online Sync',
      'Persetujuan Rilis Aplikasi Versi v1.2.0',
    ];

    for (int i = 0; i < sampleNotes.length; i++) {
      await db.insert('work_notes', {
        'workspace': workspace,
        'title': sampleNotes[i],
        'description': 'Contoh data tugas otomatis hasil reset sistem.',
        'category': i == 0 ? 'Fitur Baru' : i == 1 ? 'DevOps & Server' : i == 2 ? 'Pengujian' : 'DevOps & Server',
        'assigned_role': i == 0 || i == 1 ? 'developer' : i == 2 ? 'qa' : 'lead',
        'author_name': 'Tim IT',
        'status': i == 0 ? 'done' : i == 1 ? 'in_progress' : i == 2 ? 'ready_for_qa' : 'todo',
        'priority': i == 1 ? 'Kritis' : 'Tinggi',
        'git_branch': 'feature/sample-task-$i',
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_synced': 0,
        'is_deleted': 0,
      });
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppTheme.primaryMint,
        content: Text(
          'Data contoh SQLite berhasil dimuat ulang!',
          style: TextStyle(color: Color(0xFF0A0E17), fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context, UserSession session) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Keluar dari Akun?',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppTheme.text(context)),
        ),
        content: Text(
          'Anda akan diarahkan ke layar pemilihan peran atau login GitHub kembali.',
          style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textSubtle(context)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: GoogleFonts.inter(color: AppTheme.textMutedColor(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.sev1Critical,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await session.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                (route) => false,
              );
            },
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }
}
