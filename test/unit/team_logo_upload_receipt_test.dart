import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/services/team_logo_upload.dart';

void main() {
  final origin = Uri.parse('https://demo.invalid');
  const actor = 'fictional-captain';
  const path =
      'teams/fictional-captain/logos/12345678-1234-1234-1234-123456789abc.webp';
  final url =
      '${origin.origin}/storage/v1/object/public/profile-pictures/$path';
  final receipt = {'url': url, 'bucket': 'profile-pictures', 'path': path};
  test('returns only the exact new approved gateway object URL', () {
    expect(TeamLogoUpload.confirmedUrl(201, receipt, origin, actor), url);
  });
  test('does not accept upload errors or an incomplete receipt', () {
    expect(
      () => TeamLogoUpload.confirmedUrl(403, receipt, origin, actor),
      throwsStateError,
    );
    expect(
      () => TeamLogoUpload.confirmedUrl(201, null, origin, actor),
      throwsStateError,
    );
  });
  test('does not accept a stale or cross-environment URL', () {
    expect(
      () => TeamLogoUpload.confirmedUrl(
        201,
        {...receipt, 'url': url.replaceFirst('demo.invalid', 'live.invalid')},
        origin,
        actor,
      ),
      throwsStateError,
    );
    expect(
      () => TeamLogoUpload.confirmedUrl(
        201,
        {...receipt, 'url': '$url?cache=1'},
        origin,
        actor,
      ),
      throwsStateError,
    );
  });
  test('does not accept an object from another account', () {
    expect(
      () =>
          TeamLogoUpload.confirmedUrl(201, receipt, origin, 'another-captain'),
      throwsStateError,
    );
  });
}
