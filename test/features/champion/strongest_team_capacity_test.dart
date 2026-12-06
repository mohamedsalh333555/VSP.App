import 'package:flutter_test/flutter_test.dart';
import 'package:vsp_application/data/models/team_gamification_models.dart';

void main() {
  StrongestTeamEvent event(int? max, int? confirmed) =>
      StrongestTeamEvent.fromJson(<String, dynamic>{
        'max_teams': max,
        'confirmed_team_count': confirmed,
      });

  test('team capacity comes from configured limit and exact confirmed count', () {
    expect(event(6, 4).hasCapacity, isTrue);
    expect(event(6, 6).hasCapacity, isFalse);
    expect(event(2, 2).hasCapacity, isFalse);
    expect(event(2, 1).hasCapacity, isTrue);
    expect(event(6, null).hasCapacity, isFalse);
    expect(event(null, 0).hasCapacity, isFalse);
  });
}
