import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';

typedef PlayerCharacterSave = Future<void> Function(Map<String, int> parts);

enum _Part {
  body('body', 'Body', 'الجسم', ['Balanced', 'Broad', 'Slim'], ['متوازن', 'عريض', 'نحيف']),
  face('face', 'Face', 'الوجه', ['Round', 'Long', 'Wide'], ['مستدير', 'طويل', 'عريض']),
  hair('hair', 'Hair', 'الشعر', ['Short', 'Curly', 'Mohawk'], ['قصير', 'مجعد', 'موهوك']),
  skin('skin', 'Skin', 'البشرة', ['Warm', 'Light', 'Deep'], ['قمحي', 'فاتح', 'داكن']),
  jersey('jersey', 'Jersey', 'التيشيرت', ['Green', 'Blue', 'Orange'], ['أخضر', 'أزرق', 'برتقالي']),
  shorts('shorts', 'Shorts', 'الشورت', ['Navy', 'Slate', 'White'], ['كحلي', 'رمادي', 'أبيض']),
  socks('socks', 'Socks', 'الجوارب', ['White', 'Black', 'Amber'], ['أبيض', 'أسود', 'كهرماني']),
  boots('boots', 'Boots', 'الحذاء', ['Black', 'White', 'Red', 'Lime Sprint'], ['أسود', 'أبيض', 'أحمر', 'سبرنت أخضر']),
  accessory('accessory', 'Accessories', 'الإكسسوارات', ['None', 'Headband', 'Wrist tape', 'Match Set'], ['بدون', 'عصابة رأس', 'رباط معصم', 'طقم الرباط والعصابة']);

  const _Part(this.wireName, this.en, this.ar, this.enOptions, this.arOptions);
  final String wireName, en, ar;
  final List<String> enOptions, arOptions;
}

Map<String, int> normalizePlayerCharacterParts(Map<String, int> parts) =>
    Map<String, int>.unmodifiable({
      for (final part in _Part.values)
        part.wireName: switch (parts[part.wireName]) {
          final int value when value >= 0 && value < part.enOptions.length => value,
          _ => 0,
        },
    });

class StagingCharacterPreview extends StatefulWidget {
  const StagingCharacterPreview({
    super.key,
    this.initialParts = const {},
    this.onSave,
    this.onChanged,
    this.teamKit,
    this.goalkeeper = false,
    this.firstName = '',
    this.number,
    this.showTitle = true,
    this.showcaseLockedBoot = false,
    this.newBootUnlocked = false,
    this.showNewReward = false,
    this.newAccessoriesUnlocked = false,
    this.focusAccessories = false,
    this.earnedRound = 0,
    this.highlightedRound = 0,
  });
  static const canvasKey = ValueKey('staging-character-canvas');
  final Map<String, int> initialParts;
  final int? teamKit;
  final bool goalkeeper;
  final String firstName;
  final int? number;
  final bool showTitle;
  final bool showcaseLockedBoot;
  final bool newBootUnlocked;
  final bool showNewReward;
  final bool newAccessoriesUnlocked;
  final bool focusAccessories;
  final int earnedRound;
  final int highlightedRound;
  final PlayerCharacterSave? onSave;
  final ValueChanged<Map<String, int>>? onChanged;

  @override
  State<StagingCharacterPreview> createState() => _StagingCharacterPreviewState();
}

class _StagingCharacterPreviewState extends State<StagingCharacterPreview> {
  double _yaw = -0.27;
  _Part _part = _Part.jersey;
  late Map<String, int> _saved;
  late Map<String, int> _parts;
  bool _saving = false;
  Map<String, int>? _lockedPartPreview;

  int _requiredRound(_Part part, int choice) => switch ((part, choice)) {
    (_Part.boots, 2) => 1,
    (_Part.accessory, 1) || (_Part.accessory, 2) => 2,
    (_Part.boots, 3) => 3,
    (_Part.accessory, 3) => 4,
    _ => 0,
  };

