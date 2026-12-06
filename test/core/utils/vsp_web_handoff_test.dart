import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/utils/deep_link_helper.dart';

void main() {
  test('website payment return opens bookings, not a success state', () {
    final link = DeepLinkHelper.parse(
      Uri.parse('vspapp://payment-complete?success=true&status=paid'),
    );
    expect(link?.routePath, '/player/my-bookings');
  });

  test('availability handoff preserves a verified venue ID', () {
    const id = '0d10f000-0000-4000-8000-000000000001';
    expect(
      DeepLinkHelper.parse(Uri.parse('vspapp://stadium/$id'))?.routePath,
      '/stadium/$id',
    );
  });

  test('handoff rejects a route or venue ID outside the app allowlist', () {
    expect(DeepLinkHelper.parse(Uri.parse('vspapp://elsewhere/123')), isNull);
    expect(DeepLinkHelper.parse(Uri.parse('vspapp://stadium/%2E%2E')), isNull);
  });
}
