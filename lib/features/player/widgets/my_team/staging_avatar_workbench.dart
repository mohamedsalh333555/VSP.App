import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/repositories/player_avatar_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import 'staging_character_preview.dart';
import 'staging_team_character_showcase.dart';

/// A demo-only surface for the signed-in team member on My Team.
class StagingAvatarWorkbench extends StatefulWidget {
  const StagingAvatarWorkbench({
    super.key,
    required this.memberCount,
    required this.ownerId,
    required this.teamId,
    this.isCaptain = false,
    this.goalkeeper = false,
  });

  final int memberCount;
  final String ownerId;
  final String teamId;
  final bool isCaptain;
  final bool goalkeeper;

  @override
  State<StagingAvatarWorkbench> createState() => _StagingAvatarWorkbenchState();
}

class _StagingAvatarWorkbenchState extends State<StagingAvatarWorkbench> with WidgetsBindingObserver {
  final _client = Supabase.instance.client;
  late final _repository = PlayerAvatarRepository(_client);
  Map<String, int> _initial = const {};
  Map<String, int> _current = const {};
  bool _loading = true;
  bool _loadFailed = false;
  int _revision = 0;
  int _teamKit = 0;
  int? _savedKit;
  bool _kitLoading = true;
  bool _kitSaving = false;
  bool _kitFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _loadKit();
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
        _current = _initial;
        _loading = false;
        _loadFailed = false;
        _revision++;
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
    if (mounted) _checkOwner();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    if (_loading) {
      return const LinearProgressIndicator();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loadFailed)
          Row(
            children: [
              Expanded(
                child: Text(ar
                    ? 'تعذّر تحميل شخصيتك. تقدر تجرّب التخصيص من غير حفظ.'
                    : 'Could not load your character. You can still try options without saving.'),
              ),
              TextButton(
                onPressed: _load,
                child: Text(ar ? 'حاول تاني' : 'Retry'),
              ),
            ],
          ),
        if (_kitLoading) const LinearProgressIndicator(),
        if (_kitFailed && _savedKit == null)
          TextButton(onPressed: _kitLoading ? null : _loadKit,
              child: Text(ar ? 'تعذّر تحميل طقم الفريق. حاول تاني'
                  : 'Could not load team kit. Retry')),
        if (widget.memberCount >= 5 && widget.memberCount <= 12) ...[
          const SizedBox(height: VSPSpacing.md),
          StagingTeamCharacterShowcase(
            memberCount: widget.memberCount,
            currentParts: _current,
            teamKit: _teamKit,
            goalkeeper: widget.goalkeeper,
          ),
        ],
        const SizedBox(height: VSPSpacing.sm),
        ExpansionTile(
          maintainState: true,
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const Icon(Icons.tune_rounded, color: VSPColors.accent),
          title: Text(ar ? 'تخصيص الشخصية والطقم' : 'Customize player and kit',
              style: Theme.of(context).textTheme.titleMedium),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          expandedAlignment: Alignment.center,
          children: [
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
        const SizedBox(height: VSPSpacing.md),
        StagingCharacterPreview(
          key: ValueKey(_revision),
          initialParts: _initial,
          teamKit: _teamKit,
          goalkeeper: widget.goalkeeper,
          firstName: ar ? 'علي' : 'Ali',
          number: 8,
          onChanged: (value) => setState(() => _current = value),
          onSave: _loadFailed ? null : _save,
        ),
          ],
        ),
      ],
    );
  }
}
