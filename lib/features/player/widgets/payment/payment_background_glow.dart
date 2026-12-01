import 'package:flutter/material.dart';

/// Legacy compatibility widget. Checkout intentionally has no decorative glow.
/// Green ambient lighting is reserved for the Player Home tab.
class PaymentBackgroundGlow extends StatelessWidget {
  const PaymentBackgroundGlow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Positioned(
      top: 0,
      right: 0,
      child: SizedBox.shrink(),
    );
  }
}
