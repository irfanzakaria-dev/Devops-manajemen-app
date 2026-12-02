import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class GitHubProfile {
  final String login;
  final String name;
  final String avatarUrl;
  final String? email;
  final int publicRepos;

  GitHubProfile({
    required this.login,
    required this.name,
    required this.avatarUrl,
    this.email,
    required this.publicRepos,
  });
}

class GitHubWorkspaceItem {
  final String id;
  final String name;
  final int repoCount;
  final bool isOrg;
  final String status;

  GitHubWorkspaceItem({
    required this.id,
    required this.name,
    required this.repoCount,
    required this.isOrg,
    required this.status,
  });
}

class GitHubRepoItem {
  final String name;
  final String fullName;
  final String owner;
  final String defaultBranch;
  final String language;
  final bool isPrivate;

  GitHubRepoItem({
    required this.name,
    required this.fullName,
    required this.owner,
    required this.defaultBranch,
    required this.language,
    required this.isPrivate,
  });
}

class GitHubCommitItem {
  final String sha;
  final String message;
  final String author;
  final String date;
  final String repoName;

  GitHubCommitItem({
    required this.sha,
    required this.message,
    required this.author,
    required this.date,
    this.repoName = '',
  });

  factory GitHubCommitItem.fromJson(Map<String, dynamic> json, {String repoName = ''}) {
    final commit = json['commit'] as Map<String, dynamic>? ?? {};
    final authorObj = commit['author'] as Map<String, dynamic>? ?? {};
    final rawSha = (json['sha'] ?? '').toString();
    return GitHubCommitItem(
      sha: rawSha.length > 7 ? rawSha.substring(0, 7) : rawSha,
      message: (commit['message'] ?? 'Komit tanpa pesan').toString().split('\n').first,
      author: (authorObj['name'] ?? 'DevOps Engineer').toString(),
      date: (authorObj['date'] ?? '').toString(),
      repoName: repoName,
    );
  }
}

class GitHubAuthResult {
  final bool success;
  final GitHubProfile? profile;
  final String? errorMessage;

  GitHubAuthResult({required this.success, this.profile, this.errorMessage});
}

class GitHubWorkspaceData {
  final List<GitHubWorkspaceItem> workspaces;
  final List<GitHubRepoItem> repositories;

  GitHubWorkspaceData({required this.workspaces, required this.repositories});
}

class GitHubService {
  static final GitHubService instance = GitHubService._internal();
  GitHubService._internal();

  Map<String, String> _headers(String? token) {
    return {
      'Accept': 'application/vnd.github.v3+json',
      if (token != null && token.trim().isNotEmpty)
        'Authorization': 'Bearer ${token.trim()}',
    };
  }

  Future<GitHubAuthResult> verifyTokenAndFetchProfile(String token) async {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) {
      return GitHubAuthResult(
        success: false,
        errorMessage: 'Personal Access Token wajib diisi untuk autentikasi GitHub asli.',
      );
    }

    try {
      final response = await http
          .get(Uri.parse('https://api.github.com/user'), headers: _headers(cleanToken))
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final login = (data['login'] ?? '').toString();
        final name = (data['name'] ?? '').toString().trim();
        return GitHubAuthResult(
          success: true,
          profile: GitHubProfile(
            login: login,
            name: name.isNotEmpty ? name : login,
            avatarUrl: (data['avatar_url'] ?? '').toString(),
            email: data['email']?.toString(),
            publicRepos: (data['public_repos'] as num?)?.toInt() ?? 0,
          ),
        );
      } else if (response.statusCode == 401) {
        return GitHubAuthResult(
          success: false,
          errorMessage: 'Token GitHub tidak valid atau sudah kedaluwarsa (HTTP 401).',
        );
      } else {
        return GitHubAuthResult(
          success: false,
          errorMessage: 'Gagal memverifikasi token ke GitHub (HTTP ${response.statusCode}).',
        );
      }
    } on SocketException {
      return GitHubAuthResult(
        success: false,
        errorMessage: 'Tidak ada koneksi internet untuk menghubungi GitHub API.',
      );
    } catch (e) {
      return GitHubAuthResult(
        success: false,
        errorMessage: 'Terjadi kesalahan saat menghubungi GitHub: $e',
      );
    }
  }

  Future<GitHubWorkspaceData> fetchWorkspacesAndRepos({
    required String username,
    required String token,
  }) async {
    final headers = _headers(token);
    final workspaces = <GitHubWorkspaceItem>[];
    final repositories = <GitHubRepoItem>[];

    try {
      // 1. Ambil daftar repository user (termasuk private jika token punya scope repo)
      final repoRes = await http
          .get(
            Uri.parse('https://api.github.com/user/repos?sort=updated&per_page=30&affiliation=owner,collaborator,organization_member'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 12));

      if (repoRes.statusCode == 200) {
        final list = jsonDecode(repoRes.body) as List<dynamic>;
        for (final raw in list) {
          final item = raw as Map<String, dynamic>;
          final ownerObj = item['owner'] as Map<String, dynamic>? ?? {};
          final ownerLogin = (ownerObj['login'] ?? username).toString();
          repositories.add(
            GitHubRepoItem(
              name: (item['name'] ?? '').toString(),
              fullName: (item['full_name'] ?? '').toString(),
              owner: ownerLogin,
              defaultBranch: (item['default_branch'] ?? 'main').toString(),
              language: (item['language'] ?? 'Code').toString(),
              isPrivate: item['private'] == true,
            ),
          );
        }
      }

      // 2. Hitung jumlah repo per owner (personal + organisasi)
      final personalRepos = repositories.where((r) => r.owner.toLowerCase() == username.toLowerCase()).length;
      workspaces.add(
        GitHubWorkspaceItem(
          id: username,
          name: username,
          repoCount: personalRepos,
          isOrg: false,
          status: 'Personal Account',
        ),
      );

      final orgRes = await http
          .get(Uri.parse('https://api.github.com/user/orgs'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (orgRes.statusCode == 200) {
        final orgs = jsonDecode(orgRes.body) as List<dynamic>;
        for (final rawOrg in orgs) {
          final org = rawOrg as Map<String, dynamic>;
          final orgLogin = (org['login'] ?? '').toString();
          if (orgLogin.isEmpty) continue;
          final orgCount = repositories.where((r) => r.owner.toLowerCase() == orgLogin.toLowerCase()).length;
          workspaces.add(
            GitHubWorkspaceItem(
              id: orgLogin,
              name: orgLogin,
              repoCount: orgCount,
              isOrg: true,
              status: 'Organization',
            ),
          );
        }
      }
    } catch (_) {
      // Abaikan jika gagal sebagian; akan ditangani di UI fallback
    }

    return GitHubWorkspaceData(workspaces: workspaces, repositories: repositories);
  }

  Future<List<GitHubCommitItem>> fetchCommits({
    required String owner,
    required String repo,
    String? token,
  }) async {
    try {
      final url = Uri.parse('https://api.github.com/repos/$owner/$repo/commits?per_page=5');
      final response = await http
          .get(url, headers: _headers(token))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .map((item) => GitHubCommitItem.fromJson(item as Map<String, dynamic>, repoName: '$owner/$repo'))
            .toList();
      }
    } catch (_) {
      // Fallback ditangani pemanggil
    }
    return [];
  }
}
