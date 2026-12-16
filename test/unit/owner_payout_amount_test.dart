import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/features/owner/widgets/ledger/owner_payout_amount.dart';

void main() {
  test('local payout input validates and preserves whole piastres', () {
    expect(OwnerPayoutAmount.tryParsePiastres('٩٥٫٧٥'), 9575);
    expect(OwnerPayoutAmount.tryParsePiastres('۹۵.۲۵'), 9525);
    expect(OwnerPayoutAmount.tryParsePiastres('95.7'), 9570);
    expect(OwnerPayoutAmount.tryParsePiastres('95.'), 9500);
    for (final bad in [
      '95.755',
      '9,500',
      '1e2',
      'NaN',
      'Infinity',
      '-20',
      '9999999999999999999999',
    ]) {
      expect(OwnerPayoutAmount.tryParsePiastres(bad), isNull, reason: bad);
    }
  });

  test('available balance never rounds up fractional piastres', () {
    expect(OwnerPayoutAmount.availablePiastres(95.75), 9575);
    expect(OwnerPayoutAmount.availablePiastres(1.15), 115);
    expect(OwnerPayoutAmount.availablePiastres(95.759), 9575);
    expect(OwnerPayoutAmount.availablePiastres(double.nan), 0);
    expect(OwnerPayoutAmount.availablePiastres(double.infinity), 0);
    expect(OwnerPayoutAmount.formatPiastres(9505), '95.05');
  });
}
