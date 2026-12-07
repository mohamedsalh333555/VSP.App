import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/constants/egypt_governorates.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/champion/champion_podium_components.dart';
import '../widgets/champion/championships_list_tab.dart';
import '../widgets/champion/teams_ranking_tab.dart';
import '../widgets/champion/strongest_team_tab.dart';
import '../widgets/champion/season_xp_board.dart';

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
  int _selectedTabIndex = 0;

  // Filter states
  String _selectedLocation = 'All';
  String _selectedSport = 'All';
  _RankingView _rankingView = _RankingView.monthly;
  bool _locationInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _selectedTabIndex = _tabController.index;
      });
    });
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
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              height: 48,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: VSPColors.surface,
                borderRadius: BorderRadius.circular(VSPRadius.full),
                border: Border.all(color: VSPColors.divider, width: 0.5),
              ),
              child: Stack(
                children: [
                  // Animated background pill for 3 tabs
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    alignment: Directionality.of(context) == TextDirection.rtl 
                        ? (_selectedTabIndex == 0
                            ? Alignment.centerRight
                            : (_selectedTabIndex == 1
                                ? Alignment.center
                                : Alignment.centerLeft)) 
                        : (_selectedTabIndex == 0
                            ? Alignment.centerLeft
                            : (_selectedTabIndex == 1
                                ? Alignment.center
                                : Alignment.centerRight)),
                    child: FractionallySizedBox(
                      widthFactor: 1.0 / 3.0,
                      child: Container(
                        height: 42,
                        decoration: BoxDecoration(
                          color: VSPColors.accent,
                          borderRadius: BorderRadius.circular(VSPRadius.full),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      // Tab 0: Championships
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(0),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Builder(
                              builder: (context) {
                                final isArabic = Localizations.localeOf(context).languageCode == 'ar';
                                final label = isArabic ? 'البطولات' : 'Tournaments';
                                return Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        color: _selectedTabIndex == 0 ? Colors.black : VSPColors.textSecondary,
                                        fontWeight: _selectedTabIndex == 0 ? FontWeight.w900 : FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      // Tab 1: Teams
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(1),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Text(
                              AppLocalizations.of(context)!.teams,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: _selectedTabIndex == 1 ? Colors.black : VSPColors.textSecondary,
                                    fontWeight: _selectedTabIndex == 1 ? FontWeight.w900 : FontWeight.bold,
                                    fontSize: 13,
                                  ),
                            ),
                          ),
                        ),
                      ),
                      // Tab 2: Strongest Team Official VSP Championship
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(2),
                          behavior: HitTestBehavior.opaque,
                          child: Center(
                            child: Text(
                              Localizations.localeOf(context).languageCode == 'ar'
                                  ? 'أقوى فريق'
                                  : 'Strongest Team',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: _selectedTabIndex == 2 ? Colors.black : VSPColors.textSecondary,
                                    fontWeight: _selectedTabIndex == 2 ? FontWeight.w900 : FontWeight.bold,
                                    fontSize: 13,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
                  const SizedBox(width: 10), 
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

            const SizedBox(height: VSPSpacing.lg),

            // Tab Views with smooth swipe gestures
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const BouncingScrollPhysics(),
                children: [
                  ChampionshipsListTab(
                    selectedLocation: _selectedLocation,
                    selectedSport: _selectedSport,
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
      padding: const EdgeInsets.symmetric(horizontal: 14),
      height: 44,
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
                fontSize: 13,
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
                          fontSize: 13,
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
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white, fontSize: 13),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
