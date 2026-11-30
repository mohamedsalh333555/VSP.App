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
                  const SizedBox(height: 10),
                  if (next != null)
                    ListTile(
                      title: Text(next.stadiumName),
                      subtitle: Text('${ar ? "حجزي القادم" : "Upcoming booking"} · ${AppDateFormatter.formatDayMonth(next.startTime, locale)} · ${AppDateFormatter.formatTime(next.startTime, locale)} – ${AppDateFormatter.formatTime(next.endTime, locale)}'),
                      leading: const Icon(Icons.event_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerBookingDetailsScreen(booking: next))),
                    )
                  else
                    Align(alignment: AlignmentDirectional.centerStart, child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
                      child: Text(ar ? 'احجز ملعب' : 'Book a pitch', style: Theme.of(context).textTheme.titleLarge),
                    )),
                  const SizedBox(height: 14),
                  const HomeStadiumsSection(),
                  const SizedBox(height: 16),
                  const BannerSliderWidget(placement: 'home_slider'),
                  HomeMatchesSection(onNavigate: onNavigate),
                  const SizedBox(height: 16),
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
