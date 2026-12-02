import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupabaseConfig extends ChangeNotifier {
  static final SupabaseConfig instance = SupabaseConfig._internal();
  SupabaseConfig._internal();

  // Project URL & Publishable Key (AMAN untuk sisi client/mobile).
  // JANGAN PERNAH menaruh sb_secret_* di aplikasi client!
  static const String _defaultUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://zprqyqwnorzqigvcunho.supabase.co',
  );
  static const String _defaultAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_7On8WI7WV50qVKf0ubo_BQ_1ynkQEGi',
  );

  String _url = _defaultUrl;
  String _anonKey = _defaultAnonKey;

  String get url => _url;
  String get anonKey => _anonKey;

  bool get isConfigured =>
      _url.trim().startsWith('https://') && _anonKey.trim().length > 20;

  static String normalizeUrl(String rawUrl) {
    var clean = rawUrl.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.endsWith('/rest/v1')) {
      clean = clean.substring(0, clean.length - '/rest/v1'.length);
    }
    return clean;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('supabase_url')?.trim() ?? '';
    final savedKey = prefs.getString('supabase_anon_key')?.trim() ?? '';

    _url = savedUrl.isNotEmpty ? normalizeUrl(savedUrl) : _defaultUrl;
    _anonKey = savedKey.isNotEmpty ? savedKey : _defaultAnonKey;
    notifyListeners();
  }

  Future<void> saveCredentials({
    required String url,
    required String anonKey,
  }) async {
    _url = normalizeUrl(url);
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

  /// Supabase Publishable Key (`sb_publishable_...`) dikirim di header `apikey` saja
  /// (bukan JWT sehingga tidak dikirim sebagai `Authorization: Bearer`).
  /// Legacy JWT anon key (`eyJ...`) dikirim di kedua header.
  static Map<String, String> buildHeaders(
    String key, {
    bool returnRepresentation = false,
    bool mergeDuplicates = false,
  }) {
    final cleanKey = key.trim();
    final prefers = <String>[];
    if (returnRepresentation) prefers.add('return=representation');
    if (mergeDuplicates) prefers.add('resolution=merge-duplicates');

    final isJwt = cleanKey.startsWith('eyJ') && cleanKey.split('.').length == 3;

    return {
      'apikey': cleanKey,
      if (isJwt) 'Authorization': 'Bearer $cleanKey',
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
      if (prefers.isNotEmpty) 'Prefer': prefers.join(','),
    };
  }

  Map<String, String> headers({
    bool returnRepresentation = false,
    bool mergeDuplicates = false,
  }) =>
      buildHeaders(
        _anonKey,
        returnRepresentation: returnRepresentation,
        mergeDuplicates: mergeDuplicates,
      );
}
