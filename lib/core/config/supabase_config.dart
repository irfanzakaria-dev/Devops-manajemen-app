import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupabaseConfig extends ChangeNotifier {
  static final SupabaseConfig instance = SupabaseConfig._internal();
  SupabaseConfig._internal();

  // Opsional: bisa diisi via --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  // atau langsung diset melalui menu Pengaturan -> Backend Cloud (Supabase) di aplikasi.
  static const String _defaultUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String _defaultAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  String _url = _defaultUrl;
  String _anonKey = _defaultAnonKey;

  String get url => _url;
  String get anonKey => _anonKey;

  bool get isConfigured =>
      _url.trim().startsWith('https://') && _anonKey.trim().length > 20;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('supabase_url')?.trim() ?? '';
    final savedKey = prefs.getString('supabase_anon_key')?.trim() ?? '';

    _url = savedUrl.isNotEmpty ? savedUrl : _defaultUrl;
    _anonKey = savedKey.isNotEmpty ? savedKey : _defaultAnonKey;
    notifyListeners();
  }

  Future<void> saveCredentials({
    required String url,
    required String anonKey,
  }) async {
    var cleanUrl = url.trim();
    if (cleanUrl.endsWith('/')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }
    _url = cleanUrl;
    _anonKey = anonKey.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('supabase_url', _url);
    await prefs.setString('supabase_anon_key', _anonKey);
    notifyListeners();
  }

  Future<void> clearCredentials() async {
    _url = _defaultUrl;
    _anonKey = _defaultAnonKey;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('supabase_url');
    await prefs.remove('supabase_anon_key');
    notifyListeners();
  }

  Uri restUri(String table, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$_url/rest/v1/$table');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> headers({
    bool returnRepresentation = false,
    bool mergeDuplicates = false,
  }) {
    final prefers = <String>[];
    if (returnRepresentation) prefers.add('return=representation');
    if (mergeDuplicates) prefers.add('resolution=merge-duplicates');

    return {
      'apikey': _anonKey,
      'Authorization': 'Bearer $_anonKey',
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
      if (prefers.isNotEmpty) 'Prefer': prefers.join(','),
    };
  }
}
