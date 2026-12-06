/// Status explicitly returned by the moderation API; null means unknown.
enum StadiumReviewStatus {
  none,
  pending,
  approved,
  rejected;

  static StadiumReviewStatus? fromRpc(Object? payload) {
    if (payload is! Map) return null;
    return switch (payload['review_status']) {
      'none' => none,
      'pending' => pending,
      'approved' => approved,
      'rejected' => rejected,
      _ => null,
    };
  }

  String? label({required bool isArabic}) => switch (this) {
    none => null,
    pending =>
      isArabic
          ? 'تقييمك قيد المراجعة ولن يظهر قبل الموافقة.'
          : 'Your review is pending and won’t appear until approved.',
    approved => isArabic ? 'تم نشر تقييمك.' : 'Your review was published.',
    rejected =>
      isArabic
          ? 'لم تتم الموافقة على آخر تقييم أرسلته.'
          : 'Your latest review submission wasn’t approved.',
  };
}
