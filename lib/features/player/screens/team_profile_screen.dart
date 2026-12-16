import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/models/user_model.dart';
import '../../../core/providers/auth_provider.dart' as app_auth;
import '../../../core/repositories/gamification_repository.dart';
import '../../../core/repositories/matchup_repository.dart';
import '../../../core/repositories/team_repository.dart';
import '../../../core/repositories/user_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../core/utils/vsp_launcher_utils.dart';
import '../../../data/models.dart';
import '../../../data/models/team_gamification_models.dart';
import '../../../shared/widgets/team_gamification_panel.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../widgets/team_profile/team_profile_hero_header.dart';
import '../widgets/team_profile/team_profile_stats_grid.dart';
import '../widgets/team_profile/team_profile_captain_card.dart';
import '../widgets/team_profile/team_profile_roster_section.dart';
import '../widgets/team_profile/team_profile_achievements_section.dart';
import '../widgets/team_profile/team_profile_head_to_head_section.dart';
import '../widgets/team_profile/team_profile_action_bar.dart';
import '../widgets/team_profile/team_matchup_invite_modal.dart';

class TeamProfileScreen extends StatefulWidget {
  final Team? team;
  final String? teamId;

  const TeamProfileScreen({
    super.key,
    this.team,
    this.teamId,
  });

  @override
  State<TeamProfileScreen> createState() => _TeamProfileScreenState();
}

class _TeamProfileScreenState extends State<TeamProfileScreen> {
  final List<UserModel> _teamMembers = [];
  bool _isLoadingMembers = true;
  Team? _fetchedTeam;
  bool _isLoadingTeam = false;
  TeamGamificationProfile? _gamificationProfile;
  bool _loadingGamification = true;
  List<Map<String, dynamic>> _headToHeadRecords = [];
  bool _isGeneratingCode = false;

  Team get team => widget.team ?? _fetchedTeam!;

  @override
  void initState() {
    super.initState();
    final currentTeamId = widget.team?.id ?? widget.teamId;
    if (currentTeamId != null) {
      _loadGamificationProfile(currentTeamId);
      _loadHeadToHead(currentTeamId);
    }
    if (widget.team != null) {
      _loadMemberDetails();
    } else if (widget.teamId != null) {
      _loadTeamAndMembers();
    }
  }

  Future<void> _loadHeadToHead(String teamId) async {
    try {
      final records = await MatchupRepository().getAllHeadToHeadForTeam(teamId);
      if (mounted) {
        setState(() {
          _headToHeadRecords = records;
        });
      }
    } catch (e) {
      debugPrint('Error loading head to head: $e');
    }
  }

