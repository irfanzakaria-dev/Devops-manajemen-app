import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole {
  lead('Lead', 'Engineering Lead', 'Full oversight, deploy approvals, on-call manager'),
  developer('Developer', 'Software Engineer', 'Code commits, deploy requests, work logs'),
  qa('QA Engineer', 'QA / Test Engineer', 'Test verification, bug reports, release sign-offs');

  final String title;
  final String label;
  final String description;
  const UserRole(this.title, this.label, this.description);
}

class UserSession extends ChangeNotifier {
  static final UserSession instance = UserSession._internal();
  UserSession._internal();

  bool _isAuthenticated = false;
  bool _isDemoMode = false;
  String _username = 'sarahchen';
  String _displayName = 'Sarah Chen';
  String _avatarUrl = '';
  UserRole _role = UserRole.developer;
  String _workspace = 'acme-platform';
  List<String> _selectedRepos = ['devops-api', 'mobile-client'];
  String _githubToken = '';

  bool get isAuthenticated => _isAuthenticated;
  bool get isDemoMode => _isDemoMode;
  bool get hasGithubToken => _githubToken.trim().isNotEmpty;
  String get username => _username;
  String get displayName => _displayName;
  String get avatarUrl => _avatarUrl;
  UserRole get role => _role;
  String get workspace => _workspace;
  List<String> get selectedRepos => _selectedRepos;
  String get githubToken => _githubToken;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isAuthenticated = prefs.getBool('is_authenticated') ?? false;
    _isDemoMode = prefs.getBool('is_demo_mode') ?? false;
    _username = prefs.getString('username') ?? 'sarahchen';
    _displayName = prefs.getString('display_name') ?? 'Sarah Chen';
    _avatarUrl = prefs.getString('avatar_url') ?? '';
    _workspace = prefs.getString('workspace') ?? 'acme-platform';
    _githubToken = prefs.getString('github_token') ?? '';
    _selectedRepos = prefs.getStringList('selected_repos') ?? ['devops-api', 'mobile-client'];

    final roleString = prefs.getString('user_role') ?? 'developer';
    _role = UserRole.values.firstWhere(
      (r) => r.name == roleString,
      orElse: () => UserRole.developer,
    );
    notifyListeners();
  }

  Future<void> signIn({
    required String username,
    required String displayName,
    required UserRole role,
    String avatarUrl = '',
    String? token,
    bool isDemo = false,
  }) async {
    _isAuthenticated = true;
    _isDemoMode = isDemo;
    _username = username;
    _displayName = displayName;
    _avatarUrl = avatarUrl;
    _role = role;
    _githubToken = token ?? '';

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_authenticated', true);
    await prefs.setBool('is_demo_mode', _isDemoMode);
    await prefs.setString('username', _username);
    await prefs.setString('display_name', _displayName);
    await prefs.setString('avatar_url', _avatarUrl);
    await prefs.setString('user_role', _role.name);
    await prefs.setString('workspace', _workspace);
    await prefs.setString('github_token', _githubToken);

    notifyListeners();
  }

  Future<void> setRole(UserRole newRole) async {
    _role = newRole;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', _role.name);
    notifyListeners();
  }

  Future<void> setWorkspaceAndRepos(String workspace, List<String> repos) async {
    _workspace = workspace;
    _selectedRepos = repos;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('workspace', workspace);
    await prefs.setStringList('selected_repos', repos);
    notifyListeners();
  }

  Future<void> signOut() async {
    _isAuthenticated = false;
    _isDemoMode = false;
    _githubToken = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('is_authenticated');
    await prefs.remove('is_demo_mode');
    await prefs.remove('github_token');
    notifyListeners();
  }
}
