import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vsp_application/core/repositories/gamification_repository.dart';

const newRpc = 'get_monthly_league_standings';
const oldRpc = 'get_monthly_competitive_ranking';

Future<Object?> read(
  Future<Object?> Function(String, Map<String, dynamic>) send,
) => requestMonthlyLeagueStandings(
  send: send,
  monthKey: '2026-12',
  governorate: ' Aswan ',
  sport: ' football ',
  limit: 50,
  offset: 0,
);

void main() {
  test(
    'canonical result and valid empty standings never use the old RPC',
    () async {
      const result = {'month_key': '2026-12', 'teams': []};
      var calls = 0;
      expect(
        await read((rpc, params) async {
          calls++;
          expect(rpc, newRpc);
          expect(params, {
            'p_month_key': '2026-12',
            'p_governorate': 'Aswan',
            'p_sport': 'football',
            'p_limit': 50,
            'p_offset': 0,
          });
          return result;
        }),
        same(result),
      );
      expect(calls, 1);
    },
  );

  for (final code in ['PGRST202', '42883']) {
    test(
      'only a missing canonical RPC ($code) uses the compatible legacy signature',
      () async {
        final calls = <String>[];
        await read((rpc, params) async {
          calls.add(rpc);
          if (rpc == newRpc) {
            throw PostgrestException(
              message: 'Could not find $newRpc',
              code: code,
            );
          }
          expect(params.containsKey('p_sport'), isFalse);
          expect(params['p_governorate'], 'Aswan');
          return null;
        });
        expect(calls, [newRpc, oldRpc]);
      },
    );
  }

  test(
    'denied access or an unrelated SQL failure cannot show legacy standings',
    () async {
      for (final error in [
        const PostgrestException(message: 'Forbidden', code: '42501'),
        const PostgrestException(message: 'missing helper', code: '42883'),
        StateError('transport disconnected'),
      ]) {
        final calls = <String>[];
        await expectLater(
          read((rpc, _) async {
            calls.add(rpc);
            throw error;
          }),
          throwsA(same(error)),
        );
        expect(calls, [newRpc]);
      }
    },
  );
}
