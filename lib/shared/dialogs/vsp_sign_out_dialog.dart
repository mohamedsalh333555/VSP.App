import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/ui/tokens/vsp_tokens.dart';

/// Profile confirmation shared by the player and owner. The caller handles
/// authentication; dismissing this dialog never signs the user out.
Future<bool?> showVspSignOutDialog(
  BuildContext context, {
  required bool isOwner,
}) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final title = isAr ? 'تسجيل الخروج' : 'Log Out';
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      title: Row(
        children: [
          const Icon(Iconsax.logout_copy, color: VSPColors.error),
          const SizedBox(width: VSPSpacing.sm),
          Expanded(child: Text(title)),
        ],
      ),
      content: Text(
        isOwner
            ? (isAr
                  ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من حساب المالك؟'
                  : 'Are you sure you want to sign out of your owner account?')
            : (isAr
                  ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من حسابك؟'
                  : 'Are you sure you want to sign out?'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: VSPColors.error,
            foregroundColor: VSPColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(title),
        ),
      ],
    ),
  );
}
