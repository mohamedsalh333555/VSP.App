import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/core/ui/tokens/vsp_tokens.dart';
import 'package:vsp_application/shared/widgets/primary_button.dart';
import 'package:vsp_application/core/ui/components/vsp_card.dart';

class MatchResultModal extends StatefulWidget {
 final Booking booking;
 final String submittingTeamId;
 final Future<void> Function(MatchOutcome outcome, double? rating, String? review) onConfirm;

 const MatchResultModal({
 super.key, 
 required this.booking,
 required this.submittingTeamId,
 required this.onConfirm,
 });

 @override
 State<MatchResultModal> createState() => _MatchResultModalState();
}

class _MatchResultModalState extends State<MatchResultModal> {
 bool _isSubmitting = false;
 int _selectedIndex = -1; // -1: None, 0: We Won, 1: Draw, 2: We Lost
 double _rating = 0;
 final TextEditingController _reviewController = TextEditingController();

 @override
 void dispose() {
 _reviewController.dispose();
 super.dispose();
 }

 @override
 Widget build(BuildContext context) {
 final isArabic = Localizations.localeOf(context).languageCode == 'ar';

 return Dialog(
 insetPadding: const EdgeInsets.symmetric(
 horizontal: VSPSpacing.md, vertical: VSPSpacing.lg,
 ),
 child: SingleChildScrollView(
 padding: const EdgeInsets.all(VSPSpacing.lg),
 child: Column(
 mainAxisSize: MainAxisSize.min,
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 // Header
 Row(
 mainAxisAlignment: MainAxisAlignment.spaceBetween,
 children: [
 Expanded(
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Text(
 isArabic ? 'تأكيد نتيجة المباراة' : 'Confirm Match Result',
 style: Theme.of(context).textTheme.titleLarge,
 ),
 const SizedBox(height: VSPSpacing.xs),
 Text(
 isArabic ? 'اختار النتيجة من منظور فريقك.' : 'Choose the result for your team.',
 style: Theme.of(context).textTheme.labelSmall?.copyWith(
 color: VSPColors.textSecondary,
 ),
 ),
 ],
 ),
 ),
 IconButton(
 onPressed: () => Navigator.pop(context),
 icon: const Icon(Iconsax.close_circle_copy, color: VSPColors.textPrimary),
 tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
 ),
 ],
 ),
 const SizedBox(height: VSPSpacing.lg),

 // Match Info Card
 VSPCard(
 color: VSPColors.surfaceAlt,
 child: Column(
 children: [
 // Teams 
 Row(
 mainAxisAlignment: MainAxisAlignment.spaceAround,
 children: [
 Expanded(child: _buildTeamDisplay(widget.booking.playerTeamName ?? (isArabic ? 'فريقك' : 'Your Team'))),
 Text(
 'VS',
 style: Theme.of(context).textTheme.titleMedium?.copyWith(
 color: VSPColors.accent,
 fontStyle: FontStyle.italic,
 ),
 ),
 Expanded(child: _buildTeamDisplay(widget.booking.opponentTeamName ?? (isArabic ? 'المنافس' : 'Opponent'))),
 ],
 ),
 const SizedBox(height: VSPSpacing.lg),
 const Divider(color: VSPColors.divider, height: 1),
 const SizedBox(height: VSPSpacing.md),
 // Details
 Row(
 mainAxisAlignment: MainAxisAlignment.spaceBetween,
 children: [
 Expanded(child: _buildDetailItem(isArabic ? 'التاريخ' : 'Date', widget.booking.formattedDate)),
 Expanded(child: _buildDetailItem(isArabic ? 'الملعب' : 'Stadium', widget.booking.stadiumName)),
 Expanded(child: _buildDetailItem(isArabic ? 'السعر' : 'Price', '${widget.booking.totalPrice.toInt()} ${widget.booking.currency}')),
 ],
 ),
 ],
 ),
 ),
 const SizedBox(height: VSPSpacing.xxl),

 // Selection Options
 _buildSelectionOption(0, isArabic ? 'فزنا بالمباراة ' : 'We Won', Iconsax.cup_copy, VSPColors.warning),
 const SizedBox(height: VSPSpacing.md),
 _buildSelectionOption(1, isArabic ? 'تعادل ' : 'Draw', Iconsax.repeat_copy, VSPColors.info),
 const SizedBox(height: VSPSpacing.md),
 _buildSelectionOption(2, isArabic ? 'خسرنا المباراة' : 'We Lost', Iconsax.warning_2_copy, VSPColors.error),

 const SizedBox(height: VSPSpacing.lg),
 const Divider(color: VSPColors.divider),
 const SizedBox(height: VSPSpacing.lg),

 // Rating Section
 _buildRatingSection(isArabic),

 const SizedBox(height: VSPSpacing.xxxl),
 // Actions
 Row(
 children: [
 Expanded(
 child: PrimaryButton(
 text: isArabic ? 'إلغاء' : 'Cancel',
 height: 48,
 color: VSPColors.surfaceAlt,
 textColor: VSPColors.textPrimary,
 onPressed: () => Navigator.pop(context),
 ),
 ),
 const SizedBox(width: VSPSpacing.md),
 Expanded(
 child: PrimaryButton(
 text: isArabic ? 'إرسال النتيجة' : 'Submit Result',
 height: 48,
 onPressed: _selectedIndex == -1 || _isSubmitting ? null : _handleSubmit,
 isLoading: _isSubmitting,
 ),
 ),
 ],
 ),
 ],
 ),
 ),
 );
 }

 Future<void> _handleSubmit() async {
 if (_isSubmitting || _selectedIndex == -1) return;
 setState(() => _isSubmitting = true);
 late MatchOutcome outcome;

 final isHome = widget.submittingTeamId == widget.booking.playerTeamId;

 if (_selectedIndex == 0) { // We Won
 outcome = isHome ? MatchOutcome.homeWin : MatchOutcome.awayWin;
 } else if (_selectedIndex == 1) { // Draw
 outcome = MatchOutcome.draw;
 } else { // We Lost
 outcome = isHome ? MatchOutcome.awayWin : MatchOutcome.homeWin;
 }

 try {
   await widget.onConfirm(
     outcome,
     _rating > 0 ? _rating : null,
     _reviewController.text.trim().isNotEmpty ? _reviewController.text.trim() : null,
   );
 } finally {
   if (mounted) setState(() => _isSubmitting = false);
 }

 }

 Widget _buildRatingSection(bool isArabic) {
 return Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Text(
 isArabic ? 'تقييم الملعب (اختياري)' : 'Rate the Stadium (Optional)',
 style: Theme.of(context).textTheme.titleSmall,
 ),
 const SizedBox(height: VSPSpacing.sm),
 Wrap(
 alignment: WrapAlignment.center,
 children: List.generate(5, (index) {
 return GestureDetector(
 onTap: () {
 setState(() {
 _rating = index + 1.0;
 });
 },
 child: Icon(
 index < _rating ? Iconsax.star_1_copy : Iconsax.star_copy,
 color: VSPColors.warning,
 size: 32,
 ),
 );
 }),
 ),
 const SizedBox(height: VSPSpacing.md),
 TextField(
 controller: _reviewController,
 style: Theme.of(context).textTheme.bodySmall,
 maxLines: 2,
 decoration: InputDecoration(
 hintText: isArabic ? 'اكتب تقييمك وانطباعك...' : 'Write a review...',
 hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(color: VSPColors.textSecondary.withValues(alpha: 0.5)),
 filled: true,
 fillColor: VSPColors.surfaceAlt,
 border: OutlineInputBorder(
 borderRadius: BorderRadius.circular(VSPRadius.md),
 borderSide: BorderSide.none,
 ),
 contentPadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md, vertical: VSPSpacing.sm),
 ),
 ),
 ],
 );
 }

 Widget _buildSelectionOption(int index, String label, IconData icon, Color activeColor) {
 final isSelected = _selectedIndex == index;
 return Semantics(
 button: true,
 selected: isSelected,
 child: InkWell(
 borderRadius: BorderRadius.circular(VSPRadius.md),
 onTap: () => setState(() => _selectedIndex = index),
 child: Container(
 width: double.infinity,
 padding: const EdgeInsets.symmetric(vertical: VSPSpacing.md, horizontal: VSPSpacing.lg),
 decoration: BoxDecoration(
 color: isSelected ? activeColor.withValues(alpha: 0.1) : VSPColors.surfaceAlt,
 borderRadius: BorderRadius.circular(VSPRadius.md),
 border: Border.all(
 color: isSelected ? activeColor : VSPColors.divider,
 width: 1.5,
 ),
 ),
 child: Row(
 children: [
 Icon(icon, color: isSelected ? activeColor : VSPColors.textSecondary),
 const SizedBox(width: VSPSpacing.md),
 Expanded(child: Text(
 label,
 style: Theme.of(context).textTheme.bodyLarge?.copyWith(
 color: isSelected ? VSPColors.textPrimary : VSPColors.textSecondary,
 fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
 ),
 )),
 if (isSelected)
 Icon(Iconsax.tick_circle_copy, color: activeColor),
 ],
 ),
 ),
 ),
 );
 }

 Widget _buildTeamDisplay(String name) {
 return Column(
 children: [
 Container(
 width: 50,
 height: 50,
 decoration: BoxDecoration(
 color: VSPColors.surface,
 shape: BoxShape.circle,
 border: Border.all(color: VSPColors.divider),
 ),
 child: const Icon(Iconsax.cup_copy, color: VSPColors.textSecondary),
 ),
 const SizedBox(height: VSPSpacing.sm),
 SizedBox(
 width: 80,
 child: Text(
 name,
 style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold),
 textAlign: TextAlign.center,
 maxLines: 1,
 overflow: TextOverflow.ellipsis,
 ),
 ),
 ],
 );
 }

 Widget _buildDetailItem(String label, String value) {
 return Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Text(
 label,
 style: Theme.of(context).textTheme.labelSmall?.copyWith(
 color: VSPColors.textSecondary,
 ),
 ),
 const SizedBox(height: VSPSpacing.xs),
 Text(
 value,
 style: Theme.of(context).textTheme.labelSmall?.copyWith(
 color: VSPColors.textPrimary,
 fontWeight: FontWeight.bold,
 ),
 ),
 ],
 );
 }
}


