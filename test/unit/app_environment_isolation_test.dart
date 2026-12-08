import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/config/app_env.dart';

void main() {
  const live = 'https://mktqkddbcddrxjxabdua.supabase.co';
  const demo = 'https://vtwgqyxglevcsxwdmhop.supabase.co';

  test('requires an explicit environment and exact approved project', () {
    expect(AppEnv.validateSupabaseUrl('production', live), live);
    expect(AppEnv.validateSupabaseUrl('demo', '$demo/'), demo);
    expect(() => AppEnv.validateSupabaseUrl('', live), throwsStateError);
    expect(() => AppEnv.validateSupabaseUrl('demo', ''), throwsStateError);
    expect(() => AppEnv.validateSupabaseUrl('demo', live), throwsStateError);
    expect(() => AppEnv.validateSupabaseUrl('production', demo), throwsStateError);
    expect(
      () => AppEnv.validateSupabaseUrl('demo', '$demo.evil.invalid'),
      throwsStateError,
    );
    expect(
      () => AppEnv.validateSupabaseUrl('demo', '$demo/storage'),
      throwsStateError,
    );
  });
}
