import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/stadium_provider.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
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
                  const SizedBox(height: VspSpace.compact),
                  const BannerSliderWidget(placement: 'home_slider'),
                  const SizedBox(height: VspSpace.inset),
                  const HomeStadiumsSection(),
                  const SizedBox(height: VSPSpacing.lg),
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
