import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../services/signup_validation_service.dart';

/// Visual progress indicator for password strength.
class SignupPasswordStrengthBar extends StatelessWidget {
  final String password;

  const SignupPasswordStrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final strength = SignupValidationService.calculatePasswordStrength(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              strength.label,
              style: TextStyle(
                color: strength.color,
                fontSize: VspTypeSize.micro,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${(strength.score * 100).toInt()}%',
              style: TextStyle(
                color: strength.color,
                fontSize: VspTypeSize.micro,
              ),
            ),
          ],
        ),
        const SizedBox(height: VSPSpacing.xs),
        LinearProgressIndicator(
          value: strength.score,
          backgroundColor: VSPColors.surfaceAlt,
          valueColor: AlwaysStoppedAnimation<Color>(strength.color),
          borderRadius: BorderRadius.circular(VSPRadius.xs),
          minHeight: 4,
        ),
      ],
    );
  }
}
