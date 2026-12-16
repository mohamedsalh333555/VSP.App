import 'package:flutter/material.dart';

import '../../core/ui/tokens/vsp_tokens.dart';
import 'vsp_date_picker_dialog.dart';

/// Leaves the locked VSP portrait picker intact; a short landscape viewport
/// uses the platform's adaptive calendar so all date controls remain reachable.
Future<DateTime?> showVSPAdaptiveDatePicker(
  BuildContext context, {
  DateTime? initialDate,
  int minYear = 1940,
  int? maxYear,
}) {
  final size = MediaQuery.sizeOf(context);
  if (size.height >= 400 || size.width <= size.height) {
    return showVSPDatePicker(
      context,
      initialDate: initialDate,
      minYear: minYear,
      maxYear: maxYear,
    );
  }

  final today = DateUtils.dateOnly(DateTime.now());
  final first = DateTime(minYear);
  final last = DateTime(maxYear ?? today.year - 10, 12, 31);
  DateTime clamp(DateTime value) {
    if (value.isBefore(first)) return first;
    if (value.isAfter(last)) return last;
    return value;
  }

  final ar = Localizations.localeOf(context).languageCode == 'ar';
  return showDatePicker(
    context: context,
    firstDate: first,
    lastDate: last,
    currentDate: clamp(today),
    initialDate: initialDate == null
        ? null
        : clamp(DateUtils.dateOnly(initialDate)),
    initialDatePickerMode: DatePickerMode.year,
    helpText: ar ? 'اختر تاريخ الميلاد' : 'Select date of birth',
    cancelText: ar ? 'إلغاء' : 'Cancel',
    confirmText: ar ? 'تأكيد التاريخ' : 'Confirm date',
    builder: (context, child) {
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            primary: VSPColors.accent,
            onPrimary: VSPColors.background,
            surface: VSPColors.surface,
            onSurface: VSPColors.textPrimary,
          ),
          datePickerTheme: theme.datePickerTheme.copyWith(
            backgroundColor: VSPColors.surface,
            surfaceTintColor: Colors.transparent,
          ),
        ),
        child: child!,
      );
    },
  );
}
