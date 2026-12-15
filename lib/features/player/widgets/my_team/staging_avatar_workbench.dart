import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/ui/components/vsp_button.dart';
import '../../../../core/ui/vsp_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/repositories/player_avatar_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'staging_character_preview.dart';
import 'staging_match_reward.dart';
import 'staging_match_reward_receipts.dart';
import 'staging_team_character_showcase.dart';

/// A demo-only surface for the signed-in team member on My Team.
class StagingAvatarWorkbench extends StatefulWidget {
  const StagingAvatarWorkbench({
    super.key,
    required this.memberCount,
    required this.ownerId,
    required this.teamId,
    this.isCaptain = false,
    this.showTeamManagement = false,
    this.goalkeeper = false,
    this.openWardrobeRewardRound,
  });

  final int memberCount;
  final String ownerId;
  final String teamId;
  final bool isCaptain;
  final bool showTeamManagement;
  final bool goalkeeper;
  final int? openWardrobeRewardRound;

  @override
  State<StagingAvatarWorkbench> createState() => _StagingAvatarWorkbenchState();
}

class _StagingAvatarWorkbenchState extends State<StagingAvatarWorkbench> with WidgetsBindingObserver {
  late final _client = context.read<SupabaseClient?>() ?? Supabase.instance.client;
  late final _repository = PlayerAvatarRepository(_client);
  Map<String, int> _initial = const {};
  bool _loading = true;
  bool _loadFailed = false;
  int _teamKit = 0;
  int? _savedKit;
  bool _kitLoading = true;
  bool _kitSaving = false;
  bool _kitFailed = false;
  int _unlockedRound = 0;
  bool _rewardBusy = false;
  bool _rewardLoadFailed = false;

