import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/services/paymob_service.dart';

const policy = {
  'booking_vsp_rate': 0.05,
  'booking_paymob_local_rate': 0.0265,
  'booking_paymob_rate': 0.041,
  'booking_paymob_fixed_fee': 3,
  'paymob_applies_to_electronic': true,
};

void main() {
  test('Uses the same local-rate-first rule as the checkout Edge function', () {
    final local = PaymobFeePolicy.fromMap(policy);
    expect(local.platformFee(100), 5);
    expect(local.gatewayFee(100), 5.65);
    expect(local.total(100), 110.65);
    final legacy = PaymobFeePolicy.fromMap({
      ...policy, 'booking_paymob_local_rate': null,
    });
    expect(legacy.total(100), 112.1);
  });

  test('Missing, invalid and disabled fee policy is not a zero-fee quote', () {
    expect(() => PaymobFeePolicy.fromMap({
      ...policy, 'booking_vsp_rate': null,
    }), throwsFormatException);
    expect(() => PaymobFeePolicy.fromMap({
      ...policy, 'booking_paymob_local_rate': 'NaN',
    }), throwsFormatException);
    expect(() => PaymobFeePolicy.fromMap({
      ...policy, 'paymob_applies_to_electronic': false,
    }), throwsFormatException);
  });

  test('Checkout does not open if the server total differs by one piastre', () {
    const url = 'https://example.invalid/mock-checkout';
    String? check(Object? total) => PaymobService.checkoutUrlForDisclosedTotal(
      {'checkout_url': url, 'total_amount': total}, disclosedTotalEgp: 110.65,
    );
    expect(check(110.65), url);
    expect(check('110.65'), url);
    expect(check(110.64), isNull);
    expect(check(null), isNull);
    expect(check('Infinity'), isNull);
  });
}
