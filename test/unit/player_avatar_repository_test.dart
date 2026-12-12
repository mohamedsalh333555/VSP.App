import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/player_avatar_repository.dart';

void main() {
  const defaults = PlayerAvatarRepository.defaultConfiguration;
  final decode = PlayerAvatarRepository.decodeConfiguration;
  test('decodes a complete v1 configuration as an immutable snapshot', () {
    final source = <String, int>{...defaults, 'jersey': 2, 'skin': 1};
    final saved = decode(source);
    source['jersey'] = 0;
    expect(saved, {...defaults, 'jersey': 2, 'skin': 1});
    expect(() => saved['jersey'] = 1, throwsUnsupportedError);
  });
  test('rejects unknown versions and incomplete or extra keys', () {
    expect(() => decode({...defaults, 'version': 2}), throwsFormatException);
    expect(() => decode(Map.of(defaults)..remove('boots')), throwsFormatException);
    expect(() => decode({...defaults, 'privateNote': 1}), throwsFormatException);
  });
  test('rejects values outside the integer catalogue', () {
    for (final invalid in [null, true, '1', 1.0, -1, 3]) {
      expect(() => decode({...defaults, 'body': invalid}), throwsFormatException);
    }
  });
}
