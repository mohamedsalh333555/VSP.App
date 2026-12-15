import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:flutter/services.dart';
import 'package:vsp_application/core/utils/vsp_feedback.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart' as app_auth;
import '../../../core/repositories/team_repository.dart';
import '../../../core/repositories/gamification_repository.dart';
import '../../../core/repositories/match_repository.dart';
import '../../../data/models.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/services/sharing_service.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/services/support_service.dart';
import '../../../shared/widgets/public_match_card.dart';
import '../../../shared/widgets/team_card_hero.dart';
import 'player_home_screen.dart';

class TeamDashboardScreen extends StatefulWidget {
  const TeamDashboardScreen({super.key});

  @override
  State<TeamDashboardScreen> createState() => _TeamDashboardScreenState();
}

class _TeamDashboardScreenState extends State<TeamDashboardScreen> {
  Team? _userTeam;
  final ScrollController _scrollController = ScrollController();
  late final Stream<List<Booking>> _matchesStream;

  @override
  void initState() {
    super.initState();
    final matches = context.read<MatchRepository?>() ?? MatchRepository();
    _matchesStream = matches.getPublicMatches();
    _fetchUserTeam();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserTeam() async {
    final auth = Provider.of<app_auth.AuthProvider>(context, listen: false);
    if (auth.isAuthenticated) {
      final team = await TeamRepository().getUserTeam(auth.currentUser!.uid);
      if (mounted) {
        setState(() => _userTeam = team);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          AppLocalizations.of(context)!.matchesTitle,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        actions: [
          if (_userTeam != null)
            IconButton(
              icon: const Icon(Iconsax.share_copy, color: VSPColors.accent),
              onPressed: () => _showTeamCard(context, _userTeam!),
            ),
          IconButton(
            icon: const Icon(Iconsax.headphones_copy, color: VSPColors.textSecondary),
            onPressed: () => SupportService().openSupport(context),
          ),
          const SizedBox(width: VSPSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: _buildGatheringTab(),
      ),
    );
  }

  Widget _buildGatheringTab() {
    return StreamBuilder<List<Booking>>(
      stream: _matchesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final isArabic = Localizations.localeOf(context).languageCode == 'ar';
          return VSPStateView(
            state: VSPUiState.error,
            title: isArabic ? 'تعذر تحميل المباريات' : 'Could not load matches',
            message: isArabic
                ? 'راجع الاتصال وحاول مرة تانية.'
                : 'Check your connection and try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: VSPSpacing.md),
            itemCount: 5,
            itemBuilder: (context, index) => const CardSkeleton(),
          );
        }

        final bookings = snapshot.data ?? [];

        if (bookings.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Iconsax.cup_copy,
                  color: VSPColors.textPrimary.withValues(alpha: 0.1),
                  size: 80,
                ),
                const SizedBox(height: VSPSpacing.md),
                Text(
                  AppLocalizations.of(context)!.noMatchesAvailable,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: VSPSpacing.xs),
                GestureDetector(
                  onTap: () {
                    playerHomeScreenKey.currentState?.switchToTab(0);
                  },
                  child: Text(
                    AppLocalizations.of(context)!.hostOne,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: VSPColors.accent,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                      decorationColor: VSPColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: VSPScrollPadding.forList(context, hasFloatingNavBar: true, top: VSPSpacing.md),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: VSPSpacing.md),
              child: PublicMatchCard(
                booking: bookings[index],
                highlighted:
                    _userTeam != null &&
                    bookings[index].bookingType == BookingType.team &&
                    bookings[index].playerTeamId != null,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showTeamCard(BuildContext context, Team team) async {
    final profile = await GamificationRepository.instance.getTeamGamificationProfile(team.id);
    if (!context.mounted) return;
    VSPFeedback.triggerSuccess();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeamCardHero(team: team, gamificationProfile: profile),
            const SizedBox(height: VSPSpacing.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Iconsax.close_circle_copy),
                  label: Text(AppLocalizations.of(context)!.close),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.surfaceAlt,
                    foregroundColor: VSPColors.textPrimary,
                  ),
                ),
                const SizedBox(width: VSPSpacing.md),
                ElevatedButton.icon(
                  onPressed: () {
                    SharingService().shareText(
                      AppLocalizations.of(context)!.shareTeamText(team.name, team.rankTitle),
                    );
                  },
                  icon: const Icon(Iconsax.share_copy),
                  label: Text(AppLocalizations.of(context)!.shareLink),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSPColors.accent,
                    foregroundColor: VSPColors.background,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
