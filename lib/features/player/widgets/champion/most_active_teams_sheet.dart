import 'package:flutter/material.dart';

import '../../../../core/ui/tokens/vsp_design_tokens.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../shared/widgets/shields/vsp_shield_badge.dart';
import '../../../../shared/widgets/vsp_error_state.dart';

/// Annual activity ranking. The initial read belongs to this sheet instance,
/// not the draggable builder, which can run repeatedly as the sheet resizes.
class MostActiveTeamsSheet extends StatefulWidget {
  final Future<List<MostActiveTeamEntry>> Function() loadRanking;

  const MostActiveTeamsSheet({super.key, required this.loadRanking});

  @override
  State<MostActiveTeamsSheet> createState() => _MostActiveTeamsSheetState();
}

class _MostActiveTeamsSheetState extends State<MostActiveTeamsSheet> {
  late Future<List<MostActiveTeamEntry>> _ranking;

  @override
  void initState() {
    super.initState();
    _ranking = Future.sync(widget.loadRanking);
  }

  void _retry() {
    final nextRanking = Future.sync(widget.loadRanking);
    setState(() {
      _ranking = nextRanking;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      maxChildSize: 0.9,
      minChildSize: 0.45,
      expand: false,
      builder: (_, scrollController) => FutureBuilder<List<MostActiveTeamEntry>>(
        future: _ranking,
        builder: (_, snapshot) {
          final rows = snapshot.data ?? const <MostActiveTeamEntry>[];
          final isWaiting = snapshot.connectionState != ConnectionState.done;
          return CustomScrollView(
            controller: scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  VSPDSSpacing.pageHorizontal,
                  VSPDSSpacing.fieldGap,
                  VSPDSSpacing.pageHorizontal,
                  VSPDSSpacing.fieldGap,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: VSPDSizes.avatarSm,
                          height: VSPDSSpacing.xxs,
                          decoration: BoxDecoration(
                            color: VSPColors.white24,
                            borderRadius:
                                BorderRadius.circular(VSPDSRadius.grabHandle),
                          ),
                        ),
                      ),
                      const SizedBox(height: VSPDSSpacing.fieldGap),
                      Text(
                        isArabic
                            ? 'الفرق الأكثر نشاطًا (التصنيف السنوي)'
                            : 'Most Active Teams (Annual)',
                        style: const TextStyle(
                          color: VSPColors.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: VSPDSTypeScale.title,
                        ),
                      ),
                      const SizedBox(height: VSPDSSpacing.xxs),
                      Text(
                        isArabic
                            ? 'يعتمد على التحديات المعتمدة خلال الموسم، مستقلًا عن ترتيب الشهر ونقاط XP.'
                            : 'Based on approved challenges this season, separate from monthly standings and XP.',
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontSize: VSPDSTypeScale.label,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isWaiting || snapshot.hasError || rows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(VSPDSSpacing.pageHorizontal),
                    child: isWaiting
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: VSPColors.accent,
                            ),
                          )
                        : snapshot.hasError
                            ? VSPErrorState(
                                onRetry: _retry,
                                customMessage: isArabic
                                    ? 'تعذر تحميل ترتيب الفرق الأكثر نشاطًا.'
                                    : 'Could not load the most active teams.',
                                retryButtonText:
                                    isArabic ? 'حاول مرة أخرى' : 'Try again',
                              )
                            : Center(
                                child: Text(
                                  isArabic
                                      ? 'لا توجد تحديات مكتملة في هذا الموسم حتى الآن.'
                                      : 'No completed challenges recorded yet.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: VSPColors.textSecondary,
                                  ),
                                ),
                              ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(VSPDSSpacing.pageHorizontal),
                  sliver: SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (_, index) {
                      final row = rows[index];
                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: VSPDSSpacing.controlGap,
                        ),
                        child: ListTile(
                          tileColor: VSPColors.surfaceAlt,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(VSPRadius.md),
                          ),
                          leading: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '#${row.activityRank}',
                                style: const TextStyle(
                                  color: VSPColors.textPrimary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: VSPDSSpacing.controlGap),
                              VspShieldBadge(
                                tier: row.currentShield,
                                size: VSPDSizes.iconXl,
                                isArabic: isArabic,
                              ),
                            ],
                          ),
                          title: Text(
                            row.teamName,
                            style: const TextStyle(
                              color: VSPColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: VSPDSTypeScale.body,
                            ),
                          ),
                          subtitle: Text(
                            '${row.governorate} • ${row.seasonYear}',
                            style: const TextStyle(
                              color: VSPColors.textSecondary,
                              fontSize: VSPDSTypeScale.caption,
                            ),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                isArabic
                                    ? '${row.approvedChallenges} تحدٍ'
                                    : '${row.approvedChallenges} ch',
                                style: const TextStyle(
                                  color: VSPColors.textPrimary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: VSPDSTypeScale.body,
                                ),
                              ),
                              Text(
                                '${row.seasonXp.toStringAsFixed(0)} XP',
                                style: const TextStyle(
                                  color: VSPColors.textSecondary,
                                  fontSize: VSPDSTypeScale.caption,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
