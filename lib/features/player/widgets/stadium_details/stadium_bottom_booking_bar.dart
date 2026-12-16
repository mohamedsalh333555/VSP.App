import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/utils/vsp_financial_formatter.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../booking_type_modal.dart';

/// Fixed bottom bar for StadiumDetailsScreen displaying hourly price, deposit info, and "Book Now" button.
class StadiumBottomBookingBar extends StatefulWidget {
  final Stadium stadium;

  const StadiumBottomBookingBar({super.key, required this.stadium});

  @override
  State<StadiumBottomBookingBar> createState() =>
      _StadiumBottomBookingBarState();
}

class _StadiumBottomBookingBarState extends State<StadiumBottomBookingBar> {
  bool _opening = false;

  Future<void> _open(BookingType type) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await BookingEntryFlow.open(context, widget.stadium, type);
    } catch (_) {
      if (mounted) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(
          context,
          ar
              ? 'تعذّر فتح خيارات الحجز. حاول تاني.'
              : 'Could not open booking. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final price = Text(
      '${l10n.pricePerHour}: ${VSPFinancialFormatter.formatCurrency(widget.stadium.basePrice, isArabic: ar)}',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: VSPColors.textPrimary,
        fontWeight: FontWeight.bold,
        fontSize: VspTypeSize.subtitle,
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(
        VSPSpacing.lg,
        VSPSpacing.md,
        VSPSpacing.lg,
        VSPSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              price,
              const SizedBox(height: VSPSpacing.xs),
              PrimaryButton(
                key: const ValueKey('stadium-choose-time'),
                text: ar ? 'اختار الميعاد' : 'Choose a time',
                onPressed: _opening ? null : () => _open(BookingType.personal),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: VSPSpacing.sm,
                children: [
                  TextButton.icon(
                    key: const ValueKey('stadium-private-booking'),
                    onPressed: _opening
                        ? null
                        : () => _open(BookingType.openJoin),
                    icon: const Icon(Iconsax.people_copy, size: 16),
                    label: Text(ar ? 'حجز خاص بدعوة' : 'Private match'),
                  ),
                  TextButton.icon(
                    key: const ValueKey('stadium-team-challenge'),
                    onPressed: _opening
                        ? null
                        : () => _open(BookingType.challenge),
                    icon: const Icon(Iconsax.cup_copy, size: 16),
                    label: Text(ar ? 'تحدي فريق' : 'Team challenge'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
