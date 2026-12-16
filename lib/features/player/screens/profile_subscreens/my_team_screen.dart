import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/ui/components/vsp_button.dart';
import '../../../../core/ui/components/vsp_card.dart';
import '../../../../core/ui/vsp_ui.dart';
import '../../../../core/config/app_env.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/gamification_repository.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/repositories/user_repository.dart';
import '../../../../core/services/image_pick_service.dart';
import '../../../../core/services/logger_service.dart';
import '../../../../core/services/sharing_service.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../core/utils/vsp_feedback.dart';
import '../../../../data/models.dart';
import '../../../../data/models/team_gamification_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/team_gamification_panel.dart';
import '../../../../shared/widgets/vsp_back_button.dart';
import '../../../../shared/widgets/vsp_compact_section.dart';
import '../../screens/player_home_screen.dart';
import '../../widgets/my_team/my_team_controller.dart';
import '../../widgets/my_team/staging_avatar_workbench.dart';
import '../../widgets/my_team/team_achievements_section.dart';
import '../../widgets/my_team/team_action_buttons.dart';
import '../../widgets/my_team/team_dialogs.dart';
import '../../widgets/my_team/team_members_section.dart';
import '../../widgets/my_team/team_management_service.dart';
import '../../widgets/my_team/team_invitation_inbox.dart';
import '../../widgets/my_team/team_overview_card.dart';
import '../../widgets/my_team/team_profile_form.dart';
import '../../widgets/my_team/team_stats_header.dart';

/// Comprehensive team management screen allowing players and captains to configure their team profile,
/// monitor performance statistics, manage the active roster, view achievements, and handle team lifecycle actions.
class MyTeamScreen extends StatefulWidget {
  const MyTeamScreen({super.key, this.openWardrobeRewardRound});

  final int? openWardrobeRewardRound;

  @override
  State<MyTeamScreen> createState() => _MyTeamScreenState();
}

class _MyTeamScreenState extends State<MyTeamScreen> with MyTeamController<MyTeamScreen>, WidgetsBindingObserver {
  final TextEditingController _teamNameController = TextEditingController();
  String _selectedSport = 'Football';

  @override
  final List<UserModel> teamMembers = [];

  @override
  Team? localTeam;

  List<Team> _userTeams = [];
  TeamGamificationProfile? _gamificationProfile;
  bool _loadingGamification = false;
  int _gamificationRequest = 0;
  bool _isLoadingMembers = true;

  bool _isSaving = false;

  @override
  bool get isSaving => _isSaving;

  @override
  set isSavingValue(bool v) => _isSaving = v;

  bool _editing = false;
  XFile? _selectedLogo;

  @override
  XFile? get selectedLogo => _selectedLogo;

  @override
  void clearSelectedLogo() => _selectedLogo = null;

  @override
  String get teamNameText => _teamNameController.text;

  @override
  String get selectedSport => _selectedSport;

  StreamSubscription? _teamSubscription;
  StreamSubscription? _membershipSubscription;
  int _rosterRevision = 0;
  late final _defaultTeamRepository = TeamRepository();
  TeamRepository get _teamRepository =>
      context.read<TeamRepository?>() ?? _defaultTeamRepository;
  UserRepository get _userRepository =>
      context.read<UserRepository?>() ?? UserRepository();
  GamificationRepository get _gamificationRepository =>
      context.read<GamificationRepository?>() ?? GamificationRepository.instance;

