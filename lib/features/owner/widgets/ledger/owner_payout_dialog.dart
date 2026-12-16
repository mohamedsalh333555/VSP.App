import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/owner_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../screens/owner_account_management_screen.dart';
import 'owner_payout_amount.dart';

/// Modal dialogs for requesting digital balance payouts and settlements.
class OwnerPayoutDialog {
  const OwnerPayoutDialog._();

  /// Displays payout request modal with payment destination verification.
  static Future<void> show(BuildContext context, double digitalBalance, bool isAr) async {
    HapticFeedback.mediumImpact();
    if (OwnerPayoutAmount.availablePiastres(digitalBalance) == 0) {
      VSPFeedback.showWarning(
        context,
        isAr ? 'لا يوجد رصيد إلكتروني متاح للسحب حالياً.' : 'No available digital balance for payout.',
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.userModel;

    final hasPayoutMethod = (user?.p2pInstapay?.isNotEmpty ?? false) ||
        (user?.p2pVodafone?.isNotEmpty ?? false) ||
        (user?.p2pBank?.isNotEmpty ?? false);

    if (!hasPayoutMethod) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: VSPColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
          title: Text(
            isAr ? 'وسيلة التحصيل غير مسجلة' : 'Payout Method Required',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.subtitle),
          ),
          content: Text(
            isAr
                ? 'يرجى تسجيل وسيلة تحصيل واحدة على الأقل (إنستاباي أو محفظة إلكترونية أو حساب بنكي) في إعدادات الحساب لتتمكن من استلام مستحقاتك.'
                : 'Please add at least one payout method (InstaPay, Mobile Wallet, or Bank IBAN) in Account Settings to request settlements.',
            style: const TextStyle(color: VSPColors.textSecondary, height: 1.5, fontSize: VspTypeSize.bodySmall),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: VSPColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OwnerAccountManagementScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: VSPColors.accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.sm)),
              ),
              child: Text(
                isAr ? 'إضافة وسيلة تحصيل' : 'Add Payout Method',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
      return;
    }

    final availableDestinations = <Map<String, String>>[];
    if (user?.p2pInstapay?.isNotEmpty ?? false) {
      availableDestinations.add({
        'id': 'instapay',
        'title': isAr ? 'إنستاباي (InstaPay)' : 'InstaPay',
        'value': user!.p2pInstapay!,
      });
    }
    if (user?.p2pVodafone?.isNotEmpty ?? false) {
      availableDestinations.add({
        'id': 'wallet',
        'title': isAr ? 'محفظة إلكترونية (فودافون كاش / وغيرها)' : 'Mobile Wallet',
        'value': user!.p2pVodafone!,
      });
    }
    if (user?.p2pBank?.isNotEmpty ?? false) {
      availableDestinations.add({
        'id': 'bank',
        'title': isAr ? 'حساب بنكي (IBAN)' : 'Bank IBAN',
        'value': user!.p2pBank!,
      });
    }

    await showDialog(
      context: context,
      builder: (ctx) => _PayoutDialogContent(
        digitalBalance: digitalBalance,
        isAr: isAr,
        destinations: availableDestinations,
        onCancel: () => Navigator.pop(ctx),
        onSubmit: (amount, method, destination) async {
          final res = await OwnerRepository().requestPayoutSettlement(
            amount: amount,
            method: method,
            destination: destination,
          );

          if (!ctx.mounted) return;
          Navigator.pop(ctx);

          if (context.mounted) {
            if (res['success'] == true) {
              VSPFeedback.showSuccess(
                context,
                isAr
                    ? 'تم إرسال طلب تسوية بمبلغ ${amount.toStringAsFixed(2)} ج.م للإدارة بنجاح.\nسيتم إشعارك فور إتمام التحويل.'
                    : 'Payout settlement request of ${amount.toStringAsFixed(2)} EGP submitted successfully.',
              );
            } else {
              VSPFeedback.showError(
                context,
                res['error']?.toString() ?? (isAr ? 'فشل إرسال طلب التسوية' : 'Failed to submit request'),
              );
            }
          }
        },
      ),
    );
  }
}

class _PayoutDialogContent extends StatefulWidget {
  final double digitalBalance;
  final bool isAr;
  final List<Map<String, String>> destinations;
  final VoidCallback onCancel;
  final Future<void> Function(double amount, String method, String destination) onSubmit;

  const _PayoutDialogContent({
    required this.digitalBalance,
    required this.isAr,
    required this.destinations,
    required this.onCancel,
    required this.onSubmit,
  });

  @override
  State<_PayoutDialogContent> createState() => _PayoutDialogContentState();
}

