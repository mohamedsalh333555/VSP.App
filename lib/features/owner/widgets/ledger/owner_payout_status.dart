import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
import 'owner_payout_amount.dart';

enum OwnerPayoutState { pending, approved, completed, rejected, unknown }

/// Read-only representation of the current owner's authoritative payout row.
class OwnerPayoutStatus {
  const OwnerPayoutStatus({
    required this.id,
    required this.state,
    required this.amountPiastres,
    required this.maskedDestination,
    required this.reference,
    required this.createdAt,
  });

  final String id;
  final OwnerPayoutState state;
  final int? amountPiastres;
  final String? maskedDestination;
  final String? reference;
  final DateTime? createdAt;

  bool get isOpen =>
      state == OwnerPayoutState.pending || state == OwnerPayoutState.approved;

  static OwnerPayoutStatus? fromRow(Map<String, dynamic> row) {
    final id = row['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    final state = switch (row['status']?.toString().trim().toLowerCase()) {
      'pending' => OwnerPayoutState.pending,
      'approved' => OwnerPayoutState.approved,
      'completed' => OwnerPayoutState.completed,
      'rejected' => OwnerPayoutState.rejected,
      _ => OwnerPayoutState.unknown,
    };
    final amount = OwnerPayoutAmount.tryParsePiastres(
      row['amount']?.toString() ?? '',
    );
    final reference = row['reference_number']?.toString().trim() ?? '';
    return OwnerPayoutStatus(
      id: id,
      state: state,
      amountPiastres: amount != null && amount > 0 ? amount : null,
      maskedDestination: _mask(row['destination']?.toString()),
      reference: state == OwnerPayoutState.completed && reference.isNotEmpty
          ? reference
          : null,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
    );
  }

  static String? _mask(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    final digits = OwnerPayoutAmount.normalizeDigits(
      value,
    ).replaceAll(RegExp(r'[^0-9]'), '');
    // Never expose a complete short value, email, or account name.
    return digits.length < 8
        ? '••••'
        : '•••• ${digits.substring(digits.length - 4)}';
  }

  String stateLabel(bool isAr) => switch (state) {
    OwnerPayoutState.pending => isAr ? 'قيد المراجعة' : 'Pending review',
    OwnerPayoutState.approved =>
      isAr ? 'اتوافق عليه ولسه ما اتحوّلش' : 'Approved, not transferred',
    OwnerPayoutState.completed => isAr ? 'تم التحويل' : 'Transferred',
    OwnerPayoutState.rejected => isAr ? 'مرفوض' : 'Rejected',
    OwnerPayoutState.unknown => isAr ? 'الحالة مش متاحة' : 'Status unavailable',
  };

  String? amountLabel(bool isAr) {
    final value = amountPiastres;
    if (value == null) return null;
    return '${OwnerPayoutAmount.formatPiastres(value)} ${isAr ? 'ج.م' : 'EGP'}';
  }

  Future<void> showDetails(BuildContext context, bool isAr) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: VSPColors.surface,
      title: Text(isAr ? 'تفاصيل طلب السحب' : 'Withdrawal request details'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stateLabel(isAr), style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: VSPSpacing.sm),
          if (amountLabel(isAr) case final amount?)
            Text('${isAr ? 'المبلغ:' : 'Amount:'} $amount'),
          if (createdAt case final date?)
            Text(
              '${isAr ? 'تاريخ الطلب:' : 'Requested:'} ${VSPFinancialFormatter.formatDate(date, isArabic: isAr)}',
            ),
          if (maskedDestination case final mask?) ...[
            Text(isAr ? 'وجهة التحويل:' : 'Payout destination:'),
            Text(mask, textDirection: TextDirection.ltr),
          ],
          if (reference case final receipt?) ...[
            Text(isAr ? 'مرجع التحويل:' : 'Transfer reference:'),
            SelectableText(receipt, textDirection: TextDirection.ltr),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(isAr ? 'إغلاق' : 'Close'),
        ),
      ],
    ),
  );
}

class OwnerPayoutStatusTile extends StatelessWidget {
  const OwnerPayoutStatusTile({
    super.key,
    required this.item,
    required this.isAr,
  });

  final OwnerPayoutStatus item;
  final bool isAr;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: VSPColors.surface,
    child: ListTile(
      leading: const Icon(
        Iconsax.wallet_3_copy,
        color: VSPColors.textSecondary,
      ),
      title: Text(item.stateLabel(isAr)),
      subtitle: Text(
        item.amountLabel(isAr) ??
            (isAr ? 'المبلغ مش متاح' : 'Amount unavailable'),
      ),
      onTap: () => item.showDetails(context, isAr),
    ),
  );
}
