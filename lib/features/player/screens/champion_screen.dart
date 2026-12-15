import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/constants/egypt_governorates.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/tournament_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../shared/widgets/vsp_segmented_tabs.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/champion/champion_podium_components.dart';
import '../widgets/champion/championships_list_tab.dart';
import '../widgets/champion/season_xp_board.dart';
import '../widgets/champion/strongest_team_tab.dart';
import '../widgets/champion/teams_ranking_tab.dart';

enum _RankingView { monthly, seasonXp }

final GlobalKey<ChampionScreenState> championScreenKey = GlobalKey<ChampionScreenState>();

class ChampionScreen extends StatefulWidget {
  const ChampionScreen({super.key});

  @override
  State<ChampionScreen> createState() => ChampionScreenState();
}

class ChampionScreenState extends State<ChampionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Filter states
  String _selectedLocation = 'All';
  String _selectedSport = 'All';
  _RankingView _rankingView = _RankingView.monthly;
  bool _locationInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }
  
  void switchToTab(int index) {
    if (_tabController.length > index) {
      _tabController.animateTo(index);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_locationInitialized) return;
    final governorate = context.read<AuthProvider>().governorate.trim();
    if (governorate.isNotEmpty && EgyptGovernorates.allGovernorates.contains(governorate)) {
      _selectedLocation = governorate;
    }
    _locationInitialized = true;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compactEnglish = Localizations.localeOf(context).languageCode == 'en' &&
        MediaQuery.sizeOf(context).width < 360 &&
        MediaQuery.textScalerOf(context).scale(14) > 18;
    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          AppLocalizations.of(context)!.champion,
          style: Theme.of(context).textTheme.displayMedium,
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.md),
              child: AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) => VspSegmentedTabs(
                  labels: Localizations.localeOf(context).languageCode == 'ar'
                      ? const ['البطولات', 'ترتيب الفرق', 'أقوى فريق']
                      : compactEnglish
                          ? const ['Events', 'Ranks', 'Top team']
                          : const ['Tournaments', 'Rankings', 'Strongest Team'],
                  selectedIndex: _tabController.index,
                  onSelected: (index) => _tabController.animateTo(index),
                ),
              ),
            ),

            const SizedBox(height: VSPSpacing.md),

            // Filters Row - 2 Symmetrical Wide Dropdowns
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Dropdown 1: Governorates (with 'All' / 'كل المحافظات' at start)
                  Expanded(
                    child: _buildFunctionalDropdown(
                      value: _selectedLocation,
                      items: ['All', ...EgyptGovernorates.allGovernorates],
                      onChanged: (val) => setState(() => _selectedLocation = val!),
                    ),
                  ),
                  const SizedBox(width: VspSpace.compact), 
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, _) => _tabController.index == 1
                          ? _buildRankingDropdown()
                          : _buildFunctionalDropdown(
                              value: _selectedSport,
                              items: ['All', ...VSPConstants.sports],
                              onChanged: (val) =>
                                  setState(() => _selectedSport = val!),
                              isSport: true,
                            ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: VSPSpacing.md),

            // Tab Views with smooth swipe gestures
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const BouncingScrollPhysics(),
                children: [
                  ChampionshipsListTab(
                    selectedLocation: _selectedLocation,
                    selectedSport: _selectedSport,
                    tournamentRepository: context.read<TournamentRepository?>(),
                    onLocationChanged: (loc) => setState(() => _selectedLocation = loc),
                    onRetry: () => setState(() {}),
                  ),
                  _rankingView == _RankingView.monthly
                      ? TeamsRankingTab(
                          selectedLocation: _selectedLocation,
                          selectedSport: 'All',
                          onRetry: () => setState(() {}),
                        )
                      : SeasonXpBoard(
                          governorate: _selectedLocation,
                          sport: 'All',
                        ),
                  StrongestTeamTab(
                    selectedLocation: _selectedLocation,
                    onRetry: () => setState(() {}),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankingDropdown() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return _buildDropdown<_RankingView>(
      value: _rankingView,
      items: _RankingView.values,
      labelFor: (item) => switch (item) {
        _RankingView.monthly => isArabic ? 'الدوري الشهري' : 'Monthly league',
        _RankingView.seasonXp => isArabic ? 'XP الموسم' : 'Season XP',
      },
      onChanged: (value) {
        if (value == null || value == _rankingView) return;
        setState(() => _rankingView = value);
      },
    );
  }

  Widget _buildFunctionalDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    bool isSport = false,
  }) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final allLabel = isSport
        ? (isArabic ? 'كل الرياضات' : 'All sports')
        : (isArabic ? 'كل المحافظات' : 'All governorates');
    String labelFor(String item) => item == 'All'
        ? allLabel
        : championTranslateItem(context, item, isSport: isSport);
    return _buildDropdown<String>(
      value: value,
      items: items,
      labelFor: labelFor,
      onChanged: onChanged,
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<T> items,
    required String Function(T) labelFor,
    required ValueChanged<T?> onChanged,
  }) {
    final effectiveValue = items.contains(value) ? value : items.first;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: VSPSpacing.sm),
      height: VSPSize.buttonHeight,
      decoration: BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider, width: 0.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: effectiveValue,
          icon: const Icon(Iconsax.arrow_down_1_copy, color: VSPColors.textSecondary, size: 16),
          dropdownColor: VSPColors.surface,
          isExpanded: true,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: VspTypeSize.bodySmall,
              ),
          onChanged: onChanged,
          selectedItemBuilder: (BuildContext context) {
            return items.map<Widget>((T item) {
              return Container(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    labelFor(item),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: VspTypeSize.bodySmall,
                        ),
                  ),
                ),
              );
            }).toList();
          },
          items: items.map<DropdownMenuItem<T>>((T item) {
            return DropdownMenuItem<T>(
              value: item,
              child: Text(
                labelFor(item),
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: VSPColors.textPrimary, fontSize: VspTypeSize.bodySmall),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