class _PayoutDialogContentState extends State<_PayoutDialogContent> {
  late final TextEditingController _amountController;
  late String _selectedMethodId;
  bool _isSubmitting = false;
  String? _amountError;
  int get _availablePiastres => OwnerPayoutAmount.availablePiastres(widget.digitalBalance);
  String get _availableText => OwnerPayoutAmount.formatPiastres(_availablePiastres);

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: _availableText);
    _selectedMethodId = widget.destinations.first['id']!;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _validateAmount(String val) {
    final parsed = OwnerPayoutAmount.tryParsePiastres(val);
    setState(() {
      if (parsed == null || parsed <= 0) {
        _amountError = widget.isAr ? 'يرجى إدخال مبلغ صحيح أكبر من صفر' : 'Enter a valid amount';
      } else if (parsed > _availablePiastres) {
        _amountError = widget.isAr ? 'المبلغ المطلوب أكبر من رصيدك المتاح' : 'Amount exceeds available balance';
      } else {
        _amountError = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final formattedBalance = '$_availableText ${widget.isAr ? 'ج.م' : 'EGP'}';
    final selectedDest = widget.destinations.firstWhere(
      (d) => d['id'] == _selectedMethodId,
      orElse: () => widget.destinations.first,
    );

    return AlertDialog(
      backgroundColor: VSPColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md)),
      title: Text(
        widget.isAr ? 'طلب تسوية وسحب الرصيد' : 'Request Payout Settlement',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.isAr ? 'الرصيد المتاح للسحب:' : 'Available Balance:',
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
                  ),
                ),
                const SizedBox(width: VSPSpacing.sm),
                Text(
                  formattedBalance,
                  style: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.bold, fontSize: VspTypeSize.bodySmall),
                ),
              ],
            ),
            const SizedBox(height: VSPSpacing.md),
            Text(
              widget.isAr ? 'المبلغ المطلوب سحبه:' : 'Payout Amount:',
              style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: VspSpace.tight),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  final text = OwnerPayoutAmount.normalizeDigits(newValue.text);
                  return RegExp(r'^\d*(?:\.\d{0,2})?$').hasMatch(text)
                      ? newValue.copyWith(text: text, composing: TextRange.empty)
                      : oldValue;
                }),
              ],
              onChanged: _validateAmount,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: VspTypeSize.title),
              decoration: InputDecoration(
                filled: true,
                fillColor: VSPColors.inputFill,
                hintText: '0',
                suffixText: widget.isAr ? 'ج.م' : 'EGP',
                suffixStyle: const TextStyle(color: VSPColors.accent, fontWeight: FontWeight.bold),
                errorText: _amountError,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(VSPRadius.sm), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: VspSpace.tight),
            Align(
              alignment: widget.isAr ? Alignment.centerLeft : Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  _amountController.text = _availableText;
                  _validateAmount(_amountController.text);
                },
                child: Text(
                  widget.isAr ? 'سحب كامل الرصيد ($formattedBalance)' : 'Withdraw Full Balance ($formattedBalance)',
                  style: const TextStyle(color: VSPColors.accent, fontSize: VspTypeSize.caption, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: VspSpace.inset),
            Text(
              widget.isAr ? 'جهة التحويل المطلوبة:' : 'Transfer Destination:',
              style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: VspSpace.tight),
            ...widget.destinations.map((dest) {
              final isSelected = dest['id'] == _selectedMethodId;
              return GestureDetector(
                onTap: () => setState(() => _selectedMethodId = dest['id']!),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? VSPColors.accent.withValues(alpha: 0.1) : VSPColors.inputFill,
                    borderRadius: BorderRadius.circular(VSPRadius.sm),
                    border: Border.all(
                      color: isSelected ? VSPColors.accent : Colors.white.withValues(alpha: 0.08),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: isSelected ? VSPColors.accent : VSPColors.textSecondary,
                        size: 18,
                      ),
                      const SizedBox(width: VspSpace.compact),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dest['title']!,
                              style: TextStyle(
                                color: isSelected ? Colors.white : VSPColors.textSecondary,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: VspTypeSize.label,
                              ),
                            ),
                            Text(
                              dest['value']!,
                              style: TextStyle(
                                color: isSelected ? VSPColors.accent : Colors.white70,
                                fontWeight: FontWeight.bold,
                                fontSize: VspTypeSize.label,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: VSPSpacing.sm),
            Text(
              widget.isAr
                  ? 'التسوية في يوم العمل البنكي التالي، مع مراعاة العطلات البنكية.'
                  : 'Settlement on the next banking business day, subject to bank holidays.',
              style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.caption, height: 1.4),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actionsOverflowButtonSpacing: VSPSpacing.xs,
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : widget.onCancel,
          child: Text(widget.isAr ? 'إلغاء' : 'Cancel', style: const TextStyle(color: VSPColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: (_isSubmitting || _amountError != null)
              ? null
              : () async {
                  if (_isSubmitting) return;
                  final parsed = OwnerPayoutAmount.tryParsePiastres(_amountController.text);
                  if (parsed == null || parsed <= 0 || parsed > _availablePiastres) {
                    _validateAmount(_amountController.text);
                    return;
                  }
                  setState(() => _isSubmitting = true);
                  await widget.onSubmit(parsed / 100, selectedDest['id']!, selectedDest['value']!);
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: VSPColors.accent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.sm)),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                )
              : Text(widget.isAr ? 'تأكيد الإرسال' : 'Confirm Request', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