  bool _locked(_Part part, int choice) {
    final level = _requiredRound(part, choice);
    final earned = switch (level) {
      1 => widget.newBootUnlocked,
      2 => widget.newAccessoriesUnlocked,
      _ => widget.earnedRound >= level,
    };
    return level != 0 &&
        (level >= 3 || widget.showcaseLockedBoot) &&
        !earned && _saved[part.wireName] != choice;
  }

  bool _highlight(_Part part, int choice) {
    if (!widget.showNewReward) return false;
    final round = widget.highlightedRound > 0
        ? widget.highlightedRound : (widget.focusAccessories ? 2 : 1);
    return _requiredRound(part, choice) == round;
  }
  bool? _saveSucceeded;

  @override
  void initState() {
    super.initState();
    _parts = _saved = normalizePlayerCharacterParts(widget.initialParts);
    if (widget.teamKit != null) {
      _part = widget.focusAccessories ? _Part.accessory : _Part.boots;
    }
  }

  @override
  void didUpdateWidget(covariant StagingCharacterPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (mapEquals(oldWidget.initialParts, widget.initialParts)) return;
    final wasClean = mapEquals(_parts, _saved);
    _saved = normalizePlayerCharacterParts(widget.initialParts);
    if (wasClean) _parts = _saved;
  }

  void _turn(double radians) =>
      setState(() => _yaw = (_yaw + radians) % (math.pi * 2));

  void _select(int choice) {
    if (_locked(_part, choice)) {
      setState(() => _lockedPartPreview = {..._parts, _part.wireName: choice});
      return;
    }
    if (_lockedPartPreview != null) setState(() => _lockedPartPreview = null);
    if (_parts[_part.wireName] == choice) return;
    final next = normalizePlayerCharacterParts({..._parts, _part.wireName: choice});
    setState(() {
      _parts = next;
      _saveSucceeded = null;
    });
    widget.onChanged?.call(next);
  }

