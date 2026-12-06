import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/providers/auth/account_deletion_result.dart';

void main() {
  test('only explicit boolean success confirms deletion', () {
    expect(accountDeletionWasConfirmed({'success': true}), isTrue);
    for (final pending in <Object?>[
      null,
      false,
      [],
      {},
      {'success': false, 'error': 'ACTIVE_BOOKINGS'},
      {'success': false, 'error': 'PENDING_REFUND'},
      {'success': 'true'},
      {'success': 1},
    ]) {
      expect(accountDeletionWasConfirmed(pending), isFalse, reason: '$pending');
    }
  });
}
