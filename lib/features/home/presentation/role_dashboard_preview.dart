import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/online_sync_service.dart';
import '../../../core/services/background_task_service.dart';
import '../../auth/models/user_session.dart';
import '../../auth/presentation/welcome_screen.dart';
import '../../work_notes/models/work_note.dart';
import '../../work_notes/presentation/work_notes_screen.dart';
import '../../releases/models/release_request.dart';
import '../../reminders/presentation/reminders_screen.dart';
import '../../settings/presentation/settings_screen.dart';

class RoleDashboardPreview extends StatefulWidget {
  const RoleDashboardPreview({super.key});

  @override
  State<RoleDashboardPreview> createState() => _RoleDashboardPreviewState();
}

class _RoleDashboardPreviewState extends State<RoleDashboardPreview> {
  int _currentNavIndex = 0;
  List<WorkNote> _notes = [];
  List<ReleaseRequest> _releases = [];
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    OnlineSyncService.instance.addListener(_onSyncChanged);
    _refreshLocalData();
  }

  @override
  void dispose() {
    OnlineSyncService.instance.removeListener(_onSyncChanged);
    super.dispose();
  }

  void _onSyncChanged() {
    if (!OnlineSyncService.instance.isSyncing && mounted) {
      _refreshLocalData();
    }
  }

  Future<void> _refreshLocalData() async {
    try {
      final workspace = UserSession.instance.workspace;
      final notes = await DatabaseHelper.instance.getAllNotes(workspace: workspace);
      final releases = await DatabaseHelper.instance.getReleases(workspace: workspace);
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _releases = releases;
        _isLoadingData = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingData = false);
    }
  }

  Future<void> _syncAndRefresh() async {
    await OnlineSyncService.instance.syncAll();
    await _refreshLocalData();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([UserSession.instance, OnlineSyncService.instance]),
      builder: (context, _) {
        final session = UserSession.instance;
        final currentRole = session.role;

        return Scaffold(
          backgroundColor: AppTheme.bg(context),
          appBar: _currentNavIndex == 0 ? _buildAppBar(context, session) : null,
          body: IndexedStack(
            index: _currentNavIndex,
            children: [
              // Tab 0: Beranda Role Dashboard (100% Data Nyata SQLite + Supabase)
              SafeArea(
                child: RefreshIndicator(
                  color: AppTheme.primaryMint,
                  backgroundColor: AppTheme.surface(context),
                  onRefresh: _syncAndRefresh,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildUserRoleBanner(context, session),
                        const SizedBox(height: 16),
                        if (!OnlineSyncService.instance.isBackendConfigured)
                          _buildBackendSetupBanner(context),
                        if (_isLoadingData)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: CircularProgressIndicator(color: AppTheme.primaryMint),
                            ),
                          )
                        else if (currentRole == UserRole.lead)
                          _buildLeadDashboard(context, session)
                        else if (currentRole == UserRole.developer)
                          _buildDeveloperDashboard(context, session)
                        else
                          _buildQADashboard(context, session),
                        const SizedBox(height: 20),
                        _buildOnlineSyncCard(context),
                      ],
                    ),
                  ),
                ),
              ),
              // Tab 1: Catatan Kerja Tim (SQLite + Supabase Sync)
              const WorkNotesScreen(),
              // Tab 2: Pengingat & Alarm Berjadwal (SQLite Persistent)
              const RemindersScreen(),
              // Tab 3: Pengaturan & Konfigurasi Supabase
              const SettingsScreen(),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, UserSession session) {
    final sync = OnlineSyncService.instance;
    final onlineLabel = !sync.isBackendConfigured
        ? 'Lokal/GitHub'
        : (sync.isOnline ? 'Supabase Sync' : 'Offline');

    return AppBar(
      backgroundColor: AppTheme.bg(context),
      title: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: sync.isBackendConfigured && sync.isOnline
                  ? AppTheme.primaryMint
                  : AppTheme.sev2Warning,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              session.workspace,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.text(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => _showCloudSyncModal(context),
            borderRadius: BorderRadius.circular(4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated(context),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.border(context)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    sync.isBackendConfigured && sync.isOnline
                        ? Icons.cloud_done_rounded
                        : Icons.storage_rounded,
                    size: 11,
                    color: sync.isBackendConfigured && sync.isOnline
                        ? AppTheme.primaryMint
                        : AppTheme.sev2Warning,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    onlineLabel,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: sync.isBackendConfigured && sync.isOnline
                          ? AppTheme.primaryMint
                          : AppTheme.sev2Warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Sinkronisasi 2 Arah Sekarang',
          icon: sync.isSyncing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryMint),
                )
              : Icon(Icons.cloud_sync_rounded, size: 20, color: AppTheme.textSubtle(context)),
          onPressed: sync.isSyncing ? null : _syncAndRefresh,
        ),
        IconButton(
          tooltip: 'Keluar (Logout)',
          icon: Icon(Icons.logout_rounded, size: 20, color: AppTheme.textSubtle(context)),
          onPressed: () => _confirmSignOut(context, session),
        ),
      ],
    );
  }

  Widget _buildBackendSetupBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.sev2Warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.sev2Warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppTheme.sev2Warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Backend Supabase belum dihubungkan. Buka tab Pengaturan untuk mengisi URL & Anon Key agar sinkron antar-HP.',
              style: GoogleFonts.inter(fontSize: 11, color: AppTheme.text(context)),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _currentNavIndex = 3),
            child: const Text('Atur', style: TextStyle(color: AppTheme.sev2Warning, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildUserRoleBanner(BuildContext context, UserSession session) {
    final role = session.role;
    Color roleColor = role == UserRole.lead
        ? AppTheme.roleLead
        : role == UserRole.developer
            ? AppTheme.roleDeveloper
            : AppTheme.roleQA;

    String roleIndo = role == UserRole.lead
        ? 'Ketua Tim (Lead)'
        : role == UserRole.developer
            ? 'Programmer (Developer)'
            : 'Penguji (QA Engineer)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: roleColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          if (session.avatarUrl.isNotEmpty)
            CircleAvatar(
              radius: 22,
              backgroundImage: NetworkImage(session.avatarUrl),
            )
          else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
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
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        roleIndo,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: roleColor,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          session.hasGithubToken ? Icons.verified_rounded : Icons.lock_outline_rounded,
                          size: 12,
                          color: session.hasGithubToken ? AppTheme.primaryMint : AppTheme.textMutedColor(context),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          session.hasGithubToken ? '@${session.username} (GitHub)' : 'Mode Demo Lokal',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: AppTheme.textMutedColor(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 1. TAMPILAN KHUSUS LEAD (KETUA TIM)
  // ==========================================
  Widget _buildLeadDashboard(BuildContext context, UserSession session) {
    final doneCount = _notes.where((n) => n.status == 'done').length;
    final inProgressCount = _notes.where((n) => n.status == 'in_progress' || n.status == 'todo').length;
    final readyForQaCount = _notes.where((n) => n.status == 'ready_for_qa').length;
    final qaPassedReleases = _releases.where((r) => r.status == 'qa_passed').toList();
    final members = OnlineSyncService.instance.teamMembers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'RINGKASAN PROGRES TIM (LIVE DB)', AppTheme.roleLead),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricBox(context, '$doneCount Selesai', 'Dari ${_notes.length} tugas SQLite', AppTheme.primaryMint),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildMetricBox(context, '${qaPassedReleases.length} Siap Rilis', '$readyForQaCount uji QA · $inProgressCount aktif', AppTheme.roleLead),
            ),
          ],
        ),
        if (members.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildSectionTitle(context, 'ANGGOTA TIM WORKSPACE (${members.length})', AppTheme.roleDeveloper),
          const SizedBox(height: 10),
          _buildCard(
            context,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: members.map((m) {
                return Chip(
                  backgroundColor: AppTheme.surfaceElevated(context),
                  avatar: CircleAvatar(
                    backgroundColor: AppTheme.primaryMint.withValues(alpha: 0.2),
                    child: Text(
                      m.role.substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.primaryMint),
                    ),
                  ),
                  label: Text(
                    '${m.displayName} (${m.role})',
                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.text(context)),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 20),
        _buildSectionTitle(context, 'PERSETUJUAN RILIS (DEPLOY)', AppTheme.primaryMint),
        const SizedBox(height: 10),
        if (qaPassedReleases.isEmpty)
          _buildCard(
            context,
            child: Text(
              'Belum ada pengajuan rilis yang lolos uji QA. Pantau atau kelola riwayat rilis di bawah.',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context)),
            ),
          )
        else
          ...qaPassedReleases.map((rel) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildCard(
                  context,
                  borderColor: AppTheme.primaryMint.withValues(alpha: 0.5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${rel.repoName} ${rel.versionTag}',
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
                              color: AppTheme.primaryMint.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Lolos Uji QA ✓',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: AppTheme.primaryMint,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rel.title,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Diajukan oleh ${rel.submittedBy}${rel.qaBy.isNotEmpty ? " · Diuji oleh ${rel.qaBy}" : ""}',
                        style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
                      ),
                      if (rel.qaNotes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Catatan QA: ${rel.qaNotes}',
                          style: GoogleFonts.inter(fontSize: 11, color: AppTheme.primaryMint),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _handleLeadDecision(rel, false, session),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: AppTheme.border(context)),
                                foregroundColor: AppTheme.sev1Critical,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Tolak'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _handleLeadDecision(rel, true, session),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryMint,
                                foregroundColor: const Color(0xFF0A0E17),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Setujui Rilis ✓', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Future<void> _handleLeadDecision(ReleaseRequest release, bool approved, UserSession session) async {
    if (release.id == null) return;
    await DatabaseHelper.instance.updateReleaseStatus(
      id: release.id!,
      status: approved ? 'approved' : 'rejected',
      approvedBy: session.displayName,
    );
    await _syncAndRefresh();
    if (!mounted) return;
    if (approved) {
      NotificationService.instance.showNotification(
        id: 300 + release.id!,
        title: '🎉 Rilis ${release.versionTag} Disetujui Lead',
        body: '${release.repoName} disetujui oleh ${session.displayName} dan disinkronkan ke cloud.',
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: approved ? AppTheme.primaryMint : AppTheme.sev1Critical,
        content: Text(
          approved ? 'Rilis ${release.versionTag} disetujui & disimpan!' : 'Rilis ${release.versionTag} ditolak.',
          style: TextStyle(color: approved ? const Color(0xFF0A0E17) : Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  // ==========================================
  // 2. TAMPILAN KHUSUS DEVELOPER (PROGRAMMER)
  // ==========================================
  Widget _buildDeveloperDashboard(BuildContext context, UserSession session) {
    final sync = OnlineSyncService.instance;
    final latestCommit = sync.recentCommits.isNotEmpty ? sync.recentCommits.first : null;
    final devNotes = _notes.take(3).toList();
    final myReleases = _releases.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'STATUS KODING & GITHUB COMMIT', AppTheme.roleDeveloper),
        const SizedBox(height: 10),
        _buildCard(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppTheme.primaryMint, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      latestCommit?.repoName.isNotEmpty == true
                          ? latestCommit!.repoName
                          : '${session.workspace} / ${session.selectedRepos.isNotEmpty ? session.selectedRepos.first : "main"}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 12,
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
                      'GitHub Live',
                      style: GoogleFonts.inter(fontSize: 10, color: AppTheme.primaryMint, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                latestCommit != null
                    ? latestCommit.message
                    : 'Menunggu sinkronisasi riwayat commit dari GitHub...',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.text(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                latestCommit != null
                    ? 'Commit #${latestCommit.sha} oleh ${latestCommit.author}'
                    : 'Repositori aktif: ${session.selectedRepos.join(", ")}',
                style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textMutedColor(context)),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showSubmitReleaseDialog(context, session),
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Ajukan Rilis Baru ke QA'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.roleDeveloper,
                    foregroundColor: const Color(0xFF0A0E17),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (myReleases.isNotEmpty) ...[
          const SizedBox(height: 20),
          _buildSectionTitle(context, 'STATUS PENGAJUAN RILIS TERBARU', AppTheme.roleQA),
          const SizedBox(height: 10),
          ...myReleases.map((rel) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildReleaseSummaryTile(context, rel),
              )),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _buildSectionTitle(context, 'CATATAN KERJA TERBARU (${_notes.length})', AppTheme.primaryMint),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => setState(() => _currentNavIndex = 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Kelola Semua',
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryMint),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppTheme.primaryMint),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildCard(
          context,
          child: devNotes.isEmpty
              ? Text(
                  'Belum ada catatan kerja. Buka tab Catatan Kerja untuk menambahkan.',
                  style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context)),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: devNotes
                      .map((n) => _buildTaskItem(context, '${n.title} (${n.priority})', n.status == 'done'))
                      .toList(),
                ),
        ),
      ],
    );
  }

  // ==========================================
  // 3. TAMPILAN KHUSUS QA ENGINEER (PENGUJI)
  // ==========================================
  Widget _buildQADashboard(BuildContext context, UserSession session) {
    final pendingReleases = _releases.where((r) => r.status == 'pending_qa').toList();
    final notesForQa = _notes.where((n) => n.status == 'ready_for_qa').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'ANTRIAN VERIFIKASI RILIS QA (${pendingReleases.length})', AppTheme.roleQA),
        const SizedBox(height: 10),
        if (pendingReleases.isEmpty)
          _buildCard(
            context,
            child: Text(
              'Belum ada pengajuan rilis baru dari Developer untuk diuji.',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context)),
            ),
          )
        else
          ...pendingReleases.map((rel) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildCard(
                  context,
                  borderColor: AppTheme.roleQA,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.roleQA.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${rel.repoName} · ${rel.versionTag}',
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.roleQA,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Siap Diuji',
                            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.primaryMint),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        rel.title,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.text(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rel.description.isNotEmpty
                            ? rel.description
                            : 'Diajukan oleh ${rel.submittedBy}',
                        style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context)),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _showQaRejectDialog(context, rel, session),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.sev1Critical),
                                foregroundColor: AppTheme.sev1Critical,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Ada Bug (Tolak)'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _handleQaApprove(rel, session),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.roleQA,
                                foregroundColor: const Color(0xFF0A0E17),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Lolos Uji QA ✓', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        const SizedBox(height: 20),
        _buildSectionTitle(context, 'CATATAN KERJA SIAP DIUJI (${notesForQa.length})', AppTheme.primaryMint),
        const SizedBox(height: 10),
        _buildCard(
          context,
          child: notesForQa.isEmpty
              ? Text(
                  'Tidak ada catatan kerja dengan status Siap Diuji QA.',
                  style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context)),
                )
              : Column(
                  children: notesForQa
                      .map((n) => _buildTaskItem(context, '${n.title} (${n.gitBranch})', false))
                      .toList(),
                ),
        ),
      ],
    );
  }

  Future<void> _handleQaApprove(ReleaseRequest rel, UserSession session) async {
    if (rel.id == null) return;
    await DatabaseHelper.instance.updateReleaseStatus(
      id: rel.id!,
      status: 'qa_passed',
      qaBy: session.displayName,
      qaNotes: 'Lolos verifikasi pengujian QA pada ${DateTime.now().toIso8601String().substring(0, 10)}.',
    );
    await _syncAndRefresh();
    if (!mounted) return;
    NotificationService.instance.showNotification(
      id: 200 + rel.id!,
      title: '✅ Rilis ${rel.versionTag} Lolos Uji QA',
      body: '${rel.repoName} diteruskan ke Lead untuk persetujuan rilis.',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppTheme.roleQA,
        content: Text(
          'Pengujian selesai! Diteruskan ke Lead & disinkronkan ke cloud.',
          style: TextStyle(color: Color(0xFF0A0E17), fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _showQaRejectDialog(BuildContext context, ReleaseRequest rel, UserSession session) {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface(ctx),
        title: Text('Laporkan Bug ke Developer', style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppTheme.text(ctx))),
        content: TextField(
          controller: notesCtrl,
          maxLines: 3,
          style: TextStyle(color: AppTheme.text(ctx)),
          decoration: InputDecoration(
            hintText: 'Jelaskan temuan bug yang perlu diperbaiki...',
            hintStyle: TextStyle(color: AppTheme.textMutedColor(ctx)),
            filled: true,
            fillColor: AppTheme.surfaceElevated(ctx),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.sev1Critical, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              if (rel.id == null) return;
              await DatabaseHelper.instance.updateReleaseStatus(
                id: rel.id!,
                status: 'qa_rejected',
                qaBy: session.displayName,
                qaNotes: notesCtrl.text.trim().isEmpty ? 'Ditemukan bug saat pengujian QA.' : notesCtrl.text.trim(),
              );
              await _syncAndRefresh();
            },
            child: const Text('Tolak & Kirim Catatan'),
          ),
        ],
      ),
    );
  }

  void _showSubmitReleaseDialog(BuildContext context, UserSession session) {
    final versionCtrl = TextEditingController(text: 'v1.3.0');
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedRepo = session.selectedRepos.isNotEmpty ? session.selectedRepos.first : 'devops-api';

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ajukan Rilis Baru ke QA',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text(modalCtx)),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: selectedRepo,
                dropdownColor: AppTheme.surfaceElevated(modalCtx),
                style: TextStyle(color: AppTheme.text(modalCtx)),
                decoration: InputDecoration(
                  labelText: 'Repositori Target',
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(modalCtx),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: (session.selectedRepos.isNotEmpty ? session.selectedRepos : ['devops-api'])
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedRepo = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: versionCtrl,
                style: GoogleFonts.jetBrainsMono(color: AppTheme.text(modalCtx), fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Tag Versi (misal: v1.3.0)',
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(modalCtx),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                style: GoogleFonts.inter(color: AppTheme.text(modalCtx), fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Judul Perubahan Rilis',
                  hintText: 'Contoh: Sinkronisasi Cloud & Fitur Notifikasi',
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(modalCtx),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                style: GoogleFonts.inter(color: AppTheme.text(modalCtx), fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Catatan Rilis untuk QA',
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(modalCtx),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.roleDeveloper,
                    foregroundColor: const Color(0xFF0A0E17),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty) return;
                    final rel = ReleaseRequest(
                      workspace: session.workspace,
                      repoName: selectedRepo,
                      versionTag: versionCtrl.text.trim().isEmpty ? 'v1.0.0' : versionCtrl.text.trim(),
                      title: titleCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                      submittedBy: '${session.displayName} (${session.role.title})',
                      status: 'pending_qa',
                      createdAt: DateTime.now().toIso8601String(),
                    );
                    await DatabaseHelper.instance.insertRelease(rel);
                    if (modalCtx.mounted) Navigator.pop(modalCtx);
                    await _syncAndRefresh();
                    NotificationService.instance.showNotification(
                      id: 105,
                      title: '🚀 Rilis ${rel.versionTag} Diajukan ke QA',
                      body: '${rel.repoName}: ${rel.title}',
                    );
                  },
                  child: const Text('Kirim Pengajuan Rilis', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReleaseSummaryTile(BuildContext context, ReleaseRequest rel) {
    Color badgeColor = AppTheme.roleQA;
    String badgeLabel = 'Menunggu QA';
    if (rel.status == 'qa_passed') {
      badgeColor = AppTheme.roleLead;
      badgeLabel = 'Lolos QA (Menunggu Lead)';
    } else if (rel.status == 'approved') {
      badgeColor = AppTheme.primaryMint;
      badgeLabel = 'Disetujui Rilis ✓';
    } else if (rel.status == 'qa_rejected' || rel.status == 'rejected') {
      badgeColor = AppTheme.sev1Critical;
      badgeLabel = 'Ditolak / Perlu Perbaikan';
    }

    return _buildCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${rel.repoName} ${rel.versionTag}',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badgeLabel,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: badgeColor),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(rel.title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text(context))),
          if (rel.qaNotes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Catatan: ${rel.qaNotes}', style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context))),
          ],
        ],
      ),
    );
  }

  Widget _buildOnlineSyncCard(BuildContext context) {
    final sync = OnlineSyncService.instance;
    final configured = sync.isBackendConfigured;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'SINKRONISASI CLOUD & BACKGROUND TASK', AppTheme.primaryMint),
        const SizedBox(height: 10),
        _buildCard(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: configured && sync.isOnline ? AppTheme.primaryMint : AppTheme.sev2Warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      configured
                          ? (sync.isOnline ? 'Supabase Cloud: Terhubung' : 'Supabase Cloud: Mode Offline')
                          : 'Supabase Cloud: Belum Dikonfigurasi',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.text(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                sync.lastSyncMessage,
                style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
              ),
              const SizedBox(height: 3),
              Text(
                'Terakhir sinkronisasi: ${sync.lastSyncTimeFormatted}',
                style: GoogleFonts.inter(fontSize: 10, color: AppTheme.textMutedColor(context)),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: sync.isSyncing ? null : _syncAndRefresh,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryMint,
                        foregroundColor: const Color(0xFF0A0E17),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            sync.isSyncing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0A0E17)),
                                  )
                                : const Icon(Icons.cloud_sync_rounded, size: 16),
                            const SizedBox(width: 6),
                            Text(sync.isSyncing ? 'Sinkron...' : 'Sinkron 2 Arah'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await BackgroundTaskService.instance.triggerImmediateSync();
                        await _refreshLocalData();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(OnlineSyncService.instance.lastSyncMessage),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppTheme.border(context)),
                        foregroundColor: AppTheme.text(context),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sync_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('Background Task'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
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
          'Untuk berganti peran (Lead / Developer / QA), Anda harus keluar dan masuk kembali.',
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

  Widget _buildSectionTitle(BuildContext context, String title, Color accent) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 4, height: 14, color: accent),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppTheme.textSubtle(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricBox(BuildContext context, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required Widget child, Color? borderColor}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppTheme.border(context), width: 1.2),
      ),
      child: child,
    );
  }

  Widget _buildTaskItem(BuildContext context, String title, bool isDone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(
            isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 16,
            color: isDone ? AppTheme.primaryMint : AppTheme.textMutedColor(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                decoration: isDone ? TextDecoration.lineThrough : null,
                color: isDone ? AppTheme.textMutedColor(context) : AppTheme.text(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(top: BorderSide(color: AppTheme.border(context))),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentNavIndex,
        onTap: (index) {
          setState(() => _currentNavIndex = index);
          if (index == 0) _refreshLocalData();
        },
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryMint,
        unselectedItemColor: AppTheme.textSubtle(context),
        selectedLabelStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 11),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.edit_note_rounded), label: 'Catatan Kerja'),
          BottomNavigationBarItem(icon: Icon(Icons.alarm_rounded), label: 'Pengingat'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_rounded), label: 'Pengaturan'),
        ],
      ),
    );
  }

  void _showCloudSyncModal(BuildContext context) {
    final sync = OnlineSyncService.instance;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryMint.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.cloud_sync_rounded, color: AppTheme.primaryMint, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Supabase Cloud Synchronization',
                          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text(ctx)),
                        ),
                        Text(
                          'PostgreSQL REST API & Android WorkManager',
                          style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(ctx)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 20, color: AppTheme.textSubtle(ctx)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated(ctx),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border(ctx)),
                ),
                child: Column(
                  children: [
                    _buildModalRow(ctx, 'Backend Supabase', sync.isBackendConfigured ? 'Terkonfigurasi ✓' : 'Belum Diatur'),
                    const SizedBox(height: 8),
                    _buildModalRow(ctx, 'Status Jaringan', sync.isOnline ? 'Online' : 'Offline'),
                    const SizedBox(height: 8),
                    _buildModalRow(ctx, 'Terakhir Sinkron', sync.lastSyncTimeFormatted),
                    const SizedBox(height: 8),
                    _buildModalRow(ctx, 'Data Tersinkron', '${sync.syncedItemCount} Item'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    if (!sync.isBackendConfigured) {
                      setState(() => _currentNavIndex = 3);
                      return;
                    }
                    await _syncAndRefresh();
                  },
                  icon: Icon(sync.isBackendConfigured ? Icons.refresh_rounded : Icons.settings_rounded, size: 16),
                  label: Text(sync.isBackendConfigured ? 'Sinkron 2 Arah Sekarang' : 'Atur URL & Key di Pengaturan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryMint,
                    foregroundColor: const Color(0xFF0A0E17),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModalRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSubtle(context))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.text(context)),
          ),
        ),
      ],
    );
  }
}
