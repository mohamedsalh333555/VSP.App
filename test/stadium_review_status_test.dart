import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/core/repositories/stadium/stadium_review_status.dart';

void main() {
  test('Recognizes the exact submit and author status RPC values', () {
    for (final status in StadiumReviewStatus.values) {
      expect(
        StadiumReviewStatus.fromRpc({
          'success': true,
          'review_status': status.name,
        }),
        status,
      );
    }
  });

  test(
    'Legacy responses or unknown data do not imply approval or rejection',
    () {
      for (final payload in [
        null,
        [],
        {'success': true},
        {'review_status': 'unknown'},
      ]) {
        expect(StadiumReviewStatus.fromRpc(payload), isNull);
      }
      expect(StadiumReviewStatus.none.label(isArabic: false), isNull);
    },
  );

  test('English and Arabic status messages distinguish all decisions', () {
    for (final isArabic in [false, true]) {
      final labels = StadiumReviewStatus.values
          .map((status) => status.label(isArabic: isArabic))
          .whereType<String>()
          .toSet();
      expect(labels, hasLength(3));
    }
  });
}
