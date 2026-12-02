import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/github_service.dart';
import '../models/user_session.dart';
import 'workspace_selection_screen.dart';
import 'role_selection_screen.dart';

class GitHubAuthScreen extends StatefulWidget {
  const GitHubAuthScreen({super.key});

  @override
  State<GitHubAuthScreen> createState() => _GitHubAuthScreenState();
}

class _GitHubAuthScreenState extends State<GitHubAuthScreen> {
  final _tokenController = TextEditingController();
  bool _isLoading = false;
  bool _obscureToken = true;
  String? _errorMessage;

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _authorizeWithGitHub() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _errorMessage = 'Masukkan Personal Access Token (PAT) GitHub Anda terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await GitHubService.instance.verifyTokenAndFetchProfile(token);

    if (!mounted) return;

    if (!result.success || result.profile == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = result.errorMessage ?? 'Gagal memverifikasi token GitHub.';
      });
      return;
    }

    final profile = result.profile!;
    await UserSession.instance.signIn(
      username: profile.login,
      displayName: profile.name,
      avatarUrl: profile.avatarUrl,
      role: UserRole.developer,
      token: token,
      isDemo: false,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const WorkspaceSelectionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(
          'GitHub Authorization',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppTheme.text(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppTheme.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated(context),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.border(context)),
                      ),
                      child: const Icon(
                        Icons.terminal_rounded,
                        color: AppTheme.primaryMint,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GitHub Live API Auth',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.text(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Terverifikasi langsung melalui api.github.com/user',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.textSubtle(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Permission Scopes
              Text(
                'IZIN YANG DIGUNAKAN',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppTheme.textMutedColor(context),
                ),
              ),
              const SizedBox(height: 10),
              _buildScopeItem(
                context,
                icon: Icons.person_outline_rounded,
                title: 'Profil & Avatar GitHub Asli',
                subtitle: 'Mengidentifikasi akun Anda secara nyata (read:user)',
              ),
              const SizedBox(height: 10),
              _buildScopeItem(
                context,
                icon: Icons.alt_route_rounded,
                title: 'Repositori, Organisasi & Riwayat Commit',
                subtitle: 'Memilih repositori tim & melacak push terakhir (repo / read:org)',
              ),
              const SizedBox(height: 24),

              // Personal Access Token Input
              Text(
                'GITHUB PERSONAL ACCESS TOKEN',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppTheme.textMutedColor(context),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _tokenController,
                      obscureText: _obscureToken,
                      style: GoogleFonts.jetBrainsMono(color: AppTheme.text(context), fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'Personal Access Token (ghp_... / github_pat_...)',
                        labelStyle: GoogleFonts.inter(color: AppTheme.textSubtle(context), fontSize: 12),
                        hintText: 'Tempel token GitHub Anda di sini',
                        hintStyle: GoogleFonts.inter(color: AppTheme.textMutedColor(context), fontSize: 12),
                        prefixIcon: const Icon(Icons.key_rounded, size: 18, color: AppTheme.primaryMint),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureToken ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                            size: 18,
                            color: AppTheme.textSubtle(context),
                          ),
                          onPressed: () => setState(() => _obscureToken = !_obscureToken),
                        ),
                        filled: true,
                        fillColor: AppTheme.surfaceElevated(context),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: AppTheme.border(context)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: AppTheme.border(context)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppTheme.primaryMint),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Cara buat Token: GitHub.com -> Settings -> Developer settings -> Personal access tokens -> Tokens (classic) -> centang scope repo & read:org.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.4,
                        color: AppTheme.textSubtle(context),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.sev1Critical.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.sev1Critical.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.inter(fontSize: 12, color: AppTheme.sev1Critical, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Authorize Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _authorizeWithGitHub,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryMint,
                    foregroundColor: const Color(0xFF0A0E17),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Color(0xFF0A0E17),
                          ),
                        )
                      : Text(
                          'Verifikasi & Masuk ke GitHub',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RoleSelectionScreen(isDirectDemo: true),
                      ),
                    );
                  },
                  child: Text(
                    'Atau gunakan Mode Demo Lokal (tanpa token)',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.textSubtle(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScopeItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppTheme.primaryMint),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.text(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppTheme.textSubtle(context),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.check_circle_rounded, size: 18, color: AppTheme.primaryMint),
        ],
      ),
    );
  }
}
