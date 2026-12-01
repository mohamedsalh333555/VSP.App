/// Isolated staging demo build. Never falls back to production.
class AppEnv {
  static const bool isDemo = true;
  static String get supabaseUrl => 'https://vtwgqyxglevcsxwdmhop.supabase.co';
  static String get supabaseAnonKey => 'sb_publishable_PZazWl2p0qR5lsqh6jr83A_cq-ov516';
  static String get paymobPublicKey => 'demo_payments_disabled';
  static String? get googleWebClientId => null;
  static String? get googleIosClientId => null;
  static String get oauthRedirectScheme => 'io.supabase.fluttervsp.staging';
}
