import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/egypt_governorates.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';
import '../../../../data/models.dart';
import '../../../../core/repositories/tournament_repository.dart';
import '../../../../shared/widgets/vsp_fade_in_item.dart';
import '../../screens/championship_details_screen.dart';
import '../championship_card.dart';
import 'champion_empty_state.dart';

class ChampionshipsListTab extends StatefulWidget {
  final Stream<List<Championship>>? championshipsStream;
  final String selectedLocation;
  final String selectedSport;
  final ValueChanged<String> onLocationChanged;
  final VoidCallback onRetry;
  final TournamentRepository? tournamentRepository;

  const ChampionshipsListTab({
    super.key,
    this.championshipsStream,
    required this.selectedLocation,
    this.selectedSport = 'Football',
    required this.onLocationChanged,
    required this.onRetry,
    this.tournamentRepository,
  });

  @override
  State<ChampionshipsListTab> createState() => _ChampionshipsListTabState();
}

class _ChampionshipsListTabState extends State<ChampionshipsListTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late Stream<List<Championship>> _stream;

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  void _initStream() {
    if (widget.championshipsStream != null) {
      _stream = widget.championshipsStream!;
    } else {
      _stream = (widget.tournamentRepository ?? TournamentRepository())
          .getChampionshipsStream(
        governorate: widget.selectedLocation,
        sportType: widget.selectedSport,
      );
    }
  }

  @override
  void didUpdateWidget(covariant ChampionshipsListTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.championshipsStream != null &&
        widget.championshipsStream != oldWidget.championshipsStream) {
      _stream = widget.championshipsStream!;
    } else if (widget.championshipsStream == null &&
        (oldWidget.selectedLocation != widget.selectedLocation ||
            oldWidget.selectedSport != widget.selectedSport)) {
      setState(() {
        _initStream();
      });
    }
  }

  void _handleRetry() {
    setState(() {
      _initStream();
    });
    widget.onRetry();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userGovRaw = auth.userModel?.governorate ?? auth.governorate;
    final userGov = EgyptGovernorates.resolveGoogleName(userGovRaw) ?? userGovRaw;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isDifferentGov = userGov.isNotEmpty && widget.selectedLocation.toLowerCase() != userGov.toLowerCase();

    return StreamBuilder<List<Championship>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: VSPColors.accent));
        }
        if (snapshot.hasError && (!snapshot.hasData || snapshot.data!.isEmpty)) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Iconsax.refresh_copy, color: VSPColors.warning, size: 36),
                  const SizedBox(height: VSPSpacing.md),
                  Text(
                    isArabic
                        ? 'تعذر التحديث اللحظي، اسحب للأسفل للتحديث'
                        : 'Realtime update unavailable, pull to refresh',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: VSPColors.textSecondary, fontSize: VspTypeSize.bodySmall),
                  ),
                  const SizedBox(height: VspSpace.inset),
                  TextButton.icon(
                    onPressed: _handleRetry,
                    icon: const Icon(Iconsax.refresh_copy, color: VSPColors.accent, size: 16),
                    label: Text(
                      isArabic ? 'إعادة المحاولة' : 'Retry',
                      style: const TextStyle(color: VSPColors.accent, fontSize: VspTypeSize.bodySmall),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final championships = snapshot.data ?? [];

        return Column(
          children: [
            // Quick return banner if browsing a different governorate
            if (isDifferentGov)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: VSPColors.surface,
                  borderRadius: BorderRadius.circular(VSPRadius.lg),
                  border: Border.all(color: VSPColors.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Iconsax.location_copy, color: VSPColors.accent, size: 16),
                    const SizedBox(width: VSPSpacing.sm),
                    Expanded(
                      child: Text(
                        isArabic ? 'تتصفح بطولات: ${widget.selectedLocation}' : 'Viewing: ${widget.selectedLocation}',
                        style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
                      ),
                    ),
                    InkWell(
                      onTap: () => widget.onLocationChanged(userGov),
                      borderRadius: BorderRadius.circular(VSPRadius.sm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          isArabic ? 'بطولاتي ($userGov)' : 'My City ($userGov)',
                          style: const TextStyle(color: VSPColors.accent, fontSize: VspTypeSize.label, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Content List
            Expanded(
              child: championships.isEmpty
                  ? ChampionshipsEmptyState(
                      locationName: isArabic
                          ? (EgyptGovernorates.governorateToArabic[widget.selectedLocation] ?? widget.selectedLocation)
                          : widget.selectedLocation,
                      showReturnButton: isDifferentGov,
                      onReturn: () => widget.onLocationChanged(userGov),
                    )
                  : ListView.builder(
                      padding: VSPScrollPadding.forList(
                        context,
                        hasFloatingNavBar: true,
                        horizontal: 0,
                        top: isDifferentGov ? 0 : 16,
                      ),
                      physics: const BouncingScrollPhysics(),
                      itemCount: championships.length,
                      itemBuilder: (context, index) {
                        final championship = championships[index];
                        return VSPFadeInItem(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ChampionshipDetailsScreen(championship: championship),
                                  ),
                                );
                              },
                              child: ChampionshipCard(championship: championship),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
