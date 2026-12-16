typedef TournamentLineupScope = ({
  String captainId,
  String teamId,
  String tournamentId,
});

class TournamentLineupDraft {
  final List<String> memberIds;
  final List<String> guests;

  TournamentLineupDraft(Iterable<String> memberIds, Iterable<String> guests)
      : memberIds = List.unmodifiable(memberIds),
        guests = List.unmodifiable(guests);
}

/// Session memory only. Logout and account switches erase the draft even when
/// the former user signs in again. Payment and order state are never stored.
class TournamentLineupSession {
  static final _sessions = Expando<TournamentLineupSession>();
  final _drafts = <TournamentLineupScope, TournamentLineupDraft>{};
  String? _accountId;
  int _generation = 0;

  int get generation => _generation;

  static TournamentLineupSession bind(
    Object authOwner, {
    required String? Function() currentAccount,
    required void Function(void Function()) addAuthListener,
  }) {
    final existing = _sessions[authOwner];
    if (existing != null) {
      existing.sync(currentAccount());
      return existing;
    }
    final session = TournamentLineupSession()..sync(currentAccount());
    _sessions[authOwner] = session;
    addAuthListener(() => session.sync(currentAccount()));
    return session;
  }

  void sync(String? accountId) {
    if (accountId == _accountId) return;
    _accountId = accountId;
    _generation++;
    _drafts.clear();
  }

  bool owns(TournamentLineupScope scope, int generation) =>
      generation == _generation && _accountId != null &&
      _accountId == scope.captainId && scope.captainId.isNotEmpty &&
      scope.teamId.isNotEmpty && scope.tournamentId.isNotEmpty;

  void save(TournamentLineupScope scope, int generation, {
    required List<String> memberIds, required List<String> guests,
  }) {
    if (!owns(scope, generation)) return;
    _drafts.remove(scope);
    _drafts[scope] = TournamentLineupDraft(memberIds, guests);
    if (_drafts.length > 8) _drafts.remove(_drafts.keys.first);
  }

  TournamentLineupDraft? restore(TournamentLineupScope scope, int generation, {
    required Iterable<String> availableMembers, required int maximum,
  }) {
    if (!owns(scope, generation)) return null;
    final draft = _drafts[scope];
    if (draft == null) return null;
    if (maximum <= 0) return TournamentLineupDraft([], []);
    final allowed = availableMembers.toSet();
    final members = <String>{if (allowed.contains(scope.captainId)) scope.captainId};
    for (final member in draft.memberIds) {
      if (members.length >= maximum) break;
      if (allowed.contains(member)) members.add(member);
    }
    final guests = draft.guests.map((guest) => guest.trim())
        .where((guest) => guest.isNotEmpty).toSet().take(maximum - members.length);
    return TournamentLineupDraft(members, guests);
  }

  void forget(TournamentLineupScope scope, int generation) {
    if (owns(scope, generation)) _drafts.remove(scope);
  }
}
