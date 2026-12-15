import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../core/ui/components/vsp_card.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/ui/tokens/vsp_type_size.dart';

/// Card widget representing a single conversation row in the Owner Inbox.
class OwnerChatItemCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String timeStr;
  final String? avatar;
  final bool hasUnread;
  final int unreadCount;
  final VoidCallback onTap;

  const OwnerChatItemCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.timeStr,
    required this.avatar,
    required this.hasUnread,
    required this.unreadCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: VSPSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(VSPRadius.lg),
        child: VSPCard(
          padding: const EdgeInsets.all(VSPSpacing.lg),
          border: hasUnread ? Border.all(color: VSPColors.accent, width: 1.5) : null,
          color: hasUnread ? VSPColors.accent.withValues(alpha: 0.05) : VSPColors.surface,
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: VSPColors.surfaceAlt,
                backgroundImage: avatar != null ? NetworkImage(avatar!) : null,
                child: avatar == null
                    ? const Icon(Iconsax.user_copy, color: VSPColors.accent)
                    : null,
              ),
              const SizedBox(width: VspSpace.inset),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stack = constraints.maxWidth < 180 &&
                            MediaQuery.textScalerOf(context).scale(1) > 1.25;
                        final name = Text(
                          title,
                          maxLines: stack ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                          ),
                        );
                        final time = Text(
                          timeStr,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: VSPColors.textSecondary,
                          ),
                        );
                        if (stack) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [name, const SizedBox(height: VSPSpacing.xs), time],
                          );
                        }
                        return Row(
                          children: [Expanded(child: name), const SizedBox(width: VSPSpacing.sm), time],
                        );
                      },
                    ),
                    const SizedBox(height: VSPSpacing.xs),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VSPColors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasUnread) ...[
                const SizedBox(width: VSPSpacing.md),
                Container(
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: VSPColors.accent,
                    borderRadius: BorderRadius.circular(VSPRadius.full),
                  ),
                  child: Text(
                    unreadCount > 0 ? '$unreadCount' : '',
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: VspTypeSize.micro,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
