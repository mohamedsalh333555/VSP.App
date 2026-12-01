import 'package:flutter/material.dart';
import '../../../../core/utils/app_date_formatter.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/stadium_provider.dart';
import '../../../../core/providers/booking_provider.dart';
import '../../screens/player_booking_details_screen.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../shared/widgets/banner_slider_widget.dart';
import 'home_feed_sections.dart';
import 'home_stadiums_section.dart';
import 'home_top_bar.dart';

/// محتوى الصفحة الرئيسية للاعب (الشريط العلوي، السلايدر، الملاعب، المباريات، والبطولات)
class HomeFeedContent extends StatelessWidget {
  final Function(int, {Map<String, dynamic>? arguments}) onNavigate;

  const HomeFeedContent({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final upcoming = context.watch<BookingProvider>().upcomingBookings.toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final next = upcoming.firstOrNull;
    final locale = Localizations.localeOf(context).languageCode;
    final ar = locale == 'ar';
    return Column(
      children: [
        HomeTopBar(onNavigate: onNavigate),
        Expanded(
          child: RefreshIndicator(
            color: VSPColors.accent,
            backgroundColor: VSPColors.surface,
            onRefresh: () async {
              context.read<StadiumProvider>().fetchStadiums(isRefresh: true);
              await Future.delayed(const Duration(milliseconds: 800));
            },
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: EdgeInsets.only(bottom: VSPScrollPadding.bottom(context, hasFloatingNavBar: true)),
              child: Column(
                children: [
                  const SizedBox(height: VSPSpacing.sm),
                  if (next != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: VSPSpacing.md,
                      ),
                      child: Card(
                        margin: EdgeInsets.zero,
                        color: VSPColors.surface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(VSPRadius.md),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: VSPSpacing.md,
                            vertical: VSPSpacing.xs,
                          ),
                          leading: const Icon(
                            Icons.event_outlined,
                            color: VSPColors.textSecondary,
                          ),
                          title: Text(
                            ar ? 'حجزك القادم' : 'Upcoming booking',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(next.stadiumName),
                              Text(
                                '${AppDateFormatter.formatDayMonth(next.startTime, locale)} · '
                                '${AppDateFormatter.formatTime(next.startTime, locale)} – '
                                '${AppDateFormatter.formatTime(next.endTime, locale)}',
                              ),
                            ],
                          ),
                          trailing: Icon(
                            ar ? Icons.chevron_left : Icons.chevron_right,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlayerBookingDetailsScreen(
                                booking: next,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: VSPSpacing.lg),
                  ],
                  const HomeStadiumsSection(),
                  const SizedBox(height: VSPSpacing.lg),
                  const BannerSliderWidget(placement: 'home_slider'),
                  const SizedBox(height: VSPSpacing.sm),
                  HomeMatchesSection(onNavigate: onNavigate),
                  const SizedBox(height: VSPSpacing.lg),
                  HomeChampionshipsSection(onNavigate: onNavigate),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
