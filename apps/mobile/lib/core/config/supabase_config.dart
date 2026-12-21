/// Public Supabase client configuration matching `apps/web/src/lib/supabase.js`.
/// Overridable at build time via `--dart-define=SUPABASE_URL=...` and
/// `--dart-define=SUPABASE_ANON_KEY=...`. Never embed `service_role` keys here.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String _defaultUrl = 'https://inmiuzftffuywbvnmrzx.supabase.co';
  static const String _defaultAnonKey =
      'sb_publishable_hP-vs2uK9EfrZVM2_Crudg_htV3tpci';

  static String get url {
    const envUrl = String.fromEnvironment('SUPABASE_URL');
    final cleaned = envUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return cleaned.isEmpty ? _defaultUrl : cleaned;
  }

  static String get anonKey {
    const envKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    final cleaned = envKey.trim();
    return cleaned.isEmpty ? _defaultAnonKey : cleaned;
  }

  static bool get isValid {
    final u = url.toLowerCase();
    final k = anonKey;
    if (u.isEmpty || k.isEmpty) return false;
    if (!u.startsWith('https://')) return false;
    if (k.startsWith('sb_secret_')) return false;
    return true;
  }
}