  late final _receipts = StagingMatchRewardReceipts(_client, widget.ownerId);
  bool _handoffOpened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadKit();
    if (!widget.showTeamManagement) {
      _load();
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncRewards());
    }
  }
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_kitSaving &&
        !_kitLoading && (_savedKit == null || _savedKit == _teamKit)) {
      _loadKit();
    }
    if (state == AppLifecycleState.resumed && !widget.showTeamManagement) {
      _syncRewards();
    }
  }

  Future<void> _loadKit() async {
    if (!_kitLoading) setState(() => _kitLoading = true);
    try {
      _checkOwner();
      final result = await _client.rpc<int?>('get_team_avatar_kit',
          params: {'p_team_id': widget.teamId});
      if (!mounted) return;
      _checkOwner();
      if (result == null || result < 0 || result > 2) {
        throw StateError('Team kit unavailable.');
      }
      setState(() {
        _teamKit = result;
        _savedKit = result;
        _kitLoading = false;
        _kitFailed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _kitLoading = false;
          _kitFailed = true;
        });
      }
    }
  }

  Future<void> _storeKit() async {
    if (!widget.isCaptain || _kitSaving || _savedKit == null || _savedKit == _teamKit) return;
    final selected = _teamKit;
    setState(() {
      _kitSaving = true;
      _kitFailed = false;
    });
    try {
      _checkOwner();
      final result = await _client.rpc<int>('set_team_avatar_kit', params: {
        'p_team_id': widget.teamId,
        'p_kit_index': selected,
      });
      if (!mounted) return;
      _checkOwner();
      if (result != selected) throw StateError('Kit was not confirmed.');
      setState(() => _savedKit = result);
    } catch (_) {
      if (mounted) setState(() => _kitFailed = true);
    } finally {
      if (mounted) setState(() => _kitSaving = false);
    }
  }


  void _checkOwner() {
    if (_client.auth.currentUser?.id != widget.ownerId) {
      throw StateError('The signed-in user changed.');
    }
  }

  Future<void> _load() async {
    if (!_loading) setState(() => _loading = true);
    try {
      _checkOwner();
      final saved = await _repository.load();
      if (!mounted) return;
      _checkOwner();
      final next = Map<String, int>.of(saved ?? const {})..remove('version');
      setState(() {
        _initial = Map.unmodifiable(next);
        _loading = false;
        _loadFailed = false;
      });
      _openHandoffWhenReady();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _save(Map<String, int> parts) async {
    _checkOwner();
    await _repository.save({...parts, 'version': 1});
    if (!mounted) return;
    _checkOwner();
    setState(() => _initial = Map.unmodifiable(parts));
  }

  Future<void> _syncRewards() async {
    if (!mounted || _rewardBusy) return;
    setState(() => _rewardBusy = true);
    try {
      _checkOwner();
      final round = await _receipts.loadRound();
      if (!mounted) return;
      _checkOwner();
      setState(() {
        _unlockedRound = round;
        _rewardLoadFailed = false;
      });
      if (widget.openWardrobeRewardRound != null && !_handoffOpened) {
        _openHandoffWhenReady();
        return;
      }
      if (round == 0) return;
      final seen = await _receipts.loadSeenRound();
      if (!mounted || seen >= round || ModalRoute.of(context)?.isCurrent != true) return;
      _checkOwner();
      final ar = Localizations.localeOf(context).languageCode == 'ar';
      final next = seen + 1;
      final open = await _receipts.present(next, () async {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
        return showStagingMatchReward(context, round: next, confirmedMatch: true);
      });
      if (open && mounted) _openCharacter(ar, newRewardRound: next);
    } catch (_) {
      if (mounted) setState(() => _rewardLoadFailed = true);
    } finally {
      if (mounted) setState(() => _rewardBusy = false);
    }
  }

  void _openHandoffWhenReady() {
    final round = widget.openWardrobeRewardRound;
    if (round == null || _handoffOpened || _loading || _loadFailed ||
        round < 1 || round > _unlockedRound ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _handoffOpened = true;
    _openCharacter(Localizations.localeOf(context).languageCode == 'ar',
        newRewardRound: round);
  }

  void _openCharacter(bool ar, {int newRewardRound = 0}) {
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (context) => VSPScaffold(
        appBar: AppBar(title: Text(ar ? 'شخصيتي' : 'My character')),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(VSPSpacing.md),
            children: [
              if (_loadFailed)
                Text(ar
                    ? 'تعذّر تحميل شخصيتك. دي معاينة من غير حفظ.'
                    : 'Could not load your character. Preview only.'),
              StagingCharacterPreview(
                initialParts: _initial,
                teamKit: _savedKit ?? 0,
                goalkeeper: widget.goalkeeper,
                firstName: ar ? 'علي' : 'Ali',
                number: 8,
                onSave: _loadFailed ? null : _save,
                showTitle: false,
                showcaseLockedBoot: true,
                newBootUnlocked: _unlockedRound >= 1,
                newAccessoriesUnlocked: _unlockedRound >= 2,
                showNewReward: newRewardRound > 0,
                focusAccessories: newRewardRound == 2 || newRewardRound == 4,
                earnedRound: _unlockedRound,
                highlightedRound: newRewardRound,
              ),
            ],
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    if (widget.showTeamManagement) {
      if (!widget.isCaptain) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_kitLoading) const LinearProgressIndicator(),
          if (_kitFailed && _savedKit == null)
            TextButton(
              onPressed: _kitLoading ? null : _loadKit,
              child: Text(ar ? 'تعذّر تحميل طقم الفريق. حاول تاني'
                  : 'Could not load team kit. Retry'),
            ),
        if (widget.isCaptain && _savedKit != null) ...[
          VSPSectionHeader(title: ar ? 'طقم الفريق' : 'Team kit'),
          Wrap(
            spacing: VSPSpacing.sm,
            runSpacing: VSPSpacing.xs,
            children: [
              for (var index = 0; index < 3; index++)
                ChoiceChip(
                  key: ValueKey('team-kit-preview-$index'),
                  avatar: CircleAvatar(backgroundColor: const [VSPColors.accent, Color(0xff5ba8ff), Color(0xffe47b42)][index]),
                  label: Text((ar ? ['أخضر', 'أزرق', 'برتقالي']
                      : ['Green', 'Blue', 'Orange'])[index]),
                  selected: _teamKit == index,
                  onSelected: _kitSaving || _kitLoading ? null : (_) => setState(() {
                    _teamKit = index;
                    _kitFailed = false;
                  }),
                ),
            ],
          ),
          if (_savedKit != _teamKit || _kitSaving) ...[
            const SizedBox(height: VSPSpacing.sm),
            VSPPrimaryButton(
              isLoading: _kitSaving,
              onPressed: _kitLoading || _kitSaving ? null : _storeKit,
              text: ar ? 'طبّق الطقم على الفريق' : 'Apply kit to team',
            ),
          ],
          if (_kitFailed)
            Text(ar ? 'تعذّر مزامنة الطقم. جرّب تاني.'
                : 'Could not sync the team kit. Try again.'),
        ],

        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.memberCount >= 5 && widget.memberCount <= 12)
          StagingTeamCharacterShowcase(
            memberCount: widget.memberCount,
            currentParts: _initial,
            teamKit: _savedKit ?? 0,
            goalkeeper: widget.goalkeeper,
          ),
        const SizedBox(height: VSPSpacing.sm),
        if (_loading) const LinearProgressIndicator(),
        if (_loadFailed)
          TextButton(
            onPressed: _loading ? null : _load,
            child: Text(ar ? 'حاول تحميل شخصيتك تاني' : 'Retry loading your character'),
          ),
        VSPPrimaryButton(
          key: const ValueKey('open-my-character'),
          onPressed: _loading ? null : () => _openCharacter(ar),
          icon: Icons.checkroom_outlined,
          text: ar ? 'شخصيتي' : 'My character',
        ),
        if (_rewardLoadFailed)
          TextButton(
            onPressed: _rewardBusy ? null : _syncRewards,
            child: Text(ar ? 'حدّث مكافآت الماتشات' : 'Refresh match rewards'),
          ),
      ],
    );
  }
}
