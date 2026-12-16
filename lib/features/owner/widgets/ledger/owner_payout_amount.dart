/// UI-only payout amount validation. The settlement RPC still verifies the
/// authoritative balance. Comparisons here use whole piastres.
abstract final class OwnerPayoutAmount {
  static const _maxSafePiastres = 9007199254740991;
  static final _decimal = RegExp(r'^\d+(?:\.\d{0,2})?$');

  static String normalizeDigits(String input) => String.fromCharCodes(
    input.runes.map((value) {
      if (value >= 0x0660 && value <= 0x0669) return 0x30 + value - 0x0660;
      if (value >= 0x06f0 && value <= 0x06f9) return 0x30 + value - 0x06f0;
      if (value == 0x066b) return 0x2e;
      return value;
    }),
  );

  static int? tryParsePiastres(String input) {
    final normalized = normalizeDigits(input.trim());
    if (!_decimal.hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final whole = int.tryParse(parts.first);
    if (whole == null || whole > _maxSafePiastres ~/ 100) return null;
    final fraction = parts.length == 2
        ? int.parse(parts.last.padRight(2, '0'))
        : 0;
    final value = whole * 100 + fraction;
    return value <= _maxSafePiastres ? value : null;
  }

  static int availablePiastres(double balance) {
    final scaled = balance * 100;
    if (!scaled.isFinite || scaled <= 0 || scaled > _maxSafePiastres) return 0;
    final nearest = scaled.round();
    // Ignore floating-point representation noise, not real fractional piastres.
    return (scaled - nearest).abs() < 1e-7 ? nearest : scaled.floor();
  }

  static String formatPiastres(int amount) =>
      '${amount ~/ 100}.${(amount % 100).toString().padLeft(2, '0')}';
}
