import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/ui/tokens/vsp_tokens.dart';

/// Team crest shown while its artwork is absent, loading, or unavailable.
class VspTeamMonogram extends StatelessWidget {
  final String teamName;
  final String logoUrl;
  final double size;

  const VspTeamMonogram({
    super.key,
    required this.teamName,
    required this.logoUrl,
    this.size = 52,
  });

  static String initialsOf(String teamName) {
    final letters = RegExp(r'[a-zA-Z\u0621-\u063a\u0641-\u064a0-9]');
    final name = teamName.replaceFirst(RegExp(r'^\s*\[[^\]]*\]'), '');
    final initials = name
        .split(RegExp(r'\s+'))
        .map((word) => letters.firstMatch(word)?.group(0))
        .whereType<String>()
        .take(2)
        .join()
        .toUpperCase();
    return initials.isEmpty ? 'V' : initials;
  }

  @override
  Widget build(BuildContext context) {
    final url = logoUrl.trim();
    final uri = Uri.tryParse(url);
    final hasImage =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    final initials = initialsOf(teamName);
    final fallback = Center(
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initials,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: VSPColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: VSPColors.surfaceAlt,
        border: Border.all(color: VSPColors.divider),
      ),
      child: ClipOval(
        child: hasImage
            ? CachedNetworkImage(
                imageUrl: url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              )
            : fallback,
      ),
    );
  }
}
