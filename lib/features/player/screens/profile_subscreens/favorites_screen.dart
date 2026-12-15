import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/stadium_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/vsp_ui.dart';
import '../../../../data/models.dart';
import '../../../../shared/widgets/stadium_card.dart';
import '../../../../shared/widgets/vsp_back_button.dart';
import '../../../../shared/widgets/vsp_empty_state.dart';
import '../stadium_details_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String? _userId;
  List<String> _ids = const [];
  Future<List<Stadium>>? _stadiums;

  Future<List<Stadium>> _load(List<String> ids) {
    final repo = context.read<StadiumRepository?>() ?? StadiumRepository();
    return repo.getStadiumsByIds(ids);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final listInset =
        MediaQuery.sizeOf(context).width < 360 &&
            MediaQuery.textScalerOf(context).scale(14) > 18
        ? VSPSpacing.xs
        : VSPSpacing.md;
    final user = context.watch<AuthProvider>().userModel;
    final ids = user?.favoriteStadiums ?? const <String>[];
    if (_userId != user?.uid || !listEquals(_ids, ids)) {
      _userId = user?.uid;
      _ids = List.unmodifiable(ids);
      _stadiums = _ids.isEmpty ? null : _load(_ids);
    }

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: const VSPBackButton(),
        title: Text(
          isAr ? 'الملاعب المفضلة' : 'Favorite Stadiums',
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ),
      body: _stadiums == null
          ? VSPEmptyState(
              icon: Iconsax.heart_copy,
              title: isAr ? 'لا توجد ملاعب مفضلة بعد' : 'No Favorites Yet',
              subtitle: isAr
                  ? 'اضغط على القلب لحفظ ملعب.'
                  : 'Tap a heart to save a pitch.',
            )
          : FutureBuilder<List<Stadium>>(
              future: _stadiums,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: VSPColors.accent),
                  );
                }
                final stadiums = snapshot.data ?? const <Stadium>[];
                if (stadiums.isEmpty) {
                  return VSPEmptyState(
                    icon: Iconsax.search_normal_copy,
                    title: isAr
                        ? 'الملاعب المفضلة غير متاحة'
                        : 'Favorite stadiums unavailable',
                    buttonText: isAr ? 'إعادة المحاولة' : 'Try again',
                    onButtonPressed: () => setState(() {
                      _stadiums = _load(_ids);
                    }),
                  );
                }
                return ListView.builder(
                  padding: EdgeInsets.symmetric(
                    horizontal: listInset,
                    vertical: VSPSpacing.md,
                  ),
                  itemCount: stadiums.length,
                  itemBuilder: (context, index) {
                    final stadium = stadiums[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: VSPSpacing.md),
                      child: StadiumCard(
                        stadium: stadium,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                StadiumDetailsScreen(stadium: stadium),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
