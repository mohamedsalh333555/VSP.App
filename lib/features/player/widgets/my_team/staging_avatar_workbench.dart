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
    this.isCaptain = false,
    this.goalkeeper = false,
  });

  final int memberCount;
  final String ownerId;
  final bool isCaptain;
  final bool goalkeeper;

  @override
  State<StagingAvatarWorkbench> createState() => _StagingAvatarWorkbenchState();
}

class _StagingAvatarWorkbenchState extends State<StagingAvatarWorkbench> {
  final _client = Supabase.instance.client;
  late final _repository = PlayerAvatarRepository(_client);
  Map<String, int> _initial = const {};
  Map<String, int> _current = const {};
  bool _loading = true;
  bool _loadFailed = false;
  int _revision = 0;
  int _teamKit = 0;

  @override
  void initState() {
    super.initState();
    _load();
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
        if (widget.isCaptain) ...[
          Text(ar ? 'معاينة طقم الفريق للكابتن (غير محفوظة)'
                  : 'Captain’s team kit preview (not saved)'),
          Wrap(
            spacing: 8,
            children: [
              for (var index = 0; index < 3; index++)
                ChoiceChip(
                  key: ValueKey('team-kit-preview-$index'),
                  label: Text((ar ? ['أخضر', 'أزرق', 'برتقالي']
                      : ['Green', 'Blue', 'Orange'])[index]),
                  selected: _teamKit == index,
                  onSelected: (_) => setState(() => _teamKit = index),
                ),
            ],
          ),
        ],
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
        if (widget.memberCount >= 5 && widget.memberCount <= 12) ...[
          const SizedBox(height: VSPSpacing.md),
          StagingTeamCharacterShowcase(
            memberCount: widget.memberCount,
            currentParts: _current,
            teamKit: _teamKit,
            goalkeeper: widget.goalkeeper,
          ),
        ],
      ],
    );
  }
}
