import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymobFeePolicy {
  final double vspRate;
  final double gatewayRate;
  final double fixedGatewayFee;
  final bool vspAppliesToCash;
  final bool paymobAppliesToElectronic;

  const PaymobFeePolicy({
    required this.vspRate,
    required this.gatewayRate,
    required this.fixedGatewayFee,
    required this.vspAppliesToCash,
    required this.paymobAppliesToElectronic,
  });

  factory PaymobFeePolicy.fromMap(Map<String, dynamic> map) {
    double requiredAmount(Object? raw, String name) {
      final parsed = raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
      if (parsed == null || !parsed.isFinite || parsed < 0) {
        throw FormatException('Invalid fee policy: $name');
      }
      return parsed;
    }

    final gatewayRate = requiredAmount(
      map['booking_paymob_local_rate'] ?? map['booking_paymob_rate'],
      'gateway rate',
    );
    if (gatewayRate >= 1 || map['paymob_applies_to_electronic'] != true) {
      throw const FormatException('Electronic payment fee policy is not available');
    }

    return PaymobFeePolicy(
      vspRate: requiredAmount(map['booking_vsp_rate'], 'platform rate'),
      gatewayRate: gatewayRate,
      fixedGatewayFee: requiredAmount(map['booking_paymob_fixed_fee'], 'gateway fixed fee'),
      vspAppliesToCash: map['vsp_applies_to_cash'] == true,
      paymobAppliesToElectronic: true,
    );
  }

  // Matches the server's per-component nearest-piastre rounding for positive values.
  static double _roundEgp(double value) => (value * 100).round() / 100;

  double platformFee(double baseAmount) =>
      baseAmount <= 0 ? 0 : _roundEgp(baseAmount * vspRate);

  double gatewayFee(double baseAmount) =>
      baseAmount <= 0 || !paymobAppliesToElectronic
          ? 0
          : _roundEgp(baseAmount * gatewayRate + fixedGatewayFee);

  double serviceFee(double baseAmount) =>
      _roundEgp(platformFee(baseAmount) + gatewayFee(baseAmount));

  double total(double baseAmount) =>
      _roundEgp(baseAmount + serviceFee(baseAmount));
}

class PaymobService {
  static Future<PaymobFeePolicy?> fetchFeePolicy() async {
    try {
      final response = await Supabase.instance.client
          .from('platform_fee_config')
          .select('booking_vsp_rate,booking_paymob_local_rate,booking_paymob_rate,booking_paymob_fixed_fee,vsp_applies_to_cash,paymob_applies_to_electronic')
          .eq('id', 1)
          .maybeSingle();
      if (response == null) return null;
      return PaymobFeePolicy.fromMap(Map<String, dynamic>.from(response));
    } catch (e) {
      debugPrint('[PaymobService] Fee policy unavailable: $e');
      return null;
    }
  }

  static Future<String?> getCheckoutUrlFromServer({
    required double amountInEgp,
    required String bookingId,
    required String userEmail,
    required String userName,
    required String userPhone,
    String? integrationId,
    bool isTournamentPayment = false,
    bool isFullPayment = false,
    double? disclosedTotalEgp,
  }) async {
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'create_paymob_intention',
        body: {
          'booking_id': bookingId,
          'is_tournament_payment': isTournamentPayment,
          'is_full_payment': isFullPayment,
          'amount_egp': amountInEgp,
          'user_email': userEmail,
          'user_name': userName,
          'user_phone': userPhone,
          'integration_id': integrationId,
        },
      );

      if (response.status == 200 && response.data is Map<String, dynamic>) {
        return checkoutUrlForDisclosedTotal(
          response.data as Map<String, dynamic>,
          disclosedTotalEgp: disclosedTotalEgp,
        );
      }
      return null;
    } catch (e) {
      debugPrint('[PaymobService] Checkout error: $e');
      return null;
    }
  }

  /// A quote can change between display and the server's intention response.
  /// Do not open a payable page if the shopper did not see that exact total.
  static String? checkoutUrlForDisclosedTotal(
    Map<String, dynamic> response, {
    double? disclosedTotalEgp,
  }) {
    if (disclosedTotalEgp != null) {
      final raw = response['total_amount'];
      final total = raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
      if (!disclosedTotalEgp.isFinite || disclosedTotalEgp <= 0 ||
          total == null || !total.isFinite || total <= 0 ||
          (total * 100).round() != (disclosedTotalEgp * 100).round()) {
        return null;
      }
    }
    final url = response['checkout_url'];
    return url is String && url.isNotEmpty ? url : null;
  }

  // Legacy test helpers; production UI reads the same policy row via fetchFeePolicy().
  @Deprecated('Use fetchFeePolicy() for runtime fee display.')
  static double calculatePlatformShare(double baseAmountEgp) {
    if (baseAmountEgp <= 0) return 0;
    return double.parse((baseAmountEgp * 0.02).toStringAsFixed(2));
  }
  @Deprecated('Use fetchFeePolicy() for runtime fee display.')
  static double calculateGatewayShare(double baseAmountEgp) {
    if (baseAmountEgp <= 0) return 0;
    return double.parse(((baseAmountEgp * 0.0275) + 3).toStringAsFixed(2));
  }
  @Deprecated('Use fetchFeePolicy() for runtime fee display.')
  static double calculateServiceFee(double baseAmountEgp) =>
      double.parse((calculatePlatformShare(baseAmountEgp) + calculateGatewayShare(baseAmountEgp)).toStringAsFixed(2));
  @Deprecated('Use fetchFeePolicy() for runtime fee display.')
  static double calculateTotalAmount(double baseAmountEgp) =>
      double.parse((baseAmountEgp + calculateServiceFee(baseAmountEgp)).toStringAsFixed(2));
}
