import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/config/app_env.dart';

void main() {
  test('explicit prod and staging APK identities are isolated', () {
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'prod',
        packageName: AppEnv.prodPackage,
      ),
      returnsNormally,
    );
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'staging',
        packageName: AppEnv.stagingPackage,
      ),
      returnsNormally,
    );
    expect(AppEnv.prodOauthScheme, isNot(AppEnv.stagingOauthScheme));
    expect(AppEnv.prodAppScheme, isNot(AppEnv.stagingAppScheme));
  });

  test('missing, unknown and swapped Android flavors fail closed', () {
    for (final entry in <(String?, String?)>[
      (null, AppEnv.prodPackage),
      ('unknown', AppEnv.prodPackage),
      ('prod', AppEnv.stagingPackage),
      ('staging', AppEnv.prodPackage),
      ('staging', null),
    ]) {
      expect(
        () => AppEnv.verifyConfiguration(
          isAndroid: true,
          flavor: entry.$1,
          packageName: entry.$2,
        ),
        throwsStateError,
      );
    }
    expect(
      () => AppEnv.verifyConfiguration(isAndroid: false, flavor: 'staging'),
      throwsStateError,
    );
  });

  test('Supabase pairing and demo service overrides fail closed', () {
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'staging',
        packageName: AppEnv.stagingPackage,
        urlOverride: AppEnv.supabaseUrl,
      ),
      throwsStateError,
    );
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'staging',
        packageName: AppEnv.stagingPackage,
        keyOverride: AppEnv.supabaseAnonKey,
      ),
      throwsStateError,
    );
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'staging',
        packageName: AppEnv.stagingPackage,
        hasExternalOverrides: true,
      ),
      throwsStateError,
    );
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'prod',
        packageName: AppEnv.prodPackage,
        urlOverride: 'https://another-project.supabase.co',
      ),
      throwsStateError,
    );
    expect(
      () => AppEnv.verifyConfiguration(
        isAndroid: true,
        flavor: 'prod',
        packageName: AppEnv.prodPackage,
        keyOverride: 'wrong-project-public-key',
      ),
      throwsStateError,
    );
  });
}
