import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';
import 'package:vsp_application/features/player/widgets/champion/monthly_podium_layout.dart';

MonthlyRankingEntry team(String id, int rank) => MonthlyRankingEntry(
  rank: rank,
  teamId: id,
  teamName: id,
  logoUrl: '',
  governorate: 'Aswan',
  sportType: 'football',
  rankingPoints: 20 - rank,
  matchesPlayed: 10,
  wins: 5,
  draws: 2,
  losses: 3,
  currentShield: TeamShieldTier.none,
  monthKey: '2026-12',
);

void main() {
  test('three unique rank cards and a list starting at actual rank four', () {
    final first = team('first', 1);
    final second = team('second', 2);
    final third = team('third', 3);
    final jointThird = team('joint-third', 3);
    final fourth = team('fourth', 4);
    final jointFourth = team('joint-fourth', 4);
    final fifth = team('fifth', 5);
    final layout = MonthlyPodiumLayout.fromEntries([
      first, second, third, third, jointThird, fifth, fourth, jointFourth,
    ]);

    expect(layout.podium, [first, second, third]);
    expect(layout.standings, [fourth, jointFourth, fifth]);
    expect(layout.otherTopRanks, [jointThird]);
    expect(layout.otherTopRanks.single.rank, 3);
  });

  test('does not invent missing ranks or drop official ties', () {
    final first = team('first', 1);
    final jointFirst = team('joint-first', 1);
    final fourth = team('fourth', 4);
    final layout = MonthlyPodiumLayout.fromEntries([first, jointFirst, fourth]);

    expect(layout.podium, isEmpty);
    expect(layout.standings, [first, jointFirst, fourth]);
    expect(layout.otherTopRanks, isEmpty);
  });
}
