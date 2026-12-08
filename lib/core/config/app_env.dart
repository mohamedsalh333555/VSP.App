/// Compile-time configuration shared by both isolated VSP builds.
class AppEnv {
  static const String productionProjectRef = 'mktqkddbcddrxjxabdua';
  static const String demoProjectRef = 'vtwgqyxglevcsxwdmhop';
  static const String environment = String.fromEnvironment('VSP_ENVIRONMENT');

  static bool get isDemo => environment == 'demo';
  static String get oauthRedirectScheme =>
      isDemo ? 'io.supabase.fluttervsp.staging' : 'io.supabase.fluttervsp';
  static String get appLinkScheme => isDemo ? 'vspapp-demo' : 'vspapp';

  /// Exact project binding; no production fallback for a missing demo define.
  static String validateSupabaseUrl(String target, String value) {
    final project = switch (target) {
      'production' => productionProjectRef,
      'demo' => demoProjectRef,
      _ => throw StateError('Set VSP_ENVIRONMENT to production or demo'),
    };
    final expected = 'https://$project.supabase.co';
    if (value != expected && value != '$expected/') {
      throw StateError('Supabase URL does not match VSP_ENVIRONMENT');
    }
    return expected;
  }

  static const String _defaultPaymobPublicKey = 'egy_pk_test_NO6ul8ku1EsmWTuXrnz6l0CHnY0c90dx';
  static const String _defaultGoogleWebClientId =
      '860837572098-uad28p5kb2n567utmk382ogqorpn6vid.apps.googleusercontent.com';
  static const String _defaultGoogleIosClientId =
      '860837572098-2uv3tlten0tq4tp4ff7g0d79dmi94qnk.apps.googleusercontent.com';

  static String get supabaseUrl =>
      validateSupabaseUrl(environment, const String.fromEnvironment('SUPABASE_URL'));

  static String get supabaseAnonKey {
    const value = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (value.isEmpty || value.startsWith('sb_secret_')) {
      throw StateError('A public Supabase key is required');
    }
    return value;
  }

  static String get paymobPublicKey {
    if (isDemo) {
      return const String.fromEnvironment('PAYMOB_PUBLIC_KEY',
          defaultValue: 'demo_payments_disabled');
    }
    const value = String.fromEnvironment('PAYMOB_PUBLIC_KEY', defaultValue: _defaultPaymobPublicKey);
    return value.isNotEmpty ? value : _defaultPaymobPublicKey;
  }

  static String? get googleWebClientId {
    if (isDemo) return null;
    const value = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    return value.isNotEmpty ? value : _defaultGoogleWebClientId;
  }

  static String? get googleIosClientId {
    if (isDemo) return null;
    const value = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
    return value.isNotEmpty ? value : _defaultGoogleIosClientId;
  }
}
