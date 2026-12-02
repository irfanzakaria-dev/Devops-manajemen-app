import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/online_sync_service.dart';
import '../models/user_session.dart';
import '../../home/presentation/role_dashboard_preview.dart';

class RoleSelectionScreen extends StatefulWidget {
  final bool isDirectDemo;
  const RoleSelectionScreen({super.key, this.isDirectDemo = false});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole _selectedRole = UserRole.developer;
  bool _isEntering = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = UserSession.instance.role;
  }

  Future<void> _confirmRole() async {
    setState(() => _isEntering = true);

    if (widget.isDirectDemo) {
      await UserSession.instance.signIn(
        username: _selectedRole == UserRole.lead
            ? 'alexmorgan'
            : _selectedRole == UserRole.developer
                ? 'sarahchen'
                : 'rakapratama',
        displayName: _selectedRole == UserRole.lead
            ? 'Alex Morgan'
            : _selectedRole == UserRole.developer
                ? 'Sarah Chen'
                : 'Raka Pratama',
        role: _selectedRole,
        isDemo: true,
      );
      await UserSession.instance.setWorkspaceAndRepos('acme-platform', ['devops-api', 'mobile-client']);
    } else {
      await UserSession.instance.setRole(_selectedRole);
    }

    // Daftarkan anggota & sinkronkan workspace ke Supabase (jika terkonfigurasi)
    await OnlineSyncService.instance.syncAll();

    if (!mounted) return;
    setState(() => _isEntering = false);
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const RoleDashboardPreview(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(
          widget.isDirectDemo ? 'Demo Pemilihan Peran' : 'Pilih Peran Tim',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppTheme.text(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppTheme.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AKSES WORKSPACE',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: AppTheme.primaryMint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih Peran DevOps Anda',
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Peran Anda akan tersinkron ke tim pada workspace yang sama untuk alur estafet tugas & rilis.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.textSubtle(context),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildRoleCard(
                      context,
                      role: UserRole.lead,
                      title: 'Lead / Engineering Manager',
                      badge: 'LEAD',
                      badgeColor: AppTheme.roleLead,
                      icon: Icons.shield_rounded,
                      permissions: [
                        'Meninjau & menyetujui pengajuan rilis ke produksi',
                        'Memantau anggota tim online & progres tugas',
                        'Mengelola persetujuan akhir estafet kerja',
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildRoleCard(
                      context,
                      role: UserRole.developer,
                      title: 'Software Developer',
                      badge: 'DEVELOPER',
                      badgeColor: AppTheme.roleDeveloper,
                      icon: Icons.code_rounded,
                      permissions: [
                        'Memantau riwayat commit GitHub repositori pilihan',
                        'Mengajukan rilis baru ke QA Engineer',
                        'Mencatat log tugas & sinkronisasi SQLite + Cloud',
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildRoleCard(
                      context,
                      role: UserRole.qa,
                      title: 'QA / Test Engineer',
                      badge: 'QA ENGINEER',
                      badgeColor: AppTheme.roleQA,
                      icon: Icons.fact_check_rounded,
                      permissions: [
                        'Memverifikasi pengajuan rilis dari Developer',
                        'Meloloskan uji QA atau mengembalikan catatan bug',
                        'Memvalidasi catatan kerja yang siap diuji',
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.surface(context),
                border: Border(top: BorderSide(color: AppTheme.border(context))),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isEntering ? null : _confirmRole,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryMint,
                    foregroundColor: const Color(0xFF0A0E17),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isEntering
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF0A0E17)),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Masuk Workspace sebagai ${_selectedRole.title} →',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required UserRole role,
    required String title,
    required String badge,
    required Color badgeColor,
    required IconData icon,
    required List<String> permissions,
  }) {
    final isSelected = _selectedRole == role;

    return GestureDetector(
      onTap: () => setState(() => _selectedRole = role),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.surfaceElevated(context) : AppTheme.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? badgeColor : AppTheme.border(context),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: badgeColor.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: badgeColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.text(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: isSelected ? badgeColor : AppTheme.textMutedColor(context),
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: AppTheme.border(context), height: 1),
            const SizedBox(height: 12),
            ...permissions.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.arrow_right_rounded, size: 18, color: badgeColor),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        p,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSubtle(context),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