  Future<void> _loadGamificationProfile(String teamId) async {
    if (mounted) setState(() => _loadingGamification = true);
    try {
      final profile = await GamificationRepository.instance.getTeamGamificationProfile(teamId);
      if (mounted) {
        setState(() {
          _gamificationProfile = profile;
          _loadingGamification = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingGamification = false);
      debugPrint('Error loading gamification profile in team profile: $e');
    }
  }

  Future<void> _loadTeamAndMembers() async {
    setState(() {
      _isLoadingTeam = true;
    });
    try {
      final t = await TeamRepository().getTeam(widget.teamId!);
      if (mounted) {
        setState(() {
          _fetchedTeam = t;
          _isLoadingTeam = false;
        });
        if (t != null) {
          _loadMemberDetails();
        }
      }
    } catch (e) {
      debugPrint('Error loading team: $e');
      if (mounted) {
        setState(() {
          _isLoadingTeam = false;
        });
      }
    }
  }

  Future<void> _loadMemberDetails() async {
    final memberIds = team.memberUids.toSet()..remove(team.captainId.isEmpty ? team.memberUids.firstOrNull : team.captainId);
    if (memberIds.isNotEmpty) {
      try {
        final members = await UserRepository().getUsersByIds(memberIds.toList());
        if (mounted) {
          setState(() {
            _teamMembers.clear();
            _teamMembers.addAll(members);
            _isLoadingMembers = false;
          });
        }
      } catch (e) {
        debugPrint('Error loading team members: $e');
        if (mounted) setState(() => _isLoadingMembers = false);
      }
    } else {
      if (mounted) setState(() => _isLoadingMembers = false);
    }
  }

  Future<void> _generateMatchupInviteCode() async {
    setState(() => _isGeneratingCode = true);
    try {
      final res = await MatchupRepository().generateTeamInviteCode(team.id);
      final code = res['invite_code']?.toString().trim() ?? '';
      if (!mounted) return;
      if (res['success'] != true || code.isEmpty) {
        throw StateError('Team invitation code was not confirmed');
      }
      final rawExpiry = res['expires_at']?.toString() ?? '';
      final parsed = DateTime.tryParse(rawExpiry);
      // The RPC returns a UTC timestamp; older payloads omit the UTC marker.
      final expiry = parsed == null || parsed.isUtc
          ? parsed : DateTime.tryParse('${rawExpiry}Z');
      await showTeamMatchupInviteModal(context, code, expiresAt: expiry);
    } catch (_) {
      if (mounted) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(context, ar
            ? 'تعذّر إنشاء كود الدعوة. جرّب تاني.'
            : 'Could not create an invite code. Try again.');
      }
    } finally {
      if (mounted) setState(() => _isGeneratingCode = false);
    }
  }

  void _contactCaptain() async {
    var phone = team.captainPhone;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if ((phone == null || phone.trim().isEmpty) && team.captainId.isNotEmpty) {
      try {
        final captainData = await UserRepository().getUserData(team.captainId);
        phone = captainData?['phone']?.toString();
      } catch (e) {
        debugPrint('Error fetching captain phone: $e');
      }
    }

    if (!mounted) return;
    if (phone == null || phone.trim().isEmpty) {
      VSPFeedback.showError(
        context,
        isArabic ? 'رقم هاتف كابتن الفريق غير متوفر حالياً ' : 'Captain phone number is not available',
      );
      return;
    }

    final message = isArabic
        ? 'مرحباً كابتن ${team.captainName}، رأيت فريقك ${team.name} على تطبيق VSP وأود التواصل معك.'
        : 'Hello Captain ${team.captainName}, I saw your team ${team.name} on VSP and would like to contact you.';

    await VSPLauncherUtils.openWhatsApp(
      context,
      phone: phone,
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingTeam) {
      return const VSPScaffold(
        backgroundColor: VSPColors.background,
        body: Center(
          child: CircularProgressIndicator(color: VSPColors.accent),
        ),
      );
    }

    if (widget.team == null && _fetchedTeam == null) {
      return const VSPScaffold(
        backgroundColor: VSPColors.background,
        body: Center(
          child: Text('Team not found ', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final auth = Provider.of<app_auth.AuthProvider>(context, listen: false);
    final currentUid = auth.currentUser?.uid;
    final isCaptain = currentUid != null &&
        (currentUid == team.captainId || (team.memberUids.isNotEmpty && team.memberUids.first == currentUid));

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const VSPBackButton(),
        title: Text(isArabic ? 'ملف الفريق' : 'Team Profile', style: Theme.of(context).textTheme.displaySmall),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Team Hero Header
            TeamProfileHeroHeader(
              team: team,
              currentShield: _gamificationProfile?.currentShield,
              seasonXp: _gamificationProfile?.seasonXp,
              monthlyRank: _gamificationProfile?.monthlyRank,
              monthlyPoints: _gamificationProfile?.monthlyRankingPoints,
            ),

            if (team.bio.trim().isNotEmpty && !RegExp(r'^فريق كرة قدم من (.+?)\s*[—–-]\s*محافظة \1[.،。]?$').hasMatch(team.bio.trim()))
              Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(team.bio)),
            const SizedBox(height: VSPSpacing.md),
            // 3. Captain Info
            TeamProfileCaptainCard(
              team: team,
              onContactCaptain: _contactCaptain,
            ),

            // 4. Team Roster
            TeamProfileRosterSection(
              members: _teamMembers,
              isLoading: _isLoadingMembers,
            ),

            const SizedBox(height: VSPSpacing.xxxl),

            // 5. Public Gamification, Shield, Achievements & Season History
            if (_gamificationProfile != null) ...[
              TeamGamificationPanel(
                profile: _gamificationProfile!,
                team: team,
                isPrivateView: false,
                showCurrentShield: false,
              ),
              const SizedBox(height: VSPSpacing.xxl),
            ] else ...[
              if (_loadingGamification)
                const Center(child: CircularProgressIndicator())
              else
                TextButton.icon(
                  onPressed: () => _loadGamificationProfile(team.id),
                  icon: const Icon(Icons.refresh),
                  label: Text(isArabic ? 'تعذر تحميل الدروع — إعادة المحاولة' : 'Shield data unavailable — retry'),
                ),
              TeamProfileAchievementsSection(team: team),
            ],

            ExpansionTile(
              title: Text(isArabic ? 'سجل الفريق' : 'Team record'),
              children: [TeamProfileStatsGrid(team: team, totalMembersCount: team.rosterCount)],
            ),
            // 6. Head to Head History
            if (_headToHeadRecords.isNotEmpty) ...[
              const SizedBox(height: VSPSpacing.xxxl),
              TeamProfileHeadToHeadSection(
                team: team,
                headToHeadRecords: _headToHeadRecords,
              ),
            ],

            const SizedBox(height: VSPSpacing.xxxl),

            // 7. Action Button (Generate Matchup Code for Captain OR Challenge)
            TeamProfileActionBar(
              team: team,
              isCaptain: isCaptain,
              isGeneratingCode: _isGeneratingCode,
              onGenerateCode: _generateMatchupInviteCode,
              onChallengeTeam: _contactCaptain,
            ),
            const SizedBox(height: VSPSpacing.xxl),
          ],
        ),
      ),
    );
  }
}
