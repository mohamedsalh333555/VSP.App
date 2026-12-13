import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/repositories/player_avatar_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'staging_character_preview.dart';
import 'staging_match_reward.dart';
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
  });

  final int memberCount;
  final String ownerId;
  final String teamId;
  final bool isCaptain;
  final bool showTeamManagement;
  final bool goalkeeper;

  @override
  State<StagingAvatarWorkbench> createState() => _StagingAvatarWorkbenchState();
}

class _StagingAvatarWorkbenchState extends State<StagingAvatarWorkbench> with WidgetsBindingObserver {
  final _client = Supabase.instance.client;
  late final _repository = PlayerAvatarRepository(_client);
  Map<String, int> _initial = const {};
  bool _loading = true;
  bool _loadFailed = false;
  int _teamKit = 0;
  int? _savedKit;
  bool _kitLoading = true;
  bool _kitSaving = false;
  bool _kitFailed = false;
  int _demoRound = 0;
  bool _demoRewardReady = false;
  bool _demoRewardBusy = false;

  String get _rewardKey => 'vsp_staging_wardrobe_demo_reward_${widget.ownerId}';
  String get _roundKey => '${_rewardKey}_round';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _loadKit();
    _loadDemoReward();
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

  Future<void> _loadDemoReward() async {
    try {
      _checkOwner();
      final prefs = SharedPreferencesAsync();
      final cachedRound = await prefs.getInt(_roundKey);
      final legacy = (await prefs.getBool(_rewardKey)) ?? false;
      if (!mounted) return;
      _checkOwner();
      setState(() => _demoRound = (cachedRound ?? (legacy ? 1 : 0)).clamp(0, 2).toInt());
    } catch (_) {
      // A missing local demo receipt must not hide the personal wardrobe.
    } finally {
      if (mounted) setState(() => _demoRewardReady = true);
    }
  }

  Future<void> _showDemoResult(bool ar) async {
    if (_demoRewardBusy) return;
    setState(() => _demoRewardBusy = true);
    try {
      _checkOwner();
      final round = _demoRound < 2 ? _demoRound + 1 : 2;
      await SharedPreferencesAsync().setInt(_roundKey, round);
      if (!mounted) return;
      _checkOwner();
      setState(() => _demoRound = round);
      final open = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => StagingDemoMatchResult(round: round),
      ));
      if (open == true && mounted) _openCharacter(ar, newRewardRound: round);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ar ? 'تعذّر حفظ معاينة المكافأة.' : 'Could not save the demo reward.'),
      ));
    } finally {
      if (mounted) setState(() => _demoRewardBusy = false);
    }
  }

  void _openCharacter(bool ar, {int newRewardRound = 0}) {
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        backgroundColor: VSPColors.background,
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
                newBootUnlocked: _demoRound >= 1,
                newAccessoriesUnlocked: _demoRound >= 2,
                showNewReward: newRewardRound > 0,
                focusAccessories: newRewardRound == 2,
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
          Text(ar ? 'طقم الفريق' : 'Team kit'),
          Wrap(
            spacing: 8,
            children: [
              for (var index = 0; index < 3; index++)
                ChoiceChip(
                  key: ValueKey('team-kit-preview-$index'),
                  avatar: CircleAvatar(backgroundColor: const [VSPColors.accent, Color(0xff5ba8ff), Color(0xffe47b42)][index]),
                  selectedColor: VSPColors.surfaceAlt,
                  side: BorderSide(color: _teamKit == index ? VSPColors.accent : VSPColors.divider),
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
          FilledButton(
            onPressed: _kitLoading || _kitSaving || _savedKit == _teamKit ? null : _storeKit,
            child: Text(_kitSaving ? (ar ? 'جاري الحفظ…' : 'Saving…')
                : (ar ? 'طبّق الطقم على الفريق' : 'Apply kit to team')),
          ),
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
        FilledButton.icon(
          key: const ValueKey('open-my-character'),
          onPressed: _loading ? null : () => _openCharacter(ar),
          icon: const Icon(Icons.checkroom_outlined),
          label: Text(ar ? 'شخصيتي' : 'My character'),
        ),
        TextButton(
          onPressed: _loading || !_demoRewardReady || _demoRewardBusy ? null : () => _showDemoResult(ar),
          child: Text(_demoRound < 2
              ? (ar ? 'جرّب مكافأة مباراة' : 'Try a demo match reward')
              : (ar ? 'شوف آخر باكج تجريبي' : 'Replay last demo reward')),
        ),
      ],
    );
  }
}