  Future<void> _save() async {
    final onSave = widget.onSave;
    if (onSave == null || _saving || mapEquals(_parts, _saved)) return;
    final submitted = _parts;
    setState(() {
      _saving = true;
      _saveSucceeded = null;
    });
    try {
      await onSave(submitted);
      if (mounted) {
        setState(() {
          _saved = submitted;
          _saveSucceeded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _saveSucceeded = false);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final options = ar ? _part.arOptions : _part.enOptions;
    final dirty = !mapEquals(_parts, _saved);
    return Card(
      color: VSPColors.surface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(VSPSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showTitle) Text(ar ? 'شخصيتي' : 'My character',
                style: Theme.of(context).textTheme.titleMedium),
            if (widget.showNewReward)
              Text(ar ? 'جديد من مكافأة الماتش' : 'New from the match reward',
                  style: Theme.of(context).textTheme.titleMedium),
            if (widget.number != null)
              Text(ar ? 'الاسم والرقم في المعاينة أمثلة تجريبية.'
                  : 'Name and number are demo examples.'),
            if (widget.onSave == null)
              Text(ar ? 'معاينة تجريبية، من غير حفظ' : 'Demo preview, not saved',
                  style: Theme.of(context).textTheme.bodySmall),
            GestureDetector(
              key: StagingCharacterPreview.canvasKey,
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (details) => _turn(details.delta.dx * 0.017),
              child: SizedBox(
                width: double.infinity,
                height: 302,
                child: Semantics(
                  image: true,
                  label: ar ? 'شخصية لاعب ثلاثية الأبعاد' : '3D player character',
                  child: RepaintBoundary(
                    child: SquadArt(builder: (art) => CustomPaint(painter: PlayerCharacterPainter(_yaw, _lockedPartPreview ?? _parts, art: art,
                      teamKit: widget.teamKit, goalkeeper: widget.goalkeeper,
                      firstName: widget.firstName, number: widget.number, textDirection: Directionality.of(context)))),
                  ),
                ),
              ),
            ),
            Center(
              child: Wrap(
                children: [
                  IconButton(
                    tooltip: ar ? 'لف يسار' : 'Rotate left',
                    onPressed: () => _turn(-math.pi / 4),
                    icon: const Icon(Icons.rotate_left),
                  ),
                  IconButton(
                    tooltip: ar ? 'لف يمين' : 'Rotate right',
                    onPressed: () => _turn(math.pi / 4),
                    icon: const Icon(Icons.rotate_right),
                  ),
                ],
              ),
            ),
            Text(ar ? 'اختار جزء للتخصيص' : 'Choose a part to customize',
                style: Theme.of(context).textTheme.labelLarge),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final part in _Part.values)
                  if (widget.teamKit == null || !const [_Part.jersey, _Part.shorts, _Part.socks].contains(part))
                  ChoiceChip(
                    selectedColor: VSPColors.accent,
                    showCheckmark: false,
                    key: ValueKey('character-part-${part.wireName}'),
                    label: Text(ar ? part.ar : part.en, style: TextStyle(color: _part == part ? VSPColors.background : VSPColors.textPrimary)),
                    selected: _part == part,
                    onSelected: (_) => setState(() {
                      _part = part;
                      _lockedPartPreview = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: VSPSpacing.md),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (var i = 0; i < options.length; i++)
                  ChoiceChip(
                    selectedColor: VSPColors.accent,
                    showCheckmark: false,
                    key: ValueKey('character-option-${_part.wireName}-$i'),
                    label: Column(mainAxisSize: MainAxisSize.min, children: [
                      if (_part == _Part.hair || _part == _Part.face || _part == _Part.skin)
                        SizedBox(width: 51, height: 58, child: ClipRect(child: OverflowBox(
                          alignment: Alignment.topCenter, maxWidth: 90, maxHeight: 174,
                          child: SizedBox(width: 90,height: 174,child: SquadArt(builder: (art) =>
                            CustomPaint(painter: PlayerCharacterPainter(0,
                              {..._parts, _part.wireName: i},art: art))))))),
                      if (_part == _Part.boots)
                        CircleAvatar(
                          key: ValueKey('boot-color-$i'),
                          radius: 14,
                          backgroundColor: const [Colors.black, Colors.white, Color(0xffe85a4f), VSPColors.accent][i],
                          child: _parts[_part.wireName] == i
                              ? Icon(Icons.check, size: 16, color: i == 1 ? Colors.black : Colors.white)
                              : null,
                        ),
                      if (_locked(_part, i))
                        Text(ar ? 'مقفول · معاينة' : 'Locked · preview'),
                      if (_highlight(_part, i))
                        Text(ar ? 'جديد' : 'New'),
                      Text(options[i], style: TextStyle(color: _parts[_part.wireName] == i
                          ? VSPColors.background : VSPColors.textPrimary)),
                    ]),
                    selected: _parts[_part.wireName] == i,
                    onSelected: _saving ? null : (_) => _select(i),
                  ),
              ],
            ),
            if (_lockedPartPreview != null)
              Text(ar ? 'المعاينة مش هتغيّر اللي لابسه.' : 'Preview does not change what you are wearing.'),
            if (widget.onSave != null) ...[
              const SizedBox(height: VSPSpacing.md),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                key: const ValueKey('character-save'),
                onPressed: _saving || !dirty || _lockedPartPreview != null ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving
                    ? (ar ? 'جاري الحفظ…' : 'Saving…')
                    : (ar ? 'احفظ شخصيتي' : 'Save my character'))),
              ),
              if (_saveSucceeded != null)
                Semantics(
                  liveRegion: true,
                  child: Text(_saveSucceeded!
                      ? (ar ? 'تم حفظ الشخصية' : 'Character saved')
                      : (ar ? 'الحفظ ما تمّش. جرّب تاني.' : 'Could not save. Try again.')),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class SquadArt extends StatefulWidget {
  const SquadArt({super.key, required this.builder});
  final Widget Function(ui.Image?) builder;
  @override
  State<SquadArt> createState() => _SquadArtState();
}

class _SquadArtState extends State<SquadArt> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final ImageStreamListener _listener = ImageStreamListener((info, sync) {
    final previous = _info;
    if (sync) {
      _info = info;
    } else {
      setState(() => _info = info);
    }
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }, onError: (Object error, StackTrace? stack) {
    debugPrint('Squad art unavailable: $error');
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = const AssetImage('assets/images/vsp_squad.png')
        .resolve(createLocalImageConfiguration(context));
    if (next.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = next..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_info?.image);
}

typedef _Point = ({double x, double y, double z});
typedef _Face = ({List<Offset> points, double depth, Color paint});

/// Projects modular 3D ellipsoid meshes through a perspective camera.
class PlayerCharacterPainter extends CustomPainter {
  PlayerCharacterPainter(this.yaw, Map<String, int> parts, {
    this.art,
    this.detail = 1.0,
    this.teamKit,
    this.goalkeeper = false,
    this.firstName = '',
    this.number,
    this.textDirection = TextDirection.ltr,
  })
      : parts = normalizePlayerCharacterParts(parts);

  final ui.Image? art;
  final double yaw;
  final Map<String, int> parts;
  final double detail;
  final int? teamKit;
  final bool goalkeeper;
  final String firstName;
  final int? number;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final faces = <_Face>[];
    final cs = math.cos(yaw);
    final sn = math.sin(yaw);
    final scale = math.min(size.height * 0.235, size.width * 0.41);
    _Point rotate(double x, double y, double z) =>
        (x: x * cs + z * sn, y: y, z: z * cs - x * sn);
    Offset screen(_Point p) {
      final zoom = 6.0 / (6.0 - p.z);
      return Offset(size.width / 2 + p.x * scale * zoom,
          size.height / 2 + (1.75 - p.y) * scale * zoom);
    }

    void solid(double x, double y, double z, double rx, double ry, double rz,
        Color color, {int lat = 5, int lon = 10}) {
      _Point point(double a, double b) => rotate(
          x + rx * math.cos(a) * math.cos(b),
          y + ry * math.sin(a),
          z + rz * math.cos(a) * math.sin(b));
      final rows = math.max(3, (lat * detail).round());
      final columns = math.max(6, (lon * detail).round());
      for (var row = 0; row < rows; row++) {
        final a0 = -math.pi / 2 + math.pi * row / rows;
        final a1 = a0 + math.pi / rows;
        for (var col = 0; col < columns; col++) {
          final b0 = 2 * math.pi * col / columns;
          final b1 = b0 + 2 * math.pi / columns;
          final a = (a0 + a1) / 2;
          final b = (b0 + b1) / 2;
          final nx = math.cos(a) * math.cos(b) / rx;
          final ny = math.sin(a) / ry;
          final nz = math.cos(a) * math.sin(b) / rz;
          final length = math.sqrt(nx * nx + ny * ny + nz * nz);
          final normal = rotate(nx / length, ny / length, nz / length);
          final center = point(a, b);
          if (normal.x * -center.x + normal.y * (1.75 - center.y) +
                  normal.z * (6 - center.z) <= 0) {
            continue;
          }
          final light = (normal.y * 0.55 + normal.z * 0.45 - normal.x * 0.41)
              .clamp(-0.7, 0.8).toDouble();
          final lit = Color.lerp(color, light >= 0 ? Colors.white : Colors.black,
              light.abs() * 0.45)!;
          faces.add((
            points: [screen(point(a0, b0)), screen(point(a0, b1)),
              screen(point(a1, b1)), screen(point(a1, b0))],
            depth: center.z,
            paint: lit,
          ));
        }
      }
    }

    // Cross-sections of clothing and limbs. Unlike a stack of balls, each
    // section shares edges with the next one and rotates in the same scene.
    void tailored(
      double x,
      double z,
      List<({double y, double w, double d})> rings,
      Color baseColor,
    ) {
      final slices = math.max(8, (20 * detail).round());
      for (var i = 0; i < rings.length - 1; i++) {
        final bottom = rings[i];
        final top = rings[i + 1];
        for (var j = 0; j < slices; j++) {
          final a = math.pi * 2 * j / slices;
          final b = math.pi * 2 * (j + 1) / slices;
          final m = (a + b) / 2;
          final points = [
            rotate(x + bottom.w * math.cos(a), bottom.y, z + bottom.d * math.sin(a)),
            rotate(x + bottom.w * math.cos(b), bottom.y, z + bottom.d * math.sin(b)),
            rotate(x + top.w * math.cos(b), top.y, z + top.d * math.sin(b)),
            rotate(x + top.w * math.cos(a), top.y, z + top.d * math.sin(a)),
          ];
          final center = rotate(x + (bottom.w + top.w) * .5 * math.cos(m),
              (bottom.y + top.y) * .5, z + (bottom.d + top.d) * .5 * math.sin(m));
          final slope = ((bottom.w + bottom.d) - (top.w + top.d)) /
              (2 * (top.y - bottom.y));
          final n = rotate(math.cos(m), slope.clamp(-1, 1).toDouble(), math.sin(m));
          if (n.x * -center.x + n.y * (1.75 - center.y) + n.z * (6 - center.z) <= 0) {
            continue;
          }
          final light = (.52 * n.y + .57 * n.z - .42 * n.x).clamp(-.7, .85).toDouble();
          faces.add((points: points.map(screen).toList(growable: false),
            depth: center.z,
            paint: Color.lerp(baseColor, light >= 0 ? Colors.white : Colors.black,
              light.abs() * .34)!));
        }
      }
    }

    int choice(String key) => parts[key]!;
    final bodyWidth = [1.0, 1.15, .88][choice('body')];
    final headWidth = [1.0, .91, 1.14][choice('face')];
    final headHeight = [1.0, 1.12, .93][choice('face')];
    final skin = const [Color(0xffbc825c), Color(0xffdfb18d), Color(0xff87543e)][choice('skin')];
    const hair = Color(0xff292022);
    final kit = goalkeeper
        ? const Color(0xff9959d5)
        : const [VSPColors.accent, Color(0xff5ba8ff), Color(0xffe47b42)][teamKit ?? choice('jersey')];
    final shorts = goalkeeper
        ? const Color(0xff232033)
        : const [Color(0xff263245), Color(0xff637181), Color(0xffe7edf3)][teamKit ?? choice('shorts')];
    final socks = goalkeeper
        ? const Color(0xffc3aad9)
        : const [Color(0xffdce5ef), Color(0xff202127), Color(0xffedb640)][teamKit ?? choice('socks')];
    final boot = const [Color(0xff303743), Color(0xffedf0f0), Color(0xffbc392f), VSPColors.accent][choice('boots')];
    const eye = Color(0xffe9eff5);
    final accessory = choice('accessory');

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ground = screen((x: 0, y: 0.05, z: 0));
    canvas.drawOval(Rect.fromCenter(center: ground, width: scale * 1.78,
        height: scale * 0.22), Paint()..color = const Color(0x66000000));

    final fabricEdge = Color.lerp(kit, const Color(0xff16191e), .37)!;
    final socksEdge = Color.lerp(socks, kit, .6)!;
    final sole = choice('boots') == 0 ? const Color(0xff505866) : const Color(0xff282d34);
    const glove = Color(0xffdce6f1);
    const kitMark = Color(0xffd1daea);

    for (final side in [-1.0, 1.0]) {
      final footX = side * .235 * bodyWidth;
      solid(footX, .086, .137, .174, .065, .278, sole, lat: 6, lon: 16);
      final sprint = choice('boots') == 3;
      solid(footX, .17, .143, .173, .117, sprint ? .304 : .273, boot, lat: 8, lon: 18);
      if (sprint) {
        solid(footX, .226, -.015, .135, .091, .141, sole, lat: 6, lon: 12);
      }
      for (var i = 0; i < 3; i++) {
        solid(footX, .247 + .011 * i, .218 + .048 * i, .097, .014, .020,
            choice('boots') == 1 ? sole : kitMark, lat: 4, lon: 8);
      }
      tailored(footX, 0, [
        (y: .20, w: .094, d: .108),
        (y: .40, w: .111, d: .112),
        (y: .62, w: .132, d: .126),
        (y: .67, w: .131, d: .124),
      ], socks);
      tailored(footX, 0, [
        (y: .59, w: .133, d: .127),
        (y: .63, w: .134, d: .127),
      ], socksEdge);
      solid(footX, .77, .01, .133, .190, .136, skin, lat: 7, lon: 13);
      tailored(side * .212 * bodyWidth, 0, [
        (y: .85, w: .151, d: .157),
        (y: .91, w: .164, d: .18),
        (y: 1.10, w: .183, d: .208),
        (y: 1.23, w: .172, d: .181),
      ], shorts);
      tailored(side * .212 * bodyWidth, 0, [
        (y: .857, w: .156, d: .162),
        (y: .884, w: .159, d: .172),
      ], fabricEdge);
      final sleeveX = side * .50 * bodyWidth;
      final armX = side * .602 * bodyWidth;
      solid(sleeveX, 1.855, 0, .19, .228, .176, kit, lat: 7, lon: 13);
      solid(armX, 1.695, .012, .135, .075, .139, fabricEdge, lat: 6, lon: 12);
      solid(armX, 1.557, .015, .111, .206, .115, goalkeeper ? kit : skin, lat: 8, lon: 14);
      solid(side * .633 * bodyWidth, 1.359, .045, .108, .166, .107,
          goalkeeper ? fabricEdge : skin, lat: 8, lon: 14);
      final handX = side * .648 * bodyWidth;
      solid(handX, 1.194, .078, goalkeeper ? .119 : .09, .137, .086,
          goalkeeper ? glove : skin, lat: 8, lon: 14);
      solid(handX - side * .068, 1.231, .129, .049, .087, .054,
          goalkeeper ? glove : skin, lat: 6, lon: 11);
      if (goalkeeper || (accessory == 2 || accessory == 3)) {
        solid(handX, 1.31, .052, .111, .049, .11,
            goalkeeper ? kitMark : eye, lat: 5, lon: 12);
      }
    }
    solid(0, 1.20, -.004, .375 * bodyWidth, .14, .220, shorts, lat: 7, lon: 16);
    tailored(0, 0, [
      (y: 1.19, w: .368 * bodyWidth, d: .218),
      (y: 1.26, w: .373 * bodyWidth, d: .236),
      (y: 1.47, w: .402 * bodyWidth, d: .250),
      (y: 1.76, w: .485 * bodyWidth, d: .278),
      (y: 1.95, w: .459 * bodyWidth, d: .241),
      (y: 2.08, w: .275 * bodyWidth, d: .185),
      (y: 2.10, w: .164 * bodyWidth, d: .133),
    ], kit);
    tailored(0, 0, [
      (y: 2.05, w: .229 * bodyWidth, d: .176),
      (y: 2.10, w: .169 * bodyWidth, d: .140),
      (y: 2.12, w: .163 * bodyWidth, d: .133),
    ], fabricEdge);
    solid(-.193 * bodyWidth, 1.813, .253, .056, .068, .025, fabricEdge, lat: 5, lon: 10);
    solid(-.193 * bodyWidth, 1.816, .276, .032, .043, .012, kitMark, lat: 5, lon: 10);
    solid(0, 2.185, 0, .157, .174, .143, skin, lat: 8, lon: 15);
    solid(0, 2.685, .013, .49 * headWidth, .57 * headHeight, .433, skin, lat: 15, lon: 24);
    solid(0, 2.453, .118, .348 * headWidth, .303 * headHeight, .304, skin, lat: 12, lon: 20);
    final hairTop = 2.685 + .435 * headHeight;
    final hairStyle = choice('hair');
    solid(0, hairTop, -.11, .51 * headWidth, hairStyle == 0 ? .28 : .20, .40, hair, lat: 13, lon: 22);
    if (hairStyle == 1) {
      for (var i = -2; i <= 2; i++) {
        solid(i * .17 * headWidth, hairTop + .18 - i.abs() * .025,
            .08, .145, .145, .15, hair);
      }
    }
    if (hairStyle == 2) {
      for (var i = -1; i <= 1; i++) {
        solid(0, hairTop + .23, i * .18, .16, .20, .16, hair);
      }
    }
    if (accessory == 1 || accessory == 3) {
      solid(0, hairTop - .02, .052, .49 * headWidth, .071, .388, kit, lat: 5, lon: 14);
    }
    final brow = Color.lerp(hair, skin, .20)!;
    const iris = Color(0xff5b382a);
    const pupil = Color(0xff18171b);
    final lip = Color.lerp(skin, const Color(0xff582621), .55)!;
    for (final side in [-1.0, 1.0]) {
      solid(side * .459 * headWidth, 2.63, .008, .095, .131, .100, skin, lat: 8, lon: 13);
      solid(side * .509 * headWidth, 2.63, .057, .040, .075, .039,
          Color.lerp(skin, lip, .37)!, lat: 6, lon: 11);
      solid(side * .166 * headWidth, 2.735, .401, .092, .051, .052, eye, lat: 7, lon: 14);
      solid(side * .164 * headWidth, 2.730, .446, .040, .043, .021, iris, lat: 7, lon: 14);
      solid(side * .163 * headWidth, 2.730, .463, .021, .029, .012, pupil, lat: 7, lon: 12);
      if (detail >= .7) {
        solid(side * .163 * headWidth - .011, 2.746, .473,
            .010, .011, .005, Colors.white, lat: 5, lon: 8);
      }
      solid(side * .172 * headWidth, 2.835, .405, .101, .023, .028, brow, lat: 6, lon: 12);
    }
    solid(0, 2.651, .422, .056, .103, .065, skin, lat: 8, lon: 14);
    solid(0, 2.597, .459, .074, .047, .049, skin, lat: 8, lon: 14);
    solid(0, 2.502, .424, .087, .017, .018, lip, lat: 6, lon: 12);
    solid(0, 2.486, .423, .058, .015, .017,
        Color.lerp(skin, lip, .26)!, lat: 6, lon: 12);

    // Back-to-front depth order keeps limbs and accessories attached when the player turns.
    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final fill = Paint();
    for (final face in faces) {
      final path = Path()..addPolygon(face.points, true);
      canvas.drawPath(path, fill..color = face.paint);
    }
    void mark(String value, _Point anchor, double size, double maxWidth, Color backing) {
      if (value.isEmpty || size < 4) return;
      final painter = TextPainter(
        text: TextSpan(text: value, style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: backing.computeLuminance() > .4 ? Colors.black : Colors.white,
        )),
        textDirection: textDirection,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      final point = screen(rotate(anchor.x, anchor.y, anchor.z));
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.scale(cs.abs(), 1);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      painter.dispose();
    }
    final digits = number?.toString() ?? '';
    if (cs < -.62) {
      mark(firstName.trim().split(RegExp(r'\s+')).first, (x: 0, y: 1.87, z: -.285),
          scale * .16, scale * .92, kit);
      mark(digits, (x: 0, y: 1.58, z: -.288), scale * .28, scale * .55, kit);
    } else if (cs > .68) {
      mark(digits, (x: .22 * bodyWidth, y: 1.00, z: .237),
          scale * .16, scale * .36, shorts);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PlayerCharacterPainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.yaw != yaw ||
      oldDelegate.detail != detail ||
      oldDelegate.teamKit != teamKit ||
      oldDelegate.goalkeeper != goalkeeper ||
      oldDelegate.number != number ||
      oldDelegate.firstName != firstName ||
      oldDelegate.textDirection != textDirection ||
      !mapEquals(oldDelegate.parts, parts);
}
