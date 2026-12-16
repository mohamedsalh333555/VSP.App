import 'package:flutter/material.dart';
import '../../../../core/ui/components/vsp_button.dart';
import '../../../../core/ui/tokens/vsp_avatar_art_colors.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

/// Reveals a deterministic wardrobe unlock.
Future<bool?> showStagingMatchReward(
  BuildContext context, {
  required int round,
  bool confirmedMatch = false,
  bool offerBeforeReveal = false,
}) async {
  if (confirmedMatch && offerBeforeReveal) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(ar ? 'مكافأة الماتش جاهزة' : 'Your match reward is ready'),
        content: Text(ar
            ? 'مكافأتك محفوظة في الدولاب. افتحها دلوقتي أو ارجع لها بعدين.'
            : 'Your reward is saved in your wardrobe. Open it now or come back later.'),
        actions: [
          TextButton(
            key: const ValueKey('staging-reward-later'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(ar ? 'شوفها لاحقًا' : 'See it later'),
          ),
          VSPPrimaryButton(
            key: const ValueKey('staging-reward-open'),
            width: VSPSpacing.lg * 5,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            text: ar ? 'افتح المكافأة' : 'Open reward',
          ),
        ],
      ),
    );
    if (!context.mounted || open != true) return false;
  }
  return showDialog<bool>(
    context: context,
    builder: (_) => StagingMatchReward(round: round, confirmedMatch: confirmedMatch),
  );
}

class StagingMatchReward extends StatelessWidget {
  const StagingMatchReward({super.key, required this.round, this.confirmedMatch = false});

  final bool confirmedMatch;

  final int round;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (round == 1 || round == 3)
          SizedBox(width: 120, height: 76, child: CustomPaint(
            painter: _RewardBootPainter(round == 3 ? VSPColors.accent : VSPAvatarArtColors.rewardBoot),
          ))
        else
          const Icon(Icons.sports_rounded, size: 64, color: VSPColors.accent),
        const SizedBox(height: VSPSpacing.md),
        Text(switch (round) {
          1 => ar ? 'أحمر للحذاء' : 'Red boots color',
          2 => ar ? 'إكسسوارين جداد' : 'Two new accessories',
          3 => ar ? 'حذاء سبرنت أخضر' : 'Lime Sprint boots',
          _ => ar ? 'طقم الرباط والعصابة' : 'Match Set',
        }, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: VSPSpacing.xs),
        Text(switch (round) {
          1 => ar ? (confirmedMatch ? 'اتضاف لدولابك' : 'اتضاف لدولابك التجريبي')
              : (confirmedMatch ? 'Added to your wardrobe' : 'Added to your demo wardrobe'),
          2 => ar ? 'عصابة رأس ورباط معصم' : 'Headband and wrist tape',
          3 => ar ? 'موديل سبرنت باللون الأخضر' : 'The lime Sprint style',
          _ => ar ? 'البس العصابة والرباط مع بعض' : 'Wear the headband and wrist tape together',
        }, textAlign: TextAlign.center),
      ],
    );
    return AlertDialog(
      scrollable: true,
      title: Text(ar ? (confirmedMatch ? 'مكافأة الماتش' : 'مكافأة الماتش التجريبية')
          : (confirmedMatch ? 'Match reward' : 'Demo match reward')),
      content: TweenAnimationBuilder<double>(
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 850),
        tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(child: Opacity(
              opacity: (1 - value * 2).clamp(0.0, 1.0).toDouble(),
              child: const Icon(Icons.inventory_2_outlined, color: VSPColors.accent, size: 84),
            )),
            Opacity(
              opacity: ((value - .25) / .75).clamp(0.0, 1.0).toDouble(),
              child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child),
            ),
          ],
        ),
        child: content,
      ),
      actions: [
        VSPPrimaryButton(
          key: const ValueKey('staging-reward-wardrobe'),
          width: VSPSpacing.lg * 4,
          onPressed: () => Navigator.of(context).pop(true),
          text: confirmedMatch ? (ar ? 'الدولاب' : 'Wardrobe') : (ar ? 'موافق' : 'OK'),
        ),
      ],
    );
  }
}

class StagingDemoMatchResult extends StatefulWidget {
  const StagingDemoMatchResult({super.key, this.round = 1});

  final int round;

  @override
  State<StagingDemoMatchResult> createState() => _StagingDemoMatchResultState();
}

class _StagingDemoMatchResultState extends State<StagingDemoMatchResult> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  Future<void> _reveal() async {
    if (!mounted) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final next = await showStagingMatchReward(context, round: widget.round);
    if (next == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(title: Text(ar ? 'نتيجة مباراة تجريبية' : 'Demo match result')),
      body: SafeArea(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ar ? 'مشاركة مؤكدة · بيانات تجريبية' : 'Participation confirmed · demo data'),
            Text('2 – 1', style: Theme.of(context).textTheme.headlineLarge),
          ]),
        ),
      ),
    );
  }
}

class _RewardBootPainter extends CustomPainter {
  const _RewardBootPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .11, size.height * .59)
      ..quadraticBezierTo(size.width * .28, size.height * .58, size.width * .39, size.height * .39)
      ..lineTo(size.width * .58, size.height * .49)
      ..lineTo(size.width * .68, size.height * .19)
      ..lineTo(size.width * .89, size.height * .27)
      ..lineTo(size.width * .95, size.height * .72)
      ..quadraticBezierTo(size.width * .93, size.height * .84, size.width * .79, size.height * .82)
      ..lineTo(size.width * .12, size.height * .82)
      ..quadraticBezierTo(size.width * .02, size.height * .82, size.width * .05, size.height * .71)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    final paint = Paint()..color = VSPColors.accent;
    canvas.drawRRect(RRect.fromLTRBR(size.width * .07, size.height * .76,
      size.width * .94, size.height * .83, const Radius.circular(3)), paint);
    for (final position in [.17, .31, .49, .75, .87]) {
      canvas.drawRRect(RRect.fromLTRBR(size.width * position, size.height * .81,
        size.width * (position + .05), size.height * .91, const Radius.circular(2)), paint);
    }
    paint.color = VSPColors.textPrimary;
    paint.strokeWidth = 2;
    paint.strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(Offset(size.width * (.4 + i * .048), size.height * .52),
        Offset(size.width * (.43 + i * .048), size.height * .61), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RewardBootPainter oldDelegate) => color != oldDelegate.color;
}
