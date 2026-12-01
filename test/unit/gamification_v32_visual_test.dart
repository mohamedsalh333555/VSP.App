import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/core/ui/tokens/vsp_design_tokens.dart';
import 'package:vsp_application/data/models.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/widgets/champion/champion_podium_components.dart';
import 'package:vsp_application/features/player/widgets/championship_card.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:vsp_application/shared/widgets/gamification/vsp_achievement_card.dart';
import 'package:vsp_application/shared/widgets/gamification/vsp_xp_progress_bar.dart';
import 'package:vsp_application/shared/widgets/team_card_hero.dart';
import 'package:vsp_application/shared/widgets/shields/vsp_shield_badge.dart';

void main() {
  const outDir =
      'docs/audits/gamification-v3.2/flutter_renders';

  setUpAll(() async {
    Future<void> loadFont(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        final bytes = File(f).readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }

    await loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await loadFont('Poppins', [
      'assets/fonts/Poppins-Regular.ttf',
      'assets/fonts/Poppins-Medium.ttf',
      'assets/fonts/Poppins-Bold.ttf',
    ]);
  });

  final sampleTeam = Team(
    id: 't1',
    name: 'أهلي أسوان الخالد',
    captainId: 'u1',
    captainName: 'كريم خالد',
    captainImageUrl: '',
    date: '2026-11-20',
    stadium: 'ملعب أسوان',
    pricePerPerson: 100,
    currentPlayers: 6,
    maxPlayers: 8,
    memberUids: const ['u1', 'u2', 'u3', 'u4', 'u5'],
    wins: 11,
    losses: 1,
    draws: 1,
    matchesPlayed: 13,
    championshipsWon: 2,
    currentWinningStreak: 4,
    currentSeasonXp: 15850,
    lifetimeXp: 28400,
    currentShield: 'immortal',
    governorate: 'Aswan',
  );

  final sampleProfile = TeamGamificationProfile(
    isMember: true,
    isCaptain: true,
    seasonYear: 2027,
    seasonNameAr: 'الموسم الأول 2027',
    seasonNameEn: 'Season 1 2027',
    isOfficialLive: true,
    seasonXp: 15850,
    lifetimeXp: 28400,
    currentShield: TeamShieldTier.immortal,
    highestHistoricalShield: TeamShieldTier.immortal,
    approvedChallenges: 64,
    weightedChallenges: 64.0,
    immortalCount: 1,
    monthKey: '2026-11',
    monthlyRank: 4,
    monthlyRankingPoints: 34,
    monthlyWins: 11,
    monthlyDraws: 1,
    monthlyLosses: 1,
    freeHourAwards: const [],
    achievements: const [],
    seasonHistory: const [],
    strongestTeamResults: const [],
  );

  final sampleChamp = Championship(
    id: 'c1',
    name: 'كأس النيل الذهبي — أسوان',
    type: '6v6 Knockout',
    sportType: 'Football',
    logoUrl: '',
    ownerId: 'o1',
    governorate: 'Aswan',
    startDate: DateTime(2026, 11, 17),
    endDate: DateTime(2026, 11, 30),
    entryFee: 500,
    grandPrize: 5000,
    maxTeams: 16,
    joinedTeams: const ['t1', 't2'],
    status: 'open',
  );

  Widget wrapApp(Widget child, {required Locale locale, required double width}) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: VSPDSGamification.arenaDark,
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: locale.languageCode == 'ar' ? 'Tajawal' : 'Poppins',
        ),
      ),
      home: Scaffold(
        backgroundColor: VSPDSGamification.arenaDark,
        body: Center(
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> captureWidget(
    WidgetTester tester,
    String fileName,
    Widget widget, {
    required Locale locale,
    required double width,
    double height = 760,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: wrapApp(widget, locale: locale, width: width),
      ),
    );
    await tester.runAsync(() async {
      final ctx = boundaryKey.currentContext!;
      for (final p in [
        VSPDSGamificationAssets.campaignArenaHero,
        VSPDSGamificationAssets.strongestTeamBg,
        VSPDSGamificationAssets.championshipBg,
        VSPDSGamificationAssets.shieldImmortal,
        VSPDSGamificationAssets.shieldPlatinum,
        VSPDSGamificationAssets.shieldGold,
        VSPDSGamificationAssets.shieldDiamond,
        VSPDSGamificationAssets.shieldElite,
        VSPDSGamificationAssets.shieldLegendary,
        VSPDSGamificationAssets.podiumCrown1st,
        VSPDSGamificationAssets.podiumSilver2nd,
        VSPDSGamificationAssets.podiumBronze3rd,
        VSPDSGamificationAssets.badgeChampion,
        VSPDSGamificationAssets.badgeStreak,
        VSPDSGamificationAssets.badgeLocked,
        VSPDSGamificationAssets.trophyChampionship,
      ]) {
        await precacheImage(AssetImage(p), ctx);
      }
    });
    await tester.pumpAndSettle();

    final boundary =
        boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        final file = File('$outDir/$fileName.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(byteData.buffer.asUint8List());
      }
    });
  }

  testWidgets('Render Flutter V3.2 Hero, Podium, Achievements, Missions, Championship at 390px & 320px (AR/EN)',
      (tester) async {
    for (final lang in ['ar', 'en']) {
      final locale = Locale(lang);
      final isAr = lang == 'ar';
      for (final width in [390.0, 320.0]) {
        final wTag = width.toInt();

        await captureWidget(
          tester,
          'flutter_hero_${lang}_${wTag}px',
          TeamCardHero(team: sampleTeam, gamificationProfile: sampleProfile),
          locale: locale,
          width: width,
          height: 520,
        );

        await captureWidget(
          tester,
          'flutter_shields_${lang}_${wTag}px',
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 16,
            children: [
              for (final tier in TeamShieldTier.values.where(
                (tier) => tier != TeamShieldTier.none,
              ))
                SizedBox(
                  width: 84,
                  child: VspShieldBadge(
                    tier: tier,
                    size: 72,
                    showLabel: true,
                    isArabic: isAr,
                  ),
                ),
            ],
          ),
          locale: locale,
          width: width,
          height: 360,
        );
        expect(tester.takeException(), isNull);

        await captureWidget(
          tester,
          'flutter_shields_states_${lang}_${wTag}px',
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 14,
            children: [
              VspShieldBadge(tier: TeamShieldTier.none, size: 64, isArabic: isAr, showLabel: true),
              for (final state in VspShieldState.values)
                SizedBox(
                  width: 85,
                  child: Column(
                    children: [
                      VspShieldBadge(
                        tier: TeamShieldTier.diamond,
                        size: 64,
                        isArabic: isAr,
                        displayState: state,
                        showStateMarker: true,
                      ),
                      Text(state.name, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              for (final size in [24.0, 40.0, 56.0, 112.0, 120.0])
                VspShieldBadge(tier: TeamShieldTier.immortal, size: size, isArabic: isAr),
            ],
          ),
          locale: locale,
          width: width,
          height: 620,
        );
        expect(tester.takeException(), isNull);

        await captureWidget(
          tester,
          'flutter_podium_${lang}_${wTag}px',
          Container(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: VSPDSGamification.arenaSurface,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: ChampionPodiumItem(
                    rank: 2,
                    currentShield: TeamShieldTier.gold,
                    name: isAr ? 'نجوم النصر' : 'Nasr Stars',
                    logo: '',
                    points: 37,
                    badgeIcon: Iconsax.medal_star_copy,
                    borderColor: VSPDSGamification.podiumSilver,
                    bgColor: VSPDSGamification.podiumSilverSurface,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ChampionPodiumItem(
                    rank: 1,
                    currentShield: TeamShieldTier.immortal,
                    name: isAr ? 'نيل النيل' : 'Nile FC',
                    logo: '',
                    points: 41,
                    badgeIcon: Iconsax.crown_1_copy,
                    borderColor: VSPDSGamification.podiumGold,
                    bgColor: VSPDSGamification.podiumGoldSurface,
                    isCenter: true,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: ChampionPodiumItem(
                    rank: 3,
                    currentShield: TeamShieldTier.diamond,
                    name: isAr ? 'نيل المجد' : 'Nile Glory',
                    logo: '',
                    points: 36,
                    badgeIcon: Iconsax.award_copy,
                    borderColor: VSPDSGamification.podiumBronze,
                    bgColor: VSPDSGamification.podiumBronzeSurface,
                  ),
                ),
              ],
            ),
          ),
          locale: locale,
          width: width,
          height: 290,
        );

        await captureWidget(
          tester,
          'flutter_achievements_${lang}_${wTag}px',
          Column(
            children: [
              VspAchievementSpotlight(
                title: isAr ? 'بطل البطولات' : 'Cup Champion',
                description: isAr ? 'التتويج بلقب بطولة رسمية' : 'Win an official championship',
                isArabic: isAr,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: VspAchievementCard(
                      title: isAr ? 'سلسلة 3 انتصارات' : '3-Win Streak',
                      description: isAr ? '3 انتصارات متتالية' : '3 consecutive wins',
                      icon: Iconsax.flash_1_copy,
                      achievementCode: 'streak',
                      isUnlocked: true,
                      isArabic: isAr,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: VspAchievementCard(
                      title: isAr ? 'سلسلة 10 انتصارات' : '10-Win Streak',
                      description: isAr ? '10 انتصارات بدون هزيمة' : '10 unbeaten wins',
                      icon: Iconsax.lock_1_copy,
                      achievementCode: 'streak',
                      isUnlocked: false,
                      isArabic: isAr,
                    ),
                  ),
                ],
              ),
            ],
          ),
          locale: locale,
          width: width,
          height: 390,
        );

        await captureWidget(
          tester,
          'flutter_championship_${lang}_${wTag}px',
          ChampionshipCard(championship: sampleChamp, width: width - 24),
          locale: locale,
          width: width,
          height: 310,
        );

        await captureWidget(
          tester,
          'flutter_missions_bar_${lang}_${wTag}px',
          Container(
            padding: const EdgeInsets.all(12),
            color: VSPDSGamification.arenaSurface,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VspSegmentedXpBar(totalSteps: 8, completedSteps: 6, activeColor: VSPDSGamification.missionCyan),
                SizedBox(height: 8),
                VspSegmentedXpBar(totalSteps: 5, completedSteps: 4, activeColor: VSPDSGamification.missionAmber),
                SizedBox(height: 8),
                VspSegmentedXpBar(totalSteps: 6, completedSteps: 5, activeColor: VSPDSGamification.missionPurple),
              ],
            ),
          ),
          locale: locale,
          width: width,
          height: 120,
        );
      }
    }
  });
}
