import 'package:flutter/services.dart' show appFlavor;

/// The two Android flavors share Dart code but never share data endpoints.
class AppEnv {
  static const String _defaultSupabaseUrl = 'https://mktqkddbcddrxjxabdua.supabase.co';
  static const String _defaultSupabaseAnonKey = 'sb_publishable_ht3eLKZoEiQ49hh413Yfgw_E-S4k3-k';
  static const String _defaultPaymobPublicKey = 'egy_pk_test_NO6ul8ku1EsmWTuXrnz6l0CHnY0c90dx';
  static const String _defaultGoogleWebClientId =
      '860837572098-uad28p5kb2n567utmk382ogqorpn6vid.apps.googleusercontent.com';
  static const String _defaultGoogleIosClientId =
      '860837572098-2uv3tlten0tq4tp4ff7g0d79dmi94qnk.apps.googleusercontent.com';
  static const String _stagingSupabaseUrl = 'https://vtwgqyxglevcsxwdmhop.supabase.co';
  static const String _stagingSupabaseKey = 'sb_publishable_PZazWl2p0qR5lsqh6jr83A_cq-ov516';

  static const String prodPackage = 'app.vsp.sports';
  static const String stagingPackage = 'app.vsp.sports.designreview';
  // Preserve the bundle ID already committed for the unflavored Runner.
  static const String iosProdBundleId = 'com.example.vspApplication';
  static const String iosStagingBundleId = stagingPackage;
  static const String prodOauthScheme = 'io.supabase.fluttervsp';
  static const String stagingOauthScheme = 'io.supabase.fluttervsp.staging';
  static const String prodAppScheme = 'vspapp';
  static const String stagingAppScheme = 'vspapp.designreview';

  static const String _urlOverride = String.fromEnvironment('SUPABASE_URL');
  static const String _keyOverride = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String _paymobOverride =
      String.fromEnvironment('PAYMOB_PUBLIC_KEY');
  static const String _googleWebOverride =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const String _googleIosOverride =
      String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static bool get isDemo => appFlavor == 'staging';
  static bool get paymentsEnabled => !isDemo;
  static String get oauthRedirectScheme =>
      isDemo ? stagingOauthScheme : prodOauthScheme;
  static String get appLinkScheme => isDemo ? stagingAppScheme : prodAppScheme;

  static String get supabaseUrl => isDemo ? _stagingSupabaseUrl : _defaultSupabaseUrl;
  static String get supabaseAnonKey =>
      isDemo ? _stagingSupabaseKey : _defaultSupabaseAnonKey;
  static String get paymobPublicKey => isDemo
      ? 'demo_payments_disabled'
      : (_paymobOverride.isEmpty ? _defaultPaymobPublicKey : _paymobOverride);
  static String? get googleWebClientId => isDemo
      ? null
      : (_googleWebOverride.isEmpty ? _defaultGoogleWebClientId : _googleWebOverride);
  static String? get googleIosClientId => isDemo
      ? null
      : (_googleIosOverride.isEmpty ? _defaultGoogleIosClientId : _googleIosOverride);

  /// Validate the native app identity before starting any external SDK.
  static void verifyBeforeStartup({
    required bool isAndroid,
    bool isIos = false,
    String? packageName,
  }) {
    verifyConfiguration(
      isAndroid: isAndroid,
      isIos: isIos,
      packageName: packageName,
      flavor: appFlavor,
      urlOverride: _urlOverride,
      keyOverride: _keyOverride,
      hasExternalOverrides: _paymobOverride.isNotEmpty ||
          _googleWebOverride.isNotEmpty ||
          _googleIosOverride.isNotEmpty,
    );
  }

  /// Validate the native package/flavor pair and its immutable project binding.
  /// The unflavored iOS Runner retains its existing production identity.
  static void verifyConfiguration({
    required bool isAndroid,
    bool isIos = false,
    required String? flavor,
    String? packageName,
    String urlOverride = '',
    String keyOverride = '',
    bool hasExternalOverrides = false,
  }) {
    if (isAndroid) {
      final package = switch (flavor) {
        'prod' => prodPackage,
        'staging' => stagingPackage,
        _ => null,
      };
      if (package == null || packageName != package) {
        throw StateError('VSP Android package/flavor mismatch.');
      }
    } else if (isIos) {
      final bundleId = switch (flavor) {
        null => iosProdBundleId,
        'staging' => iosStagingBundleId,
        _ => null,
      };
      if (bundleId == null || packageName != bundleId) {
        throw StateError('VSP iOS bundle/flavor mismatch.');
      }
    } else if (flavor != null) {
      throw StateError('VSP flavors are only supported on Android and iOS.');
    }
    final staging = flavor == 'staging';
    final expectedUrl = staging ? _stagingSupabaseUrl : _defaultSupabaseUrl;
    final expectedKey = staging ? _stagingSupabaseKey : _defaultSupabaseAnonKey;
    if ((urlOverride.isNotEmpty &&
            urlOverride != expectedUrl &&
            urlOverride != '$expectedUrl/') ||
        (keyOverride.isNotEmpty && keyOverride != expectedKey) ||
        (staging && hasExternalOverrides)) {
      throw StateError('VSP configuration does not match its build environment.');
    }
  }
}
