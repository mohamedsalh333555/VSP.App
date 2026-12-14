import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/chat_repository.dart';
import '../../../core/repositories/report_repository.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_financial_formatter.dart';
import '../../../data/models.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../../../shared/widgets/vsp_payment_summary_card.dart';
import '../../../core/utils/vsp_feedback.dart';
import 'chat_screen.dart';

class PlayerBookingDetailsScreen extends StatelessWidget {
  final Booking booking;
  const PlayerBookingDetailsScreen({super.key, required this.booking});

  String _type(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    switch (booking.bookingType) {
      case BookingType.personal: return ar ? 'حجز عادي' : 'Solo Booking';
      case BookingType.team: return ar ? 'حجز فريق' : 'Team Booking';
      case BookingType.challenge: return ar ? 'تحدي' : 'Challenge';
      case BookingType.matchup: return ar ? 'مواجهة' : 'Matchup';
      case BookingType.openJoin: return ar ? 'مباراة تجميعية' : 'Open Join';
      case BookingType.maintenance: return ar ? 'صيانة' : 'Maintenance';
    }
  }

  Future<void> _reportOwnerIssue(BuildContext context) async {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    var enteredReason = '';
    var enteredDetails = '';
    final submitted = await showDialog<({String reason, String details})>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ar ? 'إبلاغ عن مشكلة بالملعب/المالك' : 'Report Stadium/Owner Issue'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ar ? 'سيتم ربط البلاغ بهذا الحجز لإتاحة المراجعة الإدارية.' : 'The report will be linked to this booking for administrative review.',
              style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label),
            ),
            const SizedBox(height: VSPSpacing.md),
            TextField(onChanged: (value) => enteredReason = value, decoration: InputDecoration(hintText: ar ? 'سبب البلاغ' : 'Reason')),
            const SizedBox(height: VSPSpacing.sm),
            TextField(onChanged: (value) => enteredDetails = value, maxLines: 3, decoration: InputDecoration(hintText: ar ? 'تفاصيل إضافية (اختياري)' : 'Additional details (optional)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'إلغاء' : 'Cancel')),
          ElevatedButton(
            onPressed: () {
              final reason = enteredReason.trim();
              if (reason.isEmpty) {
                Navigator.pop(ctx);
              } else {
                Navigator.pop(ctx, (reason: reason, details: enteredDetails.trim()));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: VSPColors.error, foregroundColor: Colors.white),
            child: Text(ar ? 'إرسال البلاغ' : 'Submit Report'),
          ),
        ],
      ),
    );
    if (submitted == null || !context.mounted) return;

    final uid = context.read<AuthProvider>().currentUser?.id;
    if (uid == null || booking.ownerId.isEmpty) return;
    final ok = await ReportRepository().reportEntity(
      reporterId: uid,
      targetId: booking.ownerId,
      targetType: 'user',
      reason: submitted.reason,
      details: submitted.details.isEmpty ? null : submitted.details,
      contextType: 'booking',
      contextId: booking.id,
      bookingId: booking.id,
    );
    if (context.mounted) {
      VSPFeedback.showSuccess(
        context,
        ok
            ? (ar ? 'تم إرسال البلاغ للمراجعة الإدارية.' : 'Report submitted for administrative review.')
            : (ar ? 'تعذر إرسال البلاغ.' : 'Could not submit report.'),
      );
    }
  }

  Future<void> _openChat(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final me = auth.currentUser?.id;
    if (me == null) return;
    final candidates = <String>[booking.ownerId, booking.createdByUserId, ...booking.joinedUserIds];
    final other = candidates.firstWhere((id) => id.isNotEmpty && id != me, orElse: () => '');
    if (other.isEmpty) {
      VSPFeedback.showError(context, Localizations.localeOf(context).languageCode == 'ar'
          ? 'لا يوجد طرف مؤهل للمحادثة لهذا الحجز.'
          : 'No eligible chat participant exists for this booking.');
      return;
    }
    try {
      final contextType = booking.bookingType == BookingType.challenge ? 'challenge' : 'booking';
      final chat = await ChatRepository().getOrCreateDirectChat(
        otherUserId: other,
        isArabic: Localizations.localeOf(context).languageCode == 'ar',
        contextType: contextType,
        contextId: booking.id,
      );
      final chatId = chat['id']?.toString();
      if (chatId == null || !context.mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatScreen(booking: booking, conversationId: chatId, otherUserId: other),
      ));
    } catch (_) {
      if (context.mounted) {
        VSPFeedback.showError(context, Localizations.localeOf(context).languageCode == 'ar'
            ? 'تعذر فتح المحادثة.'
            : 'Could not open the chat.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background, elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(ar ? 'تفاصيل الحجز' : 'Booking Details'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(VSPSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(VSPSpacing.lg),
            decoration: BoxDecoration(
              color: VSPColors.surface,
              borderRadius: BorderRadius.circular(VSPRadius.card),
              border: Border.all(color: VSPColors.divider),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LayoutBuilder(builder: (context, constraints) {
                final stadiumName = Text(
                  booking.stadiumName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                );
                final status = VSPStatusPill(
                  label: VSPFinancialFormatter.localizeBookingStatus(booking.status, isArabic: ar),
                  color: VSPFinancialFormatter.statusColor(booking.status),
                );
                final largeText = MediaQuery.textScalerOf(context).scale(VspTypeSize.body) > 18;
                if (constraints.maxWidth < 260 || largeText) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [stadiumName, const SizedBox(height: VSPSpacing.xs), status],
                  );
                }
                return Row(children: [
                  Expanded(child: stadiumName),
                  const SizedBox(width: VSPSpacing.sm),
                  status,
                ]);
              }),
              const SizedBox(height: VSPDSSpacing.xs),
              Text(_type(context), style: const TextStyle(color: VSPDSSemanticColors.accent, fontWeight: FontWeight.bold)),
              const SizedBox(height: VSPDSSpacing.md),
              _row(Iconsax.calendar_1_copy, ar ? 'التاريخ' : 'Date', VSPFinancialFormatter.formatDate(booking.startTime, isArabic: ar)),
              _row(Iconsax.clock_copy, ar ? 'الوقت' : 'Time', VSPFinancialFormatter.formatTimeRange(booking.startTime, booking.endTime, isArabic: ar)),
            ]),
          ),
          const SizedBox(height: VSPDSSpacing.md),
          VSPPaymentSummaryCard(
            baseAmount: booking.totalPrice,
            playerVspFee: booking.vspCommission > 0 ? booking.totalPrice * 0.05 : null,
            gatewayFee: booking.gatewayFee > 0 ? booking.gatewayFee : null,
            totalAmount: booking.grossAmountCharged > 0 ? booking.grossAmountCharged : booking.totalPrice,
            paymentStatus: booking.paymentStatus,
            isArabic: ar,
          ),
          const SizedBox(height: VSPSpacing.md),
          ElevatedButton.icon(
            onPressed: () => _openChat(context),
            icon: const Icon(Iconsax.message_copy, color: Colors.black),
            label: Text(ar ? 'المحادثة المرتبطة بالحجز' : 'Chat with the related participant'),
            style: ElevatedButton.styleFrom(backgroundColor: VSPColors.accent, foregroundColor: Colors.black),
          ),
          const SizedBox(height: VSPSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => _reportOwnerIssue(context),
            icon: const Icon(Iconsax.flag_copy, color: VSPColors.warning),
            label: Text(ar ? 'الإبلاغ عن مشكلة بالملعب/المالك' : 'Report Stadium/Owner Issue'),
            style: OutlinedButton.styleFrom(
              foregroundColor: VSPColors.warning,
              side: const BorderSide(color: VSPColors.warning),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: VSPSpacing.sm),
      child: Row(children: [
        Icon(icon, size: 18, color: VSPColors.accent),
        const SizedBox(width: VSPSpacing.sm),
        Text('$label: ', style: const TextStyle(color: VSPColors.textSecondary)),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w800))),
      ]),
    );
  }
}
