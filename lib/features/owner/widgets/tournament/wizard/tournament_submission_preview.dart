import 'package:flutter/material.dart';
import '../../../../../core/ui/tokens/vsp_tokens.dart';

class TournamentSubmissionPreview extends StatelessWidget {
  const TournamentSubmissionPreview({
    super.key,
    required this.tournamentName,
    required this.governorate,
    required this.format,
    required this.teamCount,
    required this.entryFee,
    required this.prize,
    required this.start,
    required this.end,
    required this.isEditing,
  });

  final String tournamentName,
      governorate,
      format,
      teamCount,
      entryFee,
      prize,
      start,
      end;
  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final formatLabel = switch (format) {
      'Cup' => ar ? 'خروج المغلوب' : 'Knockout',
      'League' => ar ? 'دوري' : 'League',
      'GroupsAndKnockout' =>
        ar ? 'مجموعات ثم خروج المغلوب' : 'Groups then knockout',
      _ => format,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(
        ar ? 'راجع البطولة قبل الحفظ' : 'Review tournament before saving',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tournamentName, style: Theme.of(context).textTheme.titleMedium),
          Text('${ar ? 'المحافظة' : 'Governorate'}: $governorate'),
          Text('${ar ? 'نظام البطولة' : 'Format'}: $formatLabel'),
          Text('${ar ? 'عدد الفرق' : 'Teams'}: $teamCount'),
          Text('${ar ? 'البداية' : 'Starts'}: $start'),
          Text('${ar ? 'النهاية' : 'Ends'}: $end'),
          Text('${ar ? 'رسم الاشتراك' : 'Entry fee'}: $entryFee'),
          Text('${ar ? 'قيمة الجائزة' : 'Prize amount'}: $prize'),
          if (!isEditing) ...[
            const SizedBox(height: VSPSpacing.sm),
            Text(
              ar
                  ? 'البطولة الجديدة هتروح لمراجعة الإدارة ومش هتتنشر فورًا.'
                  : 'The new tournament goes to admin review. It will not be published immediately.',
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey('tournament-preview-back'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(ar ? 'رجوع للتعديل' : 'Back to editing'),
        ),
        FilledButton(
          key: const ValueKey('tournament-preview-submit'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            isEditing
                ? (ar ? 'احفظ التغييرات' : 'Save changes')
                : (ar ? 'ابعت للمراجعة' : 'Send for review'),
          ),
        ),
      ],
    );
  }
}
