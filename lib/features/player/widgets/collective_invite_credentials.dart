/// A private match invitation confirmed by the host-only credential read.
class CollectiveInviteCredentials {
  const CollectiveInviteCredentials._(this.token, this.code);

  final String token;
  final String code;

  static CollectiveInviteCredentials? fromConfirmed(
    Map<String, dynamic>? data, {
    required String bookingId,
  }) {
    if (data == null ||
        data['booking_id'] != bookingId ||
        data['active'] != true ||
        data['status'] != 'confirmed') {
      return null;
    }
    final token = data['invite_token'];
    final code = data['invite_code'];
    if (token is! String ||
        code is! String ||
        token.trim().isEmpty ||
        code.trim().isEmpty) {
      return null;
    }
    return CollectiveInviteCredentials._(token, code);
  }
}
