import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/gamification_repository.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/repositories/user_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_design_tokens.dart' show VSPDSGamification;
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../data/models/team_models.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/vsp_error_state.dart';
import '../../../../shared/widgets/vsp_team_monogram.dart';

typedef StrongestTeamData = ({
  List<StrongestTeamEvent> events,
  List<Team> teams,
  String? viewerId,
});

/// Official VSP Strongest Team Championship Tab (Replaces legacy 1vs1 tab).
/// - The event specifies team capacity; 5 players per team include 1 goalkeeper.
/// - 5 skill tests (Speed, Moving Ball Shooting, Penalties, First Touch, Final 1v1).
/// - XP Rewards: 1st=1400, 2nd=1100, 3rd=800, 4th=600 (independent from Ranking).
class StrongestTeamTab extends StatefulWidget {
  final String selectedLocation;
  final VoidCallback onRetry;
  final Future<StrongestTeamData> Function(String governorate)? loadSnapshot;

  const StrongestTeamTab({
    super.key,
    required this.selectedLocation,
    required this.onRetry,
    this.loadSnapshot,
  });

  @override
  State<StrongestTeamTab> createState() => _StrongestTeamTabState();
}

class _StrongestTeamTabState extends State<StrongestTeamTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _isLoading = true;
  String? _error;
  List<StrongestTeamEvent> _events = const [];
  List<Team> _viewerTeams = const [];
  String? _viewerId;
  int _requestSerial = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant StrongestTeamTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLocation != widget.selectedLocation) {
      _loadData();
    }
  }

  Future<StrongestTeamData> _fetchSnapshot(String governorate) async {
    final uid = context.read<AuthProvider>().currentUser?.uid;
    final repository = context.read<GamificationRepository?>() ?? GamificationRepository.instance;
    final events = await repository.getStrongestTeamEvents(
      governorate: governorate,
      throwOnError: true,
    );
    final teams = uid != null && uid.isNotEmpty
        ? await TeamRepository().getTeamsForUser(uid)
        : <Team>[];
    return (events: events, teams: teams, viewerId: uid);
  }

  Future<void> _loadData() async {
    final request = ++_requestSerial;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final snapshot = await (widget.loadSnapshot ?? _fetchSnapshot)(
        widget.selectedLocation,
      );
      if (!mounted || request != _requestSerial) return;
      setState(() {
        _events = snapshot.events;
        _viewerTeams = snapshot.teams;
        _viewerId = snapshot.viewerId;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || request != _requestSerial) return;
      setState(() {
        _error = Localizations.localeOf(context).languageCode == 'ar'
            ? 'تعذّر تحميل بطولات أقوى فريق. حاول مرة أخرى.'
            : 'Could not load Strongest Team events. Try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openRegistrationModal(
    BuildContext context,
    StrongestTeamEvent event,
    Team selectedTeam,
    bool isArabic,
  ) async {
    final access = _registrationAccess(event, isArabic);
    if (access.team?.id != selectedTeam.id) return;

    final memberData = await UserRepository().getUsersByIds(selectedTeam.memberUids);
    if (!context.mounted) return;

    final Set<String> selectedIds = {};
    String? gkId;
    bool isSubmitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSPColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isValid = selectedIds.length == 5 && gkId != null && selectedIds.contains(gkId);
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).padding.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'تسجيل فريق ${selectedTeam.name}' : 'Register ${selectedTeam.name}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: VspTypeSize.title),
                ),
                const SizedBox(height: VSPSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(VspSpace.compact),
                  decoration: BoxDecoration(
                    color: VSPColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(VSPRadius.md),
                    border: Border.all(color: VSPColors.divider),
                  ),
                  child: Text(
                    isArabic
                        ? 'اختر خمسة لاعبين من فريقك للمشاركة في البطولة، على أن يكون من بينهم حارس مرمى. توجد جائزة خاصة لأفضل حارس مرمى.'
                        : 'Select exactly 5 players from your team, including a goalkeeper. There is a special award for Best Goalkeeper.',
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.label, height: 1.4),
                  ),
                ),
                const SizedBox(height: VSPSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: memberData.length,
                    itemBuilder: (_, i) {
                      final u = memberData[i];
                      final isSelected = selectedIds.contains(u.uid);
                      final isGk = gkId == u.uid;
                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: VSPColors.accent,
                        checkColor: Colors.black,
                        title: Text(u.name ?? u.email, style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.body)),
                        subtitle: isSelected
                            ? GestureDetector(
                                onTap: () => setModalState(() => gkId = u.uid),
                                child: Text(
                                  isGk
                                      ? (isArabic ? '🧤 حارس المرمى المختار' : '🧤 Selected Goalkeeper')
                                      : (isArabic ? 'اضغط لتعيينه حارس مرمى' : 'Tap to set as Goalkeeper'),
                                  style: TextStyle(
                                    color: isGk ? VSPColors.warning : VSPColors.textSecondary,
                                    fontSize: VspTypeSize.label,
                                    fontWeight: isGk ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              )
                            : null,
                        onChanged: (val) {
                          setModalState(() {
                            if (val == true) {
                              if (selectedIds.length < 5) {
                                selectedIds.add(u.uid);
                              }
                            } else {
                              selectedIds.remove(u.uid);
                              if (gkId == u.uid) gkId = null;
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: VSPSpacing.md),
                PrimaryButton(
                  text: isArabic ? 'تأكيد التسجيل مجانًا' : 'Confirm free registration',
                  isLoading: isSubmitting,
                  onPressed: (!isValid || isSubmitting)
                      ? null
                      : () async {
                          setModalState(() => isSubmitting = true);
                          try {
                            final res = await GamificationRepository.instance.joinStrongestTeamEvent(
                              eventId: event.id,
                              teamId: selectedTeam.id,
                              selectedPlayerIds: selectedIds.toList(),
                              goalkeeperUserId: gkId!,
                            );
                            if (res['error'] == 'EVENT_FULL' || res['error'] == 'EVENT_FULL_MAX_4_TEAMS') {
                              if (!ctx.mounted || !mounted) return;
                              Navigator.pop(ctx);
                              VSPFeedback.showWarning(context, isArabic ? 'اكتمل عدد الفرق المسجلة.' : 'This event is full.');
                              _loadData();
                              return;
                            }
                            if (res['success'] != true) {
                              throw Exception(res['error']?.toString() ?? 'Registration failed');
                            }
                            if (!ctx.mounted || !mounted) return;
                            Navigator.pop(ctx);
                            if (res['requires_payment'] == true) {
                              VSPFeedback.showWarning(
                                context,
                                isArabic ? 'التسجيل المدفوع مش متاح حاليًا.' : 'Paid registration is not currently available.',
                              );
                            } else {
                              VSPFeedback.showSuccess(
                                context,
                                isArabic ? 'تم تسجيل فريقك بنجاح.' : 'Team registered successfully.',
                              );
                            }
                            _loadData();
                          } catch (e) {
                            setModalState(() => isSubmitting = false);
                            if (context.mounted) {
                              VSPFeedback.showError(context, e.toString());
                            }
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: VSPColors.textSecondary));
    }
    if (_error != null) {
      return VSPErrorState(
        customMessage: _error,
        onRetry: () {
          _loadData();
          widget.onRetry();
        },
      );
    }

    final now = DateTime.now();
    final active = _events.where((event) =>
        event.status == 'ongoing' ||
        (event.status == 'registration_open' && event.eventDate.isAfter(now)))
        .toList()
      ..sort((a, b) {
        if (a.status != b.status) return a.status == 'ongoing' ? -1 : 1;
        return a.status == 'ongoing'
            ? b.eventDate.compareTo(a.eventDate)
            : a.eventDate.compareTo(b.eventDate);
      });
    final archive = _events.where((event) =>
        const {'registration_closed', 'completed', 'cancelled'}
            .contains(event.status) ||
        (event.status == 'registration_open' && !event.eventDate.isAfter(now)))
        .toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
    final event = active.firstOrNull;
    final access = event == null ? null : _registrationAccess(event, ar);
    final team = access?.team;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        key: const ValueKey('strongest-team-flow'),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (event == null)
            _section(
              key: const ValueKey('no-current-strongest-team-event'),
              children: [
                _title(ar ? 'لا توجد بطولة حالية' : 'No current event'),
                const SizedBox(height: VspSpace.tight),
                _detail(ar
                    ? 'هيظهر هنا أقرب موعد جديد للبطولة.'
                    : 'The next event will appear here when it is announced.'),
              ],
            )
          else
            _eventCard(context, event, ar),
          const SizedBox(height: VSPSpacing.md),
          _skillsCard(event, ar),
          if (team != null && event != null) ...[
            const SizedBox(height: VSPSpacing.md),
            PrimaryButton(
              key: const ValueKey('strongest-team-register'),
              text: ar ? 'سجّل فريقك مجانًا' : 'Register your team for free',
              onPressed: () => _openRegistrationModal(context, event, team, ar),
            ),
          ] else if (access != null && access.explanation != null) ...[
            const SizedBox(height: VspSpace.compact),
            _detail(access.explanation!),
          ],
          if (event != null && event.status == 'ongoing') ...[
            const SizedBox(height: VSPSpacing.md),
            _results(event, ar),
          ],
          if (active.length > 1) ...[
            const SizedBox(height: VSPSpacing.md),
            _section(
              children: [
                _title(ar ? 'مواعيد أخرى' : 'Other dates'),
                for (final next in active.skip(1)) ...[
                  const SizedBox(height: VSPSpacing.sm),
                  _detail(_eventTitle(next, ar)),
                  _detail(_whenAndWhere(context, next, ar)),
                ],
              ],
            ),
          ],
          const SizedBox(height: VSPSpacing.md),
          _section(
            children: [
              ExpansionTile(
                key: const ValueKey('strongest-team-xp'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: _title(ar ? 'نقاط خبرة البطولة' : 'Tournament XP'),
                children: [
                  _detail(ar
                      ? 'الأول ١٬٤٠٠، الثاني ١٬١٠٠، الثالث ٨٠٠، الرابع ٦٠٠ XP.'
                      : '1st 1,400, 2nd 1,100, 3rd 800, 4th 600 XP.'),
                ],
              ),
            ],
          ),
          if (archive.isNotEmpty) ...[
            const SizedBox(height: VSPSpacing.md),
            _section(
              key: const ValueKey('strongest-team-archive'),
              children: [
                _title(ar ? 'البطولات السابقة والمغلقة' : 'Past and closed events'),
                for (final previous in archive) _archiveCard(context, previous, ar),
              ],
            ),
          ],
        ],
      ),
    );
  }

  ({Team? team, String? explanation}) _registrationAccess(
    StrongestTeamEvent event,
    bool ar,
  ) {
    final captained = _viewerTeams.where((team) => team.captainId == _viewerId)
        .toList();
    final selfTeams = captained.isEmpty ? _viewerTeams : captained;
    final myIds = selfTeams.map((team) => team.id).toSet();
    final myEntries = event.participants.where((row) => myIds.contains(row['team_id']));
    if (myEntries.any((row) => row['registration_status'] == 'confirmed')) {
      return (team: null, explanation: ar
          ? 'فريقك مسجّل بالفعل.'
          : 'Your team is already registered.');
    }
    if (myEntries.any((row) => row['registration_status'] == 'pending_payment')) {
      return (team: null, explanation: ar
          ? 'فيه طلب تسجيل سابق لم يُؤكّد بعد.'
          : 'An existing registration has not been confirmed yet.');
    }
    if (event.status != 'registration_open' ||
        !event.eventDate.isAfter(DateTime.now())) {
      return (team: null, explanation: ar
          ? 'التسجيل مش متاح للبطولة دي.'
          : 'Registration is not available for this event.');
    }
    final max = event.maxTeams;
    final count = event.confirmedTeamCount;
    if (max == null || max <= 0 || count == null || count < 0) {
      return (team: null, explanation: ar
          ? 'الأماكن المتاحة لم تتأكد بعد. حدّث الصفحة.'
          : 'Available places could not be confirmed. Refresh to check.');
    }
    if (!event.hasCapacity) {
      return (team: null, explanation: ar
          ? 'اكتمل عدد الفرق المسجّلة.'
          : 'All team places are taken.');
    }
    if (_viewerId == null || _viewerId!.isEmpty) {
      return (team: null, explanation: ar
          ? 'سجّل الدخول بحساب الكابتن للتسجيل.'
          : 'Sign in as the captain to register.');
    }
    if (captained.isEmpty) {
      return (team: null, explanation: ar
          ? 'كابتن الفريق بس يقدر يسجّل الفريق.'
          : 'Only a team captain can register a team.');
    }
    if (captained.length != 1) {
      return (team: null, explanation: ar
          ? 'التسجيل من هنا متاح للكابتن اللي بيدير فريق واحد.'
          : 'Registration here is available to captains of one team.');
    }
    if (myEntries.any((row) =>
        row['registration_status'] == 'withdrawn' ||
        row['registration_status'] == 'disqualified')) {
      return (team: null, explanation: ar
          ? 'تسجيل فريقك السابق في البطولة دي مش نشط.'
          : 'Your previous registration in this event is no longer active.');
    }
    if (captained.single.memberUids.toSet().length < 5) {
      return (team: null, explanation: ar
          ? 'فريقك محتاج ٥ لاعبين على الأقل، منهم حارس مرمى.'
          : 'Your team needs at least five players, including a goalkeeper.');
    }
    if (event.entryFeeEgp != 0) {
      return (team: null, explanation: ar
          ? 'التسجيل المدفوع مش متاح حاليًا.'
          : 'Paid registration is not currently available.');
    }
    return (team: captained.single, explanation: null);
  }

  String _eventTitle(StrongestTeamEvent event, bool ar) {
    final local = ar ? event.titleAr : event.titleEn;
    if (local.trim().isNotEmpty) return local;
    final alternate = ar ? event.titleEn : event.titleAr;
    return alternate.trim().isNotEmpty ? alternate : (ar ? 'أقوى فريق' : 'Strongest Team');
  }

  String _status(StrongestTeamEvent event, bool ar) => switch (event.status) {
    'registration_open' when event.eventDate.isAfter(DateTime.now()) =>
      ar ? 'التسجيل مفتوح' : 'Registration open',
    'registration_open' || 'registration_closed' =>
      ar ? 'التسجيل مغلق' : 'Registration closed',
    'ongoing' => ar ? 'البطولة جارية' : 'In progress',
    'completed' => ar ? 'انتهت' : 'Completed',
    'cancelled' => ar ? 'ملغاة' : 'Cancelled',
    _ => ar ? 'غير متاحة' : 'Unavailable',
  };

  String _whenAndWhere(BuildContext context, StrongestTeamEvent event, bool ar) {
    final l10n = MaterialLocalizations.of(context);
    final local = event.eventDate.toLocal();
    final date = l10n.formatShortDate(local);
    final time = l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final venue = event.venueName.trim().isEmpty
        ? (ar ? 'الملعب لسه متحددش' : 'Venue not yet announced')
        : event.venueName;
    final area = event.governorate.trim();
    return area.isEmpty ? '$date · $time · $venue' : '$date · $time · $venue · $area';
  }

  Widget _eventCard(BuildContext context, StrongestTeamEvent event, bool ar) {
    final max = event.maxTeams;
    final confirmed = event.confirmedTeamCount;
    final hasCounts = max != null && max > 0 && confirmed != null && confirmed >= 0;
    return _section(
      key: const ValueKey('current-strongest-team-event'),
      children: [
        _detail(_status(event, ar)),
        const SizedBox(height: VSPSpacing.xs),
        _title(_eventTitle(event, ar)),
        const SizedBox(height: VSPSpacing.sm),
        _detail(_whenAndWhere(context, event, ar)),
        const SizedBox(height: VspSpace.tight),
        _detail(hasCounts
            ? (ar ? 'الفرق المؤكدة: $confirmed من $max' : 'Confirmed teams: $confirmed of $max')
            : (ar ? 'سعة البطولة غير متاحة' : 'Team capacity is not available')),
      ],
    );
  }

  Widget _skillsCard(StrongestTeamEvent? event, bool ar) {
    final names = <String, String>{
      'speed': ar ? 'السرعة' : 'Speed',
      'moving_ball_shooting': ar ? 'التسديد والكرة متحركة' : 'Moving-ball shooting',
      'penalties': ar ? 'ركلات الجزاء' : 'Penalties',
      'first_touch': ar ? 'اللمسة الأولى' : 'First touch',
      'final_1v1': ar ? 'المواجهة النهائية ١ ضد ١' : 'Final 1-on-1',
    };
    for (final row in event?.tests ?? const <Map<String, dynamic>>[]) {
      final code = row['test_code'];
      final label = row[ar ? 'title_ar' : 'title_en'];
      if (names.containsKey(code) && label is String && label.trim().isNotEmpty) {
        names[code as String] = label.trim();
      }
    }
    return _section(
      key: const ValueKey('strongest-team-skills'),
      children: [
        _title(ar ? 'الاختبارات الخمسة' : 'The five skills'),
        const SizedBox(height: VspSpace.tight),
        _detail(names.values.join(' · ')),
        const SizedBox(height: VspSpace.tight),
        _detail(ar
            ? '٥ لاعبين من فريقك، منهم حارس مرمى.'
            : 'Five players from your team, including one goalkeeper.'),
      ],
    );
  }

  Widget _archiveCard(BuildContext context, StrongestTeamEvent event, bool ar) {
    final entries = event.participants.where((e) => e['registration_status'] == 'confirmed');
    final winners = entries.where((e) => e['final_rank'] == 1);
    final complete = event.status == 'completed' && entries.isNotEmpty &&
        entries.every((e) => e['final_rank'] is num && (e['final_rank'] as num) > 0);
    final champion = complete && winners.length == 1
        ? ((winners.first['teams'] as Map?)?['name']) : null;
    return Container(
      margin: const EdgeInsets.only(top: VSPSpacing.md),
      decoration: BoxDecoration(color: VSPColors.background,
          borderRadius: BorderRadius.circular(VSPRadius.lg)),
      child: ListTile(
        key: ValueKey('strongest-team-archive-${event.id}'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.lg)),
        contentPadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md, vertical: VSPSpacing.sm),
        trailing: const Icon(Icons.chevron_right_rounded, color: VSPColors.accent),
        onTap: () => Navigator.of(context).push<void>(MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            backgroundColor: VSPColors.background,
            appBar: AppBar(title: Text(_eventTitle(event, ar))),
            body: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.all(VSPSpacing.md),
                children: [
                  _detail(_whenAndWhere(context, event, ar)),
                  const SizedBox(height: VSPSpacing.md),
                  if (event.status == 'completed') _results(event, ar)
                  else _detail(ar ? 'النتائج لم تُنشر' : 'Results not published'),
                ],
              ),
            ),
          ),
        )),
        title: _title(_eventTitle(event, ar)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: VSPSpacing.xs),
          Text(_status(event, ar), style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: complete ? VSPColors.accent : VSPColors.textSecondary)),
          _detail(_whenAndWhere(context, event, ar)),
          if (champion != null) Padding(
            padding: const EdgeInsets.only(top: VSPSpacing.sm),
            child: Row(children: [
              const Icon(Icons.emoji_events_rounded, size: 20, color: VSPDSGamification.podiumGold),
              const SizedBox(width: VSPSpacing.xs),
              Expanded(child: Text('${ar ? "البطل" : "Winner"} · $champion',
                style: Theme.of(context).textTheme.labelLarge)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _place(int rank) {
    return SizedBox(width: 30, child: Center(child: rank >= 1 && rank <= 3
      ? CircleAvatar(radius: 13, backgroundColor: VSPDSGamification.podiumColor(rank),
          child: Text('$rank', style: const TextStyle(color: VSPColors.background,
            fontSize: VspTypeSize.body, fontWeight: FontWeight.w800)))
      : Text('$rank')));
  }

  Widget _results(StrongestTeamEvent event, bool ar) {
    final finished = event.status == 'completed';
    final confirmed = event.participants.where((row) =>
        row['registration_status'] == 'confirmed').toList();
    bool hasRank(Map<String, dynamic> team) =>
        team['final_rank'] is num && (team['final_rank'] as num) > 0;

    final assessment = <Object, num>{};
    for (final row in event.scores) {
      final id = row['team_id'];
      final points = row['weighted_points'];
      if (id != null && points is num &&
          (row['raw_metric_value'] != null ||
              row['recorded_by'] != null || row['approved_at'] != null)) {
        assessment.update(id, (score) => score + points, ifAbsent: () => points);
      }
    }
    final finalResults = finished && confirmed.isNotEmpty && confirmed.every(hasRank);
    if (finalResults) {
      confirmed.sort((a, b) =>
          (a['final_rank'] as num).compareTo(b['final_rank'] as num));
    }

    return _section(
      key: ValueKey('strongest-team-results-${event.id}'),
      children: [
        _title(finalResults
            ? (ar ? 'الترتيب النهائي' : 'Final standings')
            : (finished
                ? (ar ? 'النتائج لم تُنشر' : 'Results not published')
                : (ar ? 'نتائج مؤقتة' : 'Provisional results'))),
        const SizedBox(height: VspSpace.tight),
        if (confirmed.isEmpty)
          _detail(ar ? 'مفيش نتائج للعرض.' : 'No results to display.'),
        for (final team in confirmed) ...[
          const Divider(color: VSPColors.divider, height: 22),
          Row(
            children: [
              if (finalResults) _place((team['final_rank'] as num).toInt()),
              const SizedBox(width: VspSpace.tight),
              VspTeamMonogram(
                teamName: ((team['teams'] as Map?)?['name'] ?? (ar ? 'فريق' : 'Team')).toString(),
                logoUrl: (team['teams'] as Map?)?['logo_url']?.toString(),
                size: 28,
              ),
              const SizedBox(width: VspSpace.tight),
              Expanded(flex: 2, child: Text(
                ((team['teams'] as Map?)?['name'] ?? (ar ? 'فريق' : 'Team')).toString(),
                style: const TextStyle(color: VSPColors.textPrimary, fontWeight: FontWeight.bold))),
              const SizedBox(width: VSPSpacing.sm),
              Flexible(
                child: _detail(_scoreLabel(
                  team, assessment[team['team_id']], finalResults, ar,
                )),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _scoreLabel(Map<String, dynamic> team, num? observed, bool isFinal, bool ar) {
    final stored = team['total_weighted_score'];
    final points = isFinal && stored is num && (stored != 0 || observed != null)
        ? stored
        : observed;
    if (points == null) return ar ? 'بانتظار التقييم' : 'Awaiting assessment';
    return ar ? '${points.toStringAsFixed(1)} نقطة' : '${points.toStringAsFixed(1)} pts';
  }

  Widget _section({Key? key, required List<Widget> children}) => Container(
    key: key,
    width: double.infinity,
    padding: const EdgeInsets.all(VspSpace.inset),
    decoration: BoxDecoration(
      color: VSPColors.surface,
      borderRadius: BorderRadius.circular(VSPRadius.lg),
      border: Border.all(color: VSPColors.divider),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _title(String text) => Text(
    text,
    style: const TextStyle(
      color: VSPColors.textPrimary, fontWeight: FontWeight.w800, fontSize: VspTypeSize.subtitle,
    ),
  );

  Widget _detail(String text) => Text(
    text,
    style: const TextStyle(color: VSPColors.textSecondary, height: 1.35),
  );
}
