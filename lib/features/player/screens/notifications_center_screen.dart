import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../shared/widgets/vsp_animated_button.dart';
import '../../../shared/widgets/vsp_empty_state.dart';
import '../../../shared/widgets/vsp_fade_in_item.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../../../core/services/notification/notification_ui_helper.dart';
import '../../../data/models.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/repositories/notification_repository.dart';
import '../../../core/utils/app_date_formatter.dart';
import 'package:provider/provider.dart';

class NotificationsCenterScreen extends StatefulWidget {
  const NotificationsCenterScreen({super.key});

  @override
  State<NotificationsCenterScreen> createState() =>
      _NotificationsCenterScreenState();
}

class _NotificationsCenterScreenState extends State<NotificationsCenterScreen> {
  late final Stream<List<AppNotification>> _notificationsStream;
  late final String _userId;
  late final NotificationRepository _repository;

  @override
  void initState() {
    super.initState();
    _userId = context.read<AuthProvider>().currentUser?.uid ?? '';
    _repository = context.read<NotificationRepository?>() ?? NotificationRepository();
    _notificationsStream = _repository.getUserNotifications(_userId);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final isCurrent = _userId.isNotEmpty &&
        context.watch<AuthProvider>().currentUser?.id == _userId;
    final stackedActions = MediaQuery.sizeOf(context).width < 370 &&
        MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final markAll = TextButton(
      onPressed: !isCurrent ? null : () {
        if (context.read<AuthProvider>().currentUser?.id == _userId) {
          _repository.markAllAsRead(_userId);
        }
      },
      child: Text(
        labels.markAll,
        style: const TextStyle(color: VSPColors.accent, fontSize: VspTypeSize.bodySmall),
      ),
    );
    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.background,
        elevation: 0,
        leading: const VSPBackButton(),
        centerTitle: true,
        title: Text(
          labels.notifications,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        actions: stackedActions ? null : [markAll, const SizedBox(width: VSPSpacing.sm)],
        bottom: stackedActions
            ? PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: VSPSpacing.sm),
                  child: Align(alignment: AlignmentDirectional.centerEnd, child: markAll),
                ),
              )
            : null,
      ),
      body: !isCurrent ? const SizedBox.shrink() : StreamBuilder<List<AppNotification>>(
        stream: _notificationsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            final isArabic =
                Localizations.localeOf(context).languageCode == 'ar';
            return VSPStateView(
              state: VSPUiState.loading,
              title: isArabic
                  ? 'جاري تحميل الإشعارات'
                  : 'Loading notifications',
              message: isArabic
                  ? 'بنجهّز آخر التنبيهات والإجراءات المطلوبة.'
                  : 'Refreshing your latest alerts and required actions.',
            );
          }

          final notifications = [...?snapshot.data]..sort((left, right) {
            final rank = NotificationUiHelper.inboxPriority(left)
                .compareTo(NotificationUiHelper.inboxPriority(right));
            if (rank != 0) return rank;
            final recency = right.createdAt.compareTo(left.createdAt);
            return recency == 0 ? left.id.compareTo(right.id) : recency;
          });

          if (notifications.isEmpty) {
            final auth = Provider.of<AuthProvider>(context, listen: false);
            final isArabic =
                Localizations.localeOf(context).languageCode == 'ar';
            return VSPEmptyState(
              icon: Iconsax.notification_copy,
              title: AppLocalizations.of(context)!.noNotificationsTitle,
              buttonText: auth.isOwner
                  ? (isArabic ? 'العودة للوحة التحكم' : 'Back to Dashboard')
                  : AppLocalizations.of(context)!.backToDashboard,
              onButtonPressed: () => Navigator.pop(context),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.fromLTRB(
              VSPSpacing.md,
              VSPSpacing.md,
              VSPSpacing.md,
              MediaQuery.of(context).padding.bottom + 24,
            ),
            physics: const BouncingScrollPhysics(),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 0),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return VSPFadeInItem(
                index: index,
                child: Dismissible(
                  key: ValueKey(notification.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsetsDirectional.only(end: 20),
                    margin: const EdgeInsets.only(bottom: VSPSpacing.sm),
                    decoration: BoxDecoration(
                      color: VSPColors.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(VSPRadius.lg),
                    ),
                    child: const Icon(
                      Iconsax.trash_copy,
                      color: VSPColors.error,
                      size: 24,
                    ),
                  ),
                  onDismissed: (_) {
                    if (context.read<AuthProvider>().currentUser?.id != _userId) return;
                    final deletedItem = notification;
                    final isArabic =
                        Localizations.localeOf(context).languageCode == 'ar';
                    _repository.deleteNotification(
                      _userId,
                      deletedItem.id,
                    );
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isArabic ? 'تم حذف الإشعار' : 'Notification deleted',
                          style: const TextStyle(color: Colors.white),
                        ),
                        backgroundColor: VSPColors.surface,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(VSPRadius.md),
                        ),
                        action: SnackBarAction(
                          label: isArabic ? 'تراجع' : 'Undo',
                          textColor: VSPColors.accent,
                          onPressed: () {
                            if (!mounted ||
                                this.context.read<AuthProvider>().currentUser?.id != _userId) {
                              return;
                            }
                            _repository.sendNotification(
                              _userId,
                              deletedItem,
                            );
                          },
                        ),
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  },
                  child: _NotificationCard(
                    notification: notification,
                    userId: _userId,
                    repository: _repository,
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

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final String userId;
  final NotificationRepository repository;

  const _NotificationCard({required this.notification, required this.userId, required this.repository});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return InkWell(
      onTap: () => _onNotificationTap(context),
      borderRadius: BorderRadius.circular(VSPRadius.lg),
      child: Container(
        margin: const EdgeInsets.only(bottom: VSPSpacing.sm),
        padding: const EdgeInsets.all(VSPSpacing.md),
        decoration: BoxDecoration(
          color: notification.isRead
              ? VSPColors.surface.withValues(alpha: 0.5)
              : VSPColors.surfaceAlt,
          borderRadius: BorderRadius.circular(VSPRadius.lg),
          border: Border.all(color: VSPColors.divider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(VspSpace.compact),
              decoration: const BoxDecoration(
                color: VSPColors.iconBadgeBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getIcon(notification.type),
                color: _getIconColor(notification.type),
                size: 20,
              ),
            ),
            const SizedBox(width: VSPSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: VSPSpacing.sm,
                    runSpacing: VSPSpacing.xs,
                    children: [
                      if (!notification.isRead)
                        const Icon(Icons.circle, size: 8, color: VSPColors.info),
                      Text(
                        _localizeText(context, notification.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: VSPColors.textPrimary,
                          fontWeight: notification.isRead
                              ? FontWeight.w600
                              : FontWeight.bold,
                        ),
                      ),
                      Text(
                        _formatTime(context, notification.createdAt),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: VSPColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: VSPSpacing.xs),
                  Text(
                    _localizeText(context, notification.body),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: notification.isRead
                          ? VSPColors.textSecondary
                          : VSPColors.textPrimary,
                      height: 1.4,
                    ),
                  ),

                  // Secure interactive action for challenges
                  if ((notification.type == 'challenge' ||
                          notification.type == 'challenge_confirmed') &&
                      notification.bookingId != null) ...[
                    const SizedBox(height: VSPSpacing.md),
                    VSPAnimatedButton(
                      text: isArabic
                          ? 'عرض تفاصيل التحدي'
                          : 'View Challenge Details',
                      height: 44,
                      onPressed: () => _onNotificationTap(context),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onNotificationTap(BuildContext context) {
    if (userId.isEmpty || context.read<AuthProvider>().currentUser?.id != userId) return;
    if (!notification.isRead) {
      repository.markNotificationAsRead(userId, notification.id);
    }

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final type = notification.type.toLowerCase();
    final bookingId = notification.bookingId;
    final metadata = notification.metadata ?? {};

    if (type != 'subscription' && bookingId != null && bookingId.isNotEmpty) {
      if (type == 'chat') {
        NotificationUiHelper.navigateToChat(context, bookingId);
        return;
      }
      NotificationUiHelper.navigateToBooking(
        context,
        bookingId,
        isRescheduleRequest: NotificationUiHelper.isRescheduleRequest(type),
      );
      return;
    }

    if (type == 'payout' ||
        type == 'debt_warning' ||
        type == 'debt_grace' ||
        type == 'account_blocked') {
      NotificationUiHelper.navigateToOwnerLedger(context);
      return;
    }

    // Historical 'subscription' notifications fall through safely to the informational dialog.
    final tournamentId =
        (metadata['tournament_id'] ?? metadata['championship_id'])?.toString();
    if (type != 'subscription' && tournamentId != null && tournamentId.isNotEmpty) {
      NotificationUiHelper.navigateToChampionship(context, tournamentId);
      return;
    }

    // Default announcement dialog for system / informational notifications
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Row(
          children: [
            Icon(
              _getIcon(notification.type),
              color: _getIconColor(notification.type),
              size: 22,
            ),
            const SizedBox(width: VSPSpacing.sm),
            Expanded(
              child: Text(
                _localizeText(context, notification.title),
              ),
            ),
          ],
        ),
        content: Text(
          _localizeText(context, notification.body),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              isArabic ? 'حسناً' : 'OK',
              style: const TextStyle(color: VSPColors.accent),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type.toLowerCase()) {
      case 'system':
      case 'announcement':
        return Iconsax.shield_tick_copy;
      case 'subscription':
        return Iconsax.crown_copy;
      case 'refund':
      case 'tournament_refund':
      case 'tournament_refund_manual':
      case 'payout':
        return Iconsax.wallet_3_copy;
      case 'challenge':
      case 'result_confirmation':
        return Iconsax.cup_copy;
      case 'booking_confirmed':
        return Iconsax.tick_circle_copy;
      case 'booking_new':
        return Iconsax.calendar_1_copy;
      case 'booking_cancelled':
        return Iconsax.close_circle_copy;
      case 'debt_warning':
        return Iconsax.warning_2_copy;
      case 'debt_grace':
        return Iconsax.clock_copy;
      case 'account_blocked':
        return Iconsax.close_circle_copy;
      case 'player_blocked':
        return Iconsax.user_remove_copy;
      case 'stadium_approved':
        return Iconsax.verify_copy;
      case 'public_match_joined':
        return Iconsax.user_add_copy;
      case 'match_full':
        return Iconsax.people_copy;
      case 'chat':
        return Iconsax.messages_3_copy;
      case 'info':
      default:
        return Iconsax.info_circle_copy;
    }
  }

  Color _getIconColor(String type) {
    switch (type.toLowerCase()) {
      case 'system':
      case 'announcement':
        return VSPColors.warning; // Amber / Gold for system alerts
      case 'subscription':
        return VSPColors.proAccent;
      case 'refund':
      case 'tournament_refund':
      case 'tournament_refund_manual':
        return VSPColors.success;
      case 'payout':
        return VSPColors.accent;
      case 'challenge':
      case 'booking_confirmed':
      case 'stadium_approved':
      case 'public_match_joined':
      case 'match_full':
      case 'result_confirmation':
        return VSPColors.accent;
      case 'booking_cancelled':
      case 'debt_warning':
      case 'debt_grace':
      case 'account_blocked':
      case 'player_blocked':
        return VSPColors.error;
      case 'chat':
        return VSPColors.info;
      case 'booking_new':
        return VSPColors.success;
      case 'info':
      default:
        return VSPColors.info;
    }
  }

  String _formatTime(BuildContext context, DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    if (diff.inMinutes < 60) {
      return AppLocalizations.of(context)!.minutesAgo(diff.inMinutes);
    }
    if (diff.inHours < 24) {
      return AppLocalizations.of(context)!.hoursAgo(diff.inHours);
    }
    return AppDateFormatter.formatDayMonth(dt, isArabic ? 'ar' : 'en');
  }

  String _localizeText(BuildContext context, String text) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (isArabic) return text;

    String result = text;
    final Map<String, String> replacements = {
      'يناير': 'Jan',
      'فبراير': 'Feb',
      'مارس': 'Mar',
      'أبريل': 'Apr',
      'مايو': 'May',
      'يونيو': 'Jun',
      'يوليو': 'Jul',
      'أغسطس': 'Aug',
      'سبتمبر': 'Sep',
      'أكتوبر': 'Oct',
      'نوفمبر': 'Nov',
      'ديسمبر': 'Dec',
      ' م': ' PM',
      ' ص': ' AM',
      'مـ': 'PM',
      'صـ': 'AM',
    };

    replacements.forEach((ar, en) {
      result = result.replaceAll(ar, en);
    });

    return result;
  }
}
