import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/github_service.dart';
import '../models/user_session.dart';
import 'role_selection_screen.dart';

class WorkspaceSelectionScreen extends StatefulWidget {
  const WorkspaceSelectionScreen({super.key});

  @override
  State<WorkspaceSelectionScreen> createState() => _WorkspaceSelectionScreenState();
}

class _WorkspaceSelectionScreenState extends State<WorkspaceSelectionScreen> {
  String _selectedWorkspace = UserSession.instance.username;
  final Set<String> _selectedRepos = {};
  bool _isLoading = true;

  List<GitHubWorkspaceItem> _workspaces = [];
  List<GitHubRepoItem> _allRepos = [];

  @override
  void initState() {
    super.initState();
    _loadGitHubWorkspaces();
  }

  Future<void> _loadGitHubWorkspaces() async {
    final session = UserSession.instance;
    if (session.hasGithubToken) {
      final data = await GitHubService.instance.fetchWorkspacesAndRepos(
        username: session.username,
        token: session.githubToken,
      );

      if (!mounted) return;
      if (data.workspaces.isNotEmpty) {
        setState(() {
          _workspaces = data.workspaces;
          _allRepos = data.repositories;
          _selectedWorkspace = _workspaces.first.id;
          final matching = _filteredRepos;
          if (matching.isNotEmpty) {
            _selectedRepos.add(matching.first.name);
          } else if (_allRepos.isNotEmpty) {
            _selectedRepos.add(_allRepos.first.name);
          }
          _isLoading = false;
        });
        return;
      }
    }

    // Fallback bila token tidak punya akses repo/offline
    if (!mounted) return;
    setState(() {
      _workspaces = [
        GitHubWorkspaceItem(
          id: session.username,
          name: session.username,
          repoCount: 1,
          isOrg: false,
          status: 'Personal Workspace',
        ),
        GitHubWorkspaceItem(
          id: 'acme-platform',
          name: 'acme-platform',
          repoCount: 2,
          isOrg: true,
          status: 'Team Workspace',
        ),
      ];
      _allRepos = [
        GitHubRepoItem(
          name: 'Devops-manajemen-app',
          fullName: 'irfanzakaria-dev/Devops-manajemen-app',
          owner: session.username,
          defaultBranch: 'main',
          language: 'Dart / Flutter',
          isPrivate: false,
        ),
        GitHubRepoItem(
          name: 'devops-api',
          fullName: 'acme-platform/devops-api',
          owner: 'acme-platform',
          defaultBranch: 'main',
          language: 'TypeScript',
          isPrivate: false,
        ),
      ];
      _selectedWorkspace = _workspaces.first.id;
      _selectedRepos.add(_allRepos.first.name);
      _isLoading = false;
    });
  }

  List<GitHubRepoItem> get _filteredRepos {
    final byOwner = _allRepos
        .where((r) => r.owner.toLowerCase() == _selectedWorkspace.toLowerCase())
        .toList();
    return byOwner.isNotEmpty ? byOwner : _allRepos;
  }

  void _continue() async {
    await UserSession.instance.setWorkspaceAndRepos(
      _selectedWorkspace,
      _selectedRepos.toList(),
    );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const RoleSelectionScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleRepos = _filteredRepos;

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bg(context),
        title: Text(
          'Pilih Workspace & Repo',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppTheme.text(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppTheme.text(context)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: AppTheme.primaryMint),
                    SizedBox(height: 12),
                    Text('Memuat organisasi & repositori dari GitHub...'),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated(context),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.border(context)),
                            ),
                            child: Row(
                              children: [
                                if (UserSession.instance.avatarUrl.isNotEmpty)
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundImage: NetworkImage(UserSession.instance.avatarUrl),
                                  )
                                else
                                  const Icon(Icons.verified_user_rounded, size: 16, color: AppTheme.primaryMint),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'TERHUBUNG SEBAGAI @${UserSession.instance.username}',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.text(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'WORKSPACE / ORGANISASI TIM',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: AppTheme.textMutedColor(context),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._workspaces.map((ws) {
                            final isSelected = _selectedWorkspace == ws.id;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: AppTheme.surface(context),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: isSelected ? AppTheme.primaryMint : AppTheme.border(context),
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  onTap: () {
                                    setState(() {
                                      _selectedWorkspace = ws.id;
                                      final nextRepos = _filteredRepos;
                                      if (nextRepos.isNotEmpty) {
                                        _selectedRepos
                                          ..clear()
                                          ..add(nextRepos.first.name);
                                      }
                                    });
                                  },
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceElevated(context),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      ws.isOrg ? Icons.business_center_rounded : Icons.person_rounded,
                                      size: 20,
                                      color: isSelected ? AppTheme.primaryMint : AppTheme.textSubtle(context),
                                    ),
                                  ),
                                  title: Text(
                                    ws.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppTheme.text(context),
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${ws.repoCount} repositories · ${ws.status}',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppTheme.textSubtle(context),
                                    ),
                                  ),
                                  trailing: isSelected
                                      ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryMint, size: 20)
                                      : Icon(Icons.radio_button_unchecked_rounded, color: AppTheme.textMutedColor(context), size: 20),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 24),
                          Text(
                            'REPOSITORI YANG DIPANTAU',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: AppTheme.textMutedColor(context),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...visibleRepos.map((repo) {
                            final isChecked = _selectedRepos.contains(repo.name);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: AppTheme.surface(context),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isChecked
                                        ? AppTheme.primaryMint.withValues(alpha: 0.5)
                                        : AppTheme.border(context),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: CheckboxListTile(
                                  value: isChecked,
                                  activeColor: AppTheme.primaryMint,
                                  checkColor: const Color(0xFF0A0E17),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedRepos.add(repo.name);
                                      } else if (_selectedRepos.length > 1) {
                                        _selectedRepos.remove(repo.name);
                                      }
                                    });
                                  },
                                  title: Text(
                                    repo.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppTheme.text(context),
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${repo.defaultBranch} · ${repo.language} · ${repo.isPrivate ? "Private" : "Public"}',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSubtle(context)),
                                  ),
                                ),
                              ),
                            );
                          }),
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
                        onPressed: _selectedRepos.isEmpty ? null : _continue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryMint,
                          foregroundColor: const Color(0xFF0A0E17),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Pantau ${_selectedRepos.length} Repositori →',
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
}
