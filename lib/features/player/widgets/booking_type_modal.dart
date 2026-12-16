import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/providers/auth_provider.dart' as app_auth;
import '../../../core/providers/booking_provider.dart';
import '../../../core/repositories/team_repository.dart';
import '../../../data/models.dart';
import '../screens/booking_confirmation_screen.dart';
import '../screens/challenge_select_team_screen.dart';
import 'create_team_sheet.dart';

/// Modal Bottom Sheet لاختيار نوع الحجز بدون أي إيموجي (No Emojis)
class BookingTypeModal extends StatefulWidget {
  final Stadium stadium;

  const BookingTypeModal({super.key, required this.stadium});

  static Future<void> show(BuildContext context, Stadium stadium) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BookingTypeModal(stadium: stadium),
    );
  }

  @override
  State<BookingTypeModal> createState() => _BookingTypeModalState();
}

class _BookingTypeModalState extends State<BookingTypeModal> {
  bool _isLoading = false;

  Future<void> _handleOptionSelect(String typeId) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final type = switch (typeId) {
      'Open Join Match' => BookingType.openJoin,
      'Challenge Match' => BookingType.challenge,
      _ => BookingType.personal,
    };
    try {
      await BookingEntryFlow.open(
        context,
        widget.stadium,
        type,
        closeSheet: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: EdgeInsets.fromLTRB(
        VSPSpacing.md,
        VSPSpacing.md,
        VSPSpacing.md,
        MediaQuery.of(context).padding.bottom + VSPSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: VSPColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(VSPRadius.xl)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // This sheet is secondary to the normal booking CTA.
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: VSPColors.divider,
                  borderRadius: BorderRadius.circular(VspCorner.track),
                ),
              ),
            ),
            const SizedBox(height: VSPSpacing.lg),
            // Title & Close Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'خيارات المباراة الأخرى' : 'Other match options',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: VspTypeSize.section,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(
                    Iconsax.close_circle_copy,
                    color: VSPColors.textSecondary,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(color: VSPColors.divider, height: 24),
            // Option 1: Standard Pitch Booking
            _buildOptionCard(
              context,
              id: 'Book a Pitch',
              title: isArabic ? 'حجز ملعب عادي' : 'Standard Pitch Booking',
              subtitle: isArabic
                  ? 'حجز مباشر وسريع للملعب لوقتك الخاص بدون إضافة لاعبين'
                  : 'Direct pitch booking for your group without extra player matching',
              iconData: Iconsax.calendar_1_copy,
            ),
            const SizedBox(height: VSPSpacing.md),
            // Option 2: Open Gathering Match
            _buildOptionCard(
              context,
              id: 'Open Join Match',
              title: isArabic ? 'حجز تجميعي خاص' : 'Private Collective Match',
              subtitle: isArabic
                  ? 'أنشئ حجزاً خاصاً واجمع أصحابك من خلال رابط الدعوة أو كود الحجز'
                  : 'Create a private collective booking and invite your players with a link or booking code',
              iconData: Iconsax.people_copy,
            ),
            const SizedBox(height: VSPSpacing.md),
            // Option 3: Team Challenge Match
            _buildOptionCard(
              context,
              id: 'Challenge Match',
              title: isArabic ? 'مباراة تحدي فرق' : 'Team Challenge Match',
              subtitle: isArabic
                  ? 'مباراة تحدي بين فريقك وفريق آخر واحتساب نقاط الترتيب الشهري وXP الموسم'
                  : 'Competitive match between two teams for monthly standings & season XP',
              iconData: Iconsax.cup_copy,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String id,
    required String title,
    required String subtitle,
    required IconData iconData,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: VSPColors.surfaceAlt,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        border: Border.all(color: VSPColors.divider, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _handleOptionSelect(id),
            child: Padding(
              padding: const EdgeInsets.all(VSPSpacing.lg),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: VSPColors.iconBadgeBg,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: VSPColors.accent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(iconData, color: VSPColors.accent, size: 22),
                  ),
                  const SizedBox(width: VspSpace.inset),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: VspTypeSize.body,
                          ),
                        ),
                        const SizedBox(height: VSPSpacing.xs),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: VSPColors.textSecondary,
                            fontSize: VspTypeSize.label,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: VSPSpacing.sm),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Iconsax.arrow_left_2_copy
                        : Iconsax.arrow_right_3_copy,
                    color: VSPColors.textSecondary,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared entry paths for both stadium actions and the optional type sheet.
abstract final class BookingEntryFlow {
  static Future<void> open(
    BuildContext context,
    Stadium stadium,
    BookingType type, {
    bool closeSheet = false,
    Future<Team?> Function(String)? lookupTeam,
  }) async {
    final auth = context.read<app_auth.AuthProvider>();
    final booking = context.read<BookingProvider>();
    final navigator = Navigator.of(context);
    final uid = auth.currentUser?.uid;
    if (type == BookingType.challenge && uid != null) {
      final team = await (lookupTeam ?? TeamRepository().getUserTeam)(uid);
      if (!context.mounted || auth.currentUser?.uid != uid) return;
      if (team == null) {
        final created = await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const CreateTeamSheet(),
        );
        if (created != true || !context.mounted) return;
      }
    }

    if (!context.mounted || !navigator.mounted || auth.currentUser?.uid != uid) {
      return;
    }
    final now = DateTime.now();
    booking.setDraft(
      BookingDraft(
        stadiumId: stadium.id,
        stadiumName: stadium.name,
        stadiumImageUrl: stadium.imageUrl,
        ownerId: stadium.ownerId,
        hostName: auth.userModel?.name,
        hostAvatarUrl: auth.userModel?.profileImageUrl,
        startTime: now,
        endTime: now.add(const Duration(hours: 1)),
        bookingType: type,
        isPrivate: true,
        rentBall: false,
        totalPrice: 0,
        needsDeposit: stadium.needsDeposit,
      ),
    );
    if (closeSheet) navigator.pop();
    if (type == BookingType.challenge) {
      await navigator.push<void>(
        MaterialPageRoute(
          builder: (_) => ChallengeSelectTeamScreen(
            stadium: stadium,
            bookingType: 'Challenge',
          ),
        ),
      );
    } else {
      await navigator.push<void>(
        MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(
            stadium: stadium,
            bookingType: type == BookingType.openJoin ? 'OpenJoin' : 'Personal',
          ),
        ),
      );
    }
  }
}
