import 'package:flutter/material.dart';
import '../../core/ui/tokens/vsp_tokens.dart';

class VspCompactSection extends StatelessWidget {
  final Widget title;
  final Widget? subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;
  const VspCompactSection({super.key, required this.title, this.subtitle, required this.children, this.initiallyExpanded = false});
  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(VSPRadius.md));
    return Material(
      color: VSPColors.surface, shape: shape, clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: VSPSpacing.lg, vertical: VSPSpacing.xs),
        childrenPadding: const EdgeInsets.fromLTRB(VSPSpacing.md, 0, VSPSpacing.md, VSPSpacing.md),
        shape: shape, collapsedShape: shape,
        iconColor: VSPColors.textSecondary, collapsedIconColor: VSPColors.textSecondary,
        textColor: VSPColors.textPrimary, collapsedTextColor: VSPColors.textPrimary,
        title: DefaultTextStyle.merge(style: Theme.of(context).textTheme.titleSmall, child: title),
        subtitle: subtitle, expandedCrossAxisAlignment: CrossAxisAlignment.stretch, children: children,
      ),
    );
  }
}
