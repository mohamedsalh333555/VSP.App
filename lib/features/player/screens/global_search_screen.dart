import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/vsp_ui.dart';
import 'dart:async';
import '../../../core/repositories/search_repository.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../../../data/models.dart';
import 'stadium_details_screen.dart';
import 'championship_details_screen.dart';
import 'team_profile_screen.dart';
import '../widgets/collective_match_invite_sheet.dart';
import '../../../core/repositories/match_repository.dart';

class GlobalSearchScreen extends StatefulWidget {
  final String? initialQuery;
  const GlobalSearchScreen({super.key, this.initialQuery});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  late TextEditingController _searchController;
  bool _isSearching = false;
  bool _searchFailed = false;
  int _searchRevision = 0;
  Map<String, List<dynamic>> _results = {
    'stadiums': [],
    'teams': [],
    'championships': [],
  };

  // Recent searches will be populated from user interaction
  final List<String> _recentSearches = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _requestSearch(widget.initialQuery!, debounce: false);
    }
  }

  void _requestSearch(String raw, {bool debounce = true}) {
    _debounce?.cancel();
    final query = raw.trim();
    final revision = ++_searchRevision;
    setState(() {
      _results = const {'stadiums': [], 'teams': [], 'championships': []};
      _searchFailed = false;
      _isSearching = query.isNotEmpty;
    });
    if (query.isEmpty) return;
    if (debounce) {
      _debounce = Timer(const Duration(milliseconds: 500), () {
        _performSearch(query, revision);
      });
    } else {
      _performSearch(query, revision);
    }
  }

  Future<void> _performSearch(String query, int revision) async {
    try {
      final repository =
          context.read<SearchRepository?>() ?? SearchRepository();
      final results = await repository
          .globalUnifiedSearch(query)
          .timeout(const Duration(seconds: 10));
      if (!mounted || revision != _searchRevision) return;
      setState(() {
        _results = results;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted || revision != _searchRevision) return;
      setState(() {
        _searchFailed = true;
        _isSearching = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCollectiveInviteCode() async {
    var enteredCode = '';
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(ar ? 'كود التجميعية' : 'Collective match code'),
        content: TextField(
          onChanged: (value) => enteredCode = value,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
          decoration: InputDecoration(
            hintText: ar ? 'مثال: AB12CD34' : 'e.g. AB12CD34',
            hintStyle: const TextStyle(color: VSPColors.textSecondary),
            filled: true,
            fillColor: VSPColors.surfaceAlt,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(VSPRadius.md),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, enteredCode.trim().toUpperCase()),
            child: Text(ar ? 'فتح' : 'Open'),
          ),
        ],
      ),
    );
    if (code == null || code.isEmpty || !mounted) return;

    final data = await MatchRepository().getPrivateCollectiveInviteByCode(code);
    if (!mounted) return;
    final token = data?['invite_token']?.toString();
    if (token == null || token.isEmpty) {
      VSPFeedback.showError(
        context,
        ar
            ? 'كود التجميعية غير صالح أو انتهى.'
            : 'The collective match code is invalid or expired.',
      );
      return;
    }
    await CollectiveMatchInviteSheet.showForInvite(
      context,
      inviteToken: token,
      initialInviteData: data,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasResults = _results.values.any((list) => list.isNotEmpty);
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? 72
            : null,
        title: TextField(
          controller: _searchController,
          autofocus: widget.initialQuery == null,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: AppLocalizations.of(context)!.searchHint,
            hintStyle: const TextStyle(color: VSPColors.textSecondary),
            border: InputBorder.none,
          ),
          onChanged: _requestSearch,
          onSubmitted: (value) {
            final term = value.trim();
            if (term.isEmpty) return;
            _recentSearches.remove(term);
            _recentSearches.insert(0, term);
            if (_recentSearches.length > 6) _recentSearches.removeLast();
            _requestSearch(term, debounce: false);
          },
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(
                Iconsax.close_circle_copy,
                color: VSPColors.textSecondary,
              ),
              tooltip: ar ? 'مسح البحث' : 'Clear search',
              onPressed: () {
                _searchController.clear();
                _requestSearch('', debounce: false);
              },
            ),
        ],
      ),
      body: _isSearching
          ? const Center(
              child: CircularProgressIndicator(color: VSPColors.accent),
            )
          : SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(
                left: VSPSpacing.md,
                right: VSPSpacing.md,
                top: VSPSpacing.md,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + VSPSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_searchController.text.trim().isEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(VspSpace.inset),
                      margin: const EdgeInsets.only(bottom: VSPSpacing.lg),
                      decoration: BoxDecoration(
                        color: VSPColors.surface,
                        borderRadius: BorderRadius.circular(VSPRadius.lg),
                        border: Border.all(color: VSPColors.divider),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: VSPColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(VSPRadius.md),
                            ),
                            child: const Icon(
                              Iconsax.key_copy,
                              color: VSPColors.accent,
                            ),
                          ),
                          const SizedBox(width: VSPSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ar
                                      ? 'كود التجميعية'
                                      : 'Collective match code',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _openCollectiveInviteCode,
                            child: Text(ar ? 'فتح' : 'Open'),
                          ),
                        ],
                      ),
                    ),
                    if (_recentSearches.isNotEmpty) ...[
                      Text(
                        AppLocalizations.of(context)!.recentSearches,
                        style: const TextStyle(
                          color: VSPColors.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: VSPSpacing.md),
                      Wrap(
                        spacing: 8,
                        children: _recentSearches
                            .map(
                              (s) => ActionChip(
                                label: Text(
                                  s,
                                  style: const TextStyle(color: Colors.black),
                                ),
                                backgroundColor: VSPColors.accent.withValues(
                                  alpha: 0.8,
                                ),
                                onPressed: () {
                                  _searchController.text = s;
                                  _requestSearch(s, debounce: false);
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ] else if (_searchFailed) ...[
                    Center(
                      child: Column(
                        children: [
                          Text(
                            ar
                                ? 'تعذّر تحميل نتائج البحث.'
                                : 'Could not load search results.',
                          ),
                          TextButton(
                            onPressed: () => _requestSearch(
                              _searchController.text,
                              debounce: false,
                            ),
                            child: Text(ar ? 'حاول تاني' : 'Try again'),
                          ),
                        ],
                      ),
                    ),
                  ] else if (!hasResults) ...[
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 100),
                        child: Text(
                          AppLocalizations.of(context)!.noResults,
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    _buildCategory(
                      AppLocalizations.of(context)!.stadiumsCategory,
                      _results['stadiums'] ?? const [],
                    ),
                    _buildCategory(
                      AppLocalizations.of(context)!.teamsCategory,
                      _results['teams'] ?? const [],
                    ),
                    _buildCategory(
                      AppLocalizations.of(context)!.championshipsCategory,
                      _results['championships'] ?? const [],
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildCategory(String title, List<dynamic> items) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            title,
            style: const TextStyle(
              color: VSPColors.accent,
              fontWeight: FontWeight.bold,
              fontSize: VspTypeSize.title,
            ),
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            String name = '';
            String sub = '';
            IconData icon = Iconsax.info_circle_copy;
            VoidCallback? onTap;

            if (item is Stadium) {
              name = item.name;
              sub = item.location;
              icon = Iconsax.location_copy;
              onTap = () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => StadiumDetailsScreen(stadium: item),
                ),
              );
            } else if (item is Team) {
              name = item.name;
              sub = '${item.sportType} - ${item.governorate}';
              icon = Iconsax.people_copy;
              onTap = () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => TeamProfileScreen(team: item),
                ),
              );
            } else if (item is Championship) {
              name = item.name;
              sub = AppLocalizations.of(
                context,
              )!.prizeLabel(item.grandPrize.toString());
              icon = Iconsax.cup_copy;
              onTap = () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) => ChampionshipDetailsScreen(championship: item),
                ),
              );
            }

            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(VSPSpacing.sm),
                decoration: BoxDecoration(
                  color: VSPColors.surface,
                  borderRadius: BorderRadius.circular(VSPRadius.sm),
                ),
                child: Icon(icon, color: VSPColors.textSecondary, size: 20),
              ),
              title: Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              subtitle: Text(
                sub,
                style: const TextStyle(
                  color: VSPColors.textSecondary,
                  fontSize: VspTypeSize.label,
                ),
              ),
              onTap: onTap,
            );
          },
        ),
      ],
    );
  }
}
