import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/ui/tokens/vsp_design_tokens.dart';

/// Clean, athletic team crest / monogram widget for leaderboard, cards, and headers.
/// Automatically strips leading `[DEMO]` or bracket prefixes when computing the monogram letter.
class VspTeamMonogram extends StatelessWidget {
  final String teamName;
  final String? logoUrl;
  final double size;
  final Color accentColor;
  final double borderWidth;

  const VspTeamMonogram({
    super.key,
    required this.teamName,
    this.logoUrl,
    this.size = 44,
    this.accentColor = VSPDSSemanticColors.border,
    this.borderWidth = 1.5,
  });

  static String extractInitial(String rawName) {
    final withoutDemo = rawName.trimLeft().replaceAll(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
    final cleaned = withoutDemo.replaceAll(RegExp(r'^[^a-zA-Z\u0600-\u06FF0-9]+'), '');
    if (cleaned.isEmpty) return 'V';
    return cleaned.substring(0, 1).toUpperCase();
  }

  /// Uses a second team-name initial when available to distinguish similar teams.
  static String extractMonogram(String rawName) {
    final name = rawName.trimLeft().replaceAll(RegExp(r'^\[[^\]]*\]\s*'), '').trim();
    final words = name.split(RegExp(r'\s+')).where(
      (word) => RegExp(r'[a-zA-Z\u0600-\u06FF0-9]').hasMatch(word),
    ).toList();
    if (words.length < 2) return extractInitial(name);
    return '${extractInitial(words.first)}${extractInitial(words[1])}';
  }

  static String initialsOf(String teamName) => extractMonogram(teamName);

  @override
  Widget build(BuildContext context) {
    final cleanLogo = (logoUrl ?? '').trim();
    final uri = Uri.tryParse(cleanLogo);
    final hasValidLogo = uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
    final letter = extractMonogram(teamName);

    Widget fallback() => Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(accentColor.withValues(alpha: 0.18), VSPDSSemanticColors.surfaceElevated),
            VSPDSSemanticColors.background,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: accentColor == VSPDSSemanticColors.border
              ? VSPDSColors.zinc100
              : accentColor,
          fontWeight: FontWeight.w900,
          fontSize: size * (letter.length > 1 ? 0.31 : 0.40),
          height: 1.0,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: VSPDSSemanticColors.surfaceElevated,
        border: Border.all(
          color: accentColor.withValues(alpha: accentColor == VSPDSSemanticColors.border ? 0.6 : 0.85),
          width: borderWidth,
        ),
      ),
      child: ClipOval(
        child: hasValidLogo
            ? CachedNetworkImage(
                imageUrl: cleanLogo,
                fit: BoxFit.cover,
                memCacheWidth: (size * 2.5).round(),
                memCacheHeight: (size * 2.5).round(),
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              )
            : fallback(),
      ),
    );
  }
}