  bool _isCaptain(Team? currentTeam) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (currentTeam == null) return true;
    return TeamManagementService.isConfirmedCaptain(
      currentTeam, auth.currentUser?.uid,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialLoad();

    // Listen to membership changes in Supabase
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final uid = auth.currentUser?.uid;
      if (uid != null) {
        _membershipSubscription = _teamRepository.streamUserMembership(uid).listen((data) {
          _initialLoad();
        }, onError: (err) {
          VSPLogger.w('Membership realtime stream notice: $err');
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final teamId = localTeam?.id;
    if (state == AppLifecycleState.resumed && teamId != null) {
      _loadGamificationProfile(teamId);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _teamSubscription?.cancel();
    _teamSubscription = null;
    _membershipSubscription?.cancel();
    _membershipSubscription = null;
    _teamNameController.dispose();
    super.dispose();
  }

  @override
  Future<void> reloadTeam() => _initialLoad();

  @override
  void refreshTeamMembers(UserModel user) {
    if (!teamMembers.any((m) => m.uid == user.uid)) {
      teamMembers.add(user);
    }
  }

  Future<void> _selectActiveTeam(Team team) async {
    _teamSubscription?.cancel();
    _teamSubscription = null;
    if (mounted) {
      setState(() {
        if (localTeam?.id != team.id) {
          _editing = false;
          _selectedLogo = null;
          teamMembers.clear();
        }
        if (!_editing) _teamNameController.text = team.name;
        if (!_editing) _selectedSport = team.sportType;
        localTeam = team;
        _gamificationProfile = null;
        _isLoadingMembers = true;
      });
    }
    _teamSubscription = _teamRepository.streamTeam(team.id).listen((data) async {
      if (data.isNotEmpty && mounted) {
        final updatedTeam = await _teamRepository.getTeam(team.id);
        if (updatedTeam != null && mounted && localTeam?.id == team.id) {
          final captainChanged = localTeam?.captainId != updatedTeam.captainId;
          setState(() {
            if (!_editing) {
              _teamNameController.text = updatedTeam.name;
              _selectedSport = updatedTeam.sportType;
            }
            if (captainChanged) {
              _editing = false;
              _selectedLogo = null;
              teamMembers.clear();
              _isLoadingMembers = true;
            }
            localTeam = updatedTeam;
          });
          await Future.wait([
            if (captainChanged) _loadMemberDetails(updatedTeam),
            _loadGamificationProfile(team.id),
          ]);
        }
      }
    }, onError: (err) {
      VSPLogger.w('Team realtime stream notice: $err');
    });

    await Future.wait([
      _loadMemberDetails(team),
      _loadGamificationProfile(team.id),
    ]);
  }

  Future<void> _loadGamificationProfile(String teamId) async {
    final request = ++_gamificationRequest;
    if (mounted && localTeam?.id == teamId) {
      setState(() => _loadingGamification = true);
    }
    final profile = await _gamificationRepository.getTeamGamificationProfile(teamId);
    if (mounted && localTeam?.id == teamId && request == _gamificationRequest) {
      setState(() {
        _gamificationProfile = profile;
        _loadingGamification = false;
      });
    }
  }

  Future<void> _initialLoad() async {
    _teamSubscription?.cancel();
    _teamSubscription = null;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.currentUser?.uid;
    if (uid == null) return;

    final teams = await _teamRepository.getUserTeams(uid);
    if (!mounted) return;
    _userTeams = teams;
    final team = localTeam != null
        ? teams.where((t) => t.id == localTeam!.id).firstOrNull ?? (teams.isNotEmpty ? teams.first : null)
        : (teams.isNotEmpty ? teams.first : null);
    if (team != null) {
      await _selectActiveTeam(team);
    } else {
      setState(() {
        localTeam = null;
        _gamificationProfile = null;
        _isLoadingMembers = false;
      });
    }
  }

  Future<void> _loadMemberDetails(Team team) async {
    final revision = ++_rosterRevision;
    final auth = context.read<AuthProvider>();
    final accountId = auth.currentUser?.uid;
    final ids = TeamManagementService.nonCaptainRosterIds(team);
    final members = ids.isEmpty ? <UserModel>[] : await _userRepository.getUsersByIds(ids.toList());
    // The public projection can be incomplete in staging or during profile sync.
    // Fall back to the existing authenticated, membership-gated roster RPC.
    // Retain only fields required for this screen, not telephone numbers.
    final byId = {for (final member in members) member.uid: member};
    if (byId.length < ids.length) {
      final roster = await _teamRepository.getTeamMemberProfiles(team.id);
      for (final row in roster) {
        final id = row['uid'] ?? '';
        if (ids.contains(id) && !byId.containsKey(id)) {
          byId[id] = UserModel(
            uid: id,
            email: '',
            role: 'player',
            name: row['name'],
            position: row['position'],
          );
        }
      }
    }
    if (!mounted || revision != _rosterRevision || localTeam?.id != team.id ||
        localTeam?.captainId != team.captainId || auth.currentUser?.uid != accountId) {
      return;
    }
    setState(() {
      teamMembers..clear()..addAll(ids.map((id) => byId[id]).whereType<UserModel>());
      _isLoadingMembers = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final uid = auth.currentUser?.uid;

    if (uid == null) return const VSPScaffold(body: Center(child: Text("Not authenticated")));

    if (_isLoadingMembers && localTeam == null) {
      return const VSPScaffold(
        backgroundColor: VSPColors.background,
        body: Center(child: CircularProgressIndicator(color: VSPColors.accent)),
      );
    }

    final team = localTeam;
    final isCaptain = _isCaptain(team);

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: _buildAppBar(context, l10n, team, isCaptain, isArabic),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          VSPSpacing.md,
          VSPSpacing.md,
          VSPSpacing.md,
          MediaQuery.of(context).padding.bottom + VSPSpacing.lg,
        ),
        child: _buildBody(context, auth, team, isCaptain, isArabic, uid),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, AppLocalizations l10n, Team? team,
      bool isCaptain, bool ar) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: _editing
          ? IconButton(
              icon: const BackButtonIcon(),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => setState(() => _editing = false),
            )
          : const VSPBackButton(),
      title: Text(_editing
          ? (isCaptain ? (ar ? 'إدارة الفريق' : 'Manage team') : (ar ? 'العضوية' : 'Membership'))
          : l10n.myTeam, style: Theme.of(context).textTheme.displaySmall),
      actions: [
        if (team != null && !_editing)
          IconButton(
            icon: const Icon(Iconsax.share_copy, color: VSPColors.textSecondary),
            onPressed: () => SharingService.shareTeam(
              context,
              teamId: team.id,
              teamName: team.name,
              governorate: team.governorate,
            ),
          ),
        const SizedBox(width: VSPSpacing.sm),
      ],
      centerTitle: true,
    );
  }

  Widget _buildBody(
    BuildContext context,
    AuthProvider auth,
    Team? team,
    bool isCaptain,
    bool isArabic,
    String uid,
  ) {
    final invitations = TeamInvitationInbox(
      key: ValueKey('team-invitations-$uid'),
      userId: uid,
      repository: _teamRepository,
      onAccepted: _initialLoad,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_editing && team == null) invitations,
        if (!_editing && _userTeams.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _userTeams.map((t) {
                final selected = t.id == team?.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8, left: 8, bottom: VSPSpacing.md),
                  child: ChoiceChip(
                    label: Text(t.name),
                    selected: selected,
                    selectedColor: VSPColors.surfaceAlt,
                    checkmarkColor: VSPColors.textPrimary,
                    backgroundColor: VSPColors.surface,
                    labelStyle: TextStyle(
                      color: selected ? VSPColors.textPrimary : VSPColors.textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: VspTypeSize.label,
                    ),
                    onSelected: (_) => _selectActiveTeam(t),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        if (team != null && !_editing) ...[
          TeamOverviewCard(
            name: team.name,
            logoUrl: team.logoUrl,
            members: team.rosterCount,
            wins: team.wins,
            titles: team.championshipsWon,
            isArabic: isArabic,
          ),
          if (AppEnv.isDemo &&
              (team.captainId == uid || team.memberUids.contains(uid))) ...[
            const SizedBox(height: VSPSpacing.md),
            StagingAvatarWorkbench(
              key: ValueKey('my-character-workbench-$uid-${team.id}'),
              memberCount: team.rosterCount,
              ownerId: uid,
              teamId: team.id,
              isCaptain: isCaptain,
              openWardrobeRewardRound: widget.openWardrobeRewardRound,
              goalkeeper: auth.userModel?.position?.trim().toUpperCase() == 'GK',
            ),
          ],
          if (_isLoadingMembers) const LinearProgressIndicator()
          else if (team.rosterCount < 5) ...[
            Text(isArabic ? 'ينقص فريقك ${5-team.rosterCount} لاعبين لبدء تحدٍّ' : '${5-team.rosterCount} more players needed for a challenge'),
          ],
          const SizedBox(height: VSPSpacing.md),
          invitations,
        ],
        if (team != null && !_editing)
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _editing = true;
              _selectedLogo = null;
              _teamNameController.text = team.name;
              _selectedSport = team.sportType;
            }),
            icon: const Icon(Icons.settings_outlined),
            label: Text(isCaptain ? (isArabic ? 'إدارة الفريق' : 'Manage team') : (isArabic ? 'خيارات العضوية' : 'Membership options')),
          ),
        if (_editing && team != null && isCaptain) ...[
          Text(isArabic ? 'هوية الفريق' : 'Team identity',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: VSPSpacing.sm),
        ],
        if (team == null || (_editing && isCaptain))
        TeamProfileForm(
          teamNameController: _teamNameController,
          selectedSport: _selectedSport,
          selectedLogo: _selectedLogo,
          teamLogoUrl: team?.logoUrl,
          isCaptain: isCaptain,
          isArabic: isArabic,
          onSportChanged: (val) => setState(() => _selectedSport = val),
          onPickLogo: () async {
            final XFile? image =
                await ImagePickService.pick(context, aspectRatio: CropAspectRatioPreset.square);
            if (image != null && mounted) setState(() => _selectedLogo = image);
          },
        ),
        if (_editing && team != null && isCaptain && AppEnv.isDemo) ...[
          const SizedBox(height: VSPSpacing.md),
          VSPCard(
            child: StagingAvatarWorkbench(
                key: ValueKey('manage-team-kit-$uid-${team.id}'),
                memberCount: team.rosterCount,
                ownerId: uid,
                teamId: team.id,
                isCaptain: true,
                showTeamManagement: true,
            ),
          ),
        ],
        if (_editing) const SizedBox(height: VSPSpacing.md),
        if (!_editing) ...[
        const SizedBox(height: VSPSpacing.md),
        if (team != null && team.rosterCount < Team.recommendedFormationSize)
          Text(
            isArabic
                ? 'قيد التكوين. العدد الناقص للوصول لخمسة: ${Team.recommendedFormationSize - team.rosterCount}.'
                : 'Forming team. Players needed to reach five: ${Team.recommendedFormationSize - team.rosterCount}.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (team != null && isCaptain && team.rosterCount < Team.membershipCapacity)
          VSPPrimaryButton(
            onPressed: () => showAddPlayerSheet(team),
            icon: Icons.person_add_alt_1_outlined,
            text: isArabic ? 'دعوة لاعبين' : 'Invite players',
          ),
        const SizedBox(height: VSPSpacing.md),
        VspCompactSection(
          title: Text(isArabic ? 'أعضاء الفريق' : 'Team roster'),
          subtitle: Text(team == null ? '' : '${team.rosterCount} / ${Team.membershipCapacity}', textDirection: TextDirection.ltr),
          children: [
        TeamMembersSection(
          team: team,
          captainUser: team == null || isCaptain ? auth.userModel : null,
          teamMembers: teamMembers,
          isLoadingMembers: _isLoadingMembers,
          isCaptain: isCaptain,
          isArabic: isArabic,
          onAddMember: () => showAddPlayerSheet(team),
          onRemoveMember: handleRemoveMember,
        ),
          ],
        ),
        const SizedBox(height: VSPSpacing.md),
        if (team != null) ...[
          if (_gamificationProfile != null) ...[
            TeamGamificationPanel(
              profile: _gamificationProfile!,
              team: team,
              isPrivateView: true,
              currentUserId: uid,
              onSubmitImmortalSize: (entitlementId, targetUserId, size) async {
                final ok = await GamificationRepository.instance.submitImmortalPlayerSize(
                  entitlementId: entitlementId,
                  targetUserId: targetUserId,
                  jerseySize: size,
                );
                if (!mounted) return ok;
                if (ok) {
                  VSPFeedback.showSuccess(
                    this.context,
                    isArabic ? 'تم حفظ المقاس بنجاح' : 'Size saved successfully',
                  );
                  await _loadGamificationProfile(team.id);
                }
                return ok;
              },
              onRedeemFreeHour: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                playerHomeScreenKey.currentState?.switchToTab(0);
              },
            ),
            const SizedBox(height: VSPSpacing.lg),
          ] else if (_loadingGamification)
            const Center(child: CircularProgressIndicator())
          else
            TextButton.icon(
              onPressed: () => _loadGamificationProfile(team.id),
              icon: const Icon(Icons.refresh),
              label: Text(isArabic ? 'تعذر تحميل الدروع — إعادة المحاولة' : 'Shield data unavailable — retry'),
            ),
          VspCompactSection(
            title: Text(isArabic ? 'سجل الفريق وإنجازاته' : 'Team record and achievements'),
            children: [
              TeamStatsHeader(team: team, membersCount: team.rosterCount, isArabic: isArabic),
              TeamAchievementsSection(team: team, isArabic: isArabic),
            ],
          ),
          const SizedBox(height: VSPSpacing.lg),
        ],
        ],
        if (team == null || _editing)
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _teamNameController,
          builder: (context, name, _) => TeamActionButtons(
          hasEdits: team == null || name.text.trim() != team.name || _selectedSport != team.sportType || _selectedLogo != null,
          team: team,
          isCaptain: isCaptain,
          isSaving: _isSaving,
          hasOtherMembers: team != null ? team.rosterCount > 1 : teamMembers.isNotEmpty,
          onCreateTeam: () => handleCreateTeam(auth.userModel),
          onUpdateTeam: () => handleUpdateTeam(team!),
          onDeleteTeam: () => TeamDialogs.showDeleteConfirmation(context, team: team!),
          onLeaveTeam: () => TeamDialogs.showLeaveConfirmation(
            context,
            team: team!,
            userId: uid,
            isCaptain: isCaptain,
            onSavingStarted: () => setState(() => _isSaving = true),
            onSavingFinished: () {
              if (mounted) setState(() => _isSaving = false);
            },
          ),
        ),
        ),
        const SizedBox(height: VSPSpacing.md),
      ],
    );
  }
}
