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
  boots('boots', 'Boots', 'الحذاء', ['Black', 'White', 'Red'], ['أسود', 'أبيض', 'أحمر']),
  accessory('accessory', 'Accessories', 'الإكسسوارات', ['None', 'Headband', 'Wrist tape'], ['بدون', 'عصابة رأس', 'رباط معصم']);

  const _Part(this.wireName, this.en, this.ar, this.enOptions, this.arOptions);
  final String wireName, en, ar;
  final List<String> enOptions, arOptions;
}

Map<String, int> normalizePlayerCharacterParts(Map<String, int> parts) =>
    Map<String, int>.unmodifiable({
      for (final part in _Part.values)
        part.wireName: switch (parts[part.wireName]) {
          final int value when value >= 0 && value <= 2 => value,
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
  });
  static const canvasKey = ValueKey('staging-character-canvas');
  final Map<String, int> initialParts;
  final int? teamKit;
  final bool goalkeeper;
  final String firstName;
  final int? number;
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
  bool? _saveSucceeded;

  @override
  void initState() {
    super.initState();
    _parts = _saved = normalizePlayerCharacterParts(widget.initialParts);
    if (widget.teamKit != null) _part = _Part.body;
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
            Text(ar ? 'شخصيتي' : 'My character',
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
                height: 232,
                child: Semantics(
                  image: true,
                  label: ar ? 'شخصية لاعب ثلاثية الأبعاد' : '3D player character',
                  child: RepaintBoundary(
                    child: CustomPaint(painter: PlayerCharacterPainter(_yaw, _parts,
                      teamKit: widget.teamKit, goalkeeper: widget.goalkeeper,
                      firstName: widget.firstName, number: widget.number, textDirection: Directionality.of(context))),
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
                    key: ValueKey('character-part-${part.wireName}'),
                    label: Text(ar ? part.ar : part.en),
                    selected: _part == part,
                    onSelected: (_) => setState(() => _part = part),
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
                    key: ValueKey('character-option-${_part.wireName}-$i'),
                    label: Text(options[i]),
                    selected: _parts[_part.wireName] == i,
                    onSelected: _saving ? null : (_) => _select(i),
                  ),
              ],
            ),
            if (widget.onSave != null) ...[
              const SizedBox(height: VSPSpacing.md),
              FilledButton.icon(
                key: const ValueKey('character-save'),
                onPressed: _saving || !dirty ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_saving
                    ? (ar ? 'جاري الحفظ…' : 'Saving…')
                    : (ar ? 'احفظ شخصيتي' : 'Save my character')),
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

typedef _Point = ({double x, double y, double z});
typedef _Face = ({List<Offset> points, double depth, Color paint});

/// Projects modular 3D ellipsoid meshes through a perspective camera.
class PlayerCharacterPainter extends CustomPainter {
  PlayerCharacterPainter(this.yaw, Map<String, int> parts, {
    this.detail = 1.0,
    this.teamKit,
    this.goalkeeper = false,
    this.firstName = '',
    this.number,
    this.textDirection = TextDirection.ltr,
  })
      : parts = normalizePlayerCharacterParts(parts);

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
    final boot = const [Color(0xff303743), Color(0xffedf0f0), Color(0xffbc392f)][choice('boots')];
    const eye = Color(0xffe9eff5);
    final accessory = choice('accessory');

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ground = screen((x: 0, y: 0.05, z: 0));
    canvas.drawOval(Rect.fromCenter(center: ground, width: scale * 1.6,
        height: scale * 0.23), Paint()..color = const Color(0x66000000));

    for (final side in [-1.0, 1.0]) {
      solid(side * 0.23 * bodyWidth, 0.12, 0.15, 0.19, 0.12, 0.30, boot);
      solid(side * 0.23 * bodyWidth, 0.40, 0, 0.125, 0.30, 0.13, socks);
      solid(side * 0.23 * bodyWidth, 0.75, 0, 0.14, 0.22, 0.14, skin);
      solid(side * 0.22 * bodyWidth, 0.99, 0, 0.21, 0.25, 0.23, shorts);
      solid(side * 0.61 * bodyWidth, 1.80, 0, 0.18, 0.24, 0.19, kit);
      solid(side * 0.70 * bodyWidth, 1.47, 0.035, 0.12, 0.25, 0.13, goalkeeper ? kit : skin);
      solid(side * 0.72 * bodyWidth, 1.19, 0.065, goalkeeper ? .15 : .13, 0.15, 0.14,
          goalkeeper ? const Color(0xffe4f4ed) : skin);
      if (accessory == 2) {
        solid(side * .72 * bodyWidth, 1.28, .05, .14, .055, .15, eye);
      }
    }
    solid(0, 1.12, 0, 0.43 * bodyWidth, 0.23, 0.25, shorts);
    solid(0, 1.65, 0, 0.53 * bodyWidth, 0.55, 0.28, kit, lat: 7, lon: 14);
    solid(0.21, 1.82, 0.255, 0.08, 0.09, 0.03, eye);
    solid(0, 2.13, 0, 0.17, 0.20, 0.17, skin);
    solid(0, 2.71, 0, .53 * headWidth, .59 * headHeight, .46, skin, lat: 9, lon: 16);
    final hairTop = 2.71 + .39 * headHeight;
    final hairStyle = choice('hair');
    solid(0, hairTop, -.11, .51 * headWidth, hairStyle == 0 ? .28 : .20, .40, hair, lat: 7, lon: 14);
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
    if (accessory == 1) {
      solid(0, hairTop - .02, .052, .49 * headWidth, .071, .388, kit, lat: 5, lon: 14);
    }
    for (final side in [-1.0, 1.0]) {
      solid(side * 0.48 * headWidth, 2.71, 0.01, 0.12, 0.17, 0.12, skin);
      solid(side * 0.18 * headWidth, 2.78, 0.414, 0.091, 0.071, 0.046, eye);
      solid(side * 0.18 * headWidth, 2.78, 0.455, 0.040, 0.051, 0.026, hair);
    }
    solid(0, 2.66, 0.45, 0.095, 0.14, 0.09, skin);
    solid(0, 2.53, 0.412, 0.122, 0.031, 0.037, const Color(0xff8c4d42));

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
      oldDelegate.yaw != yaw ||
      oldDelegate.detail != detail ||
      oldDelegate.teamKit != teamKit ||
      oldDelegate.goalkeeper != goalkeeper ||
      oldDelegate.number != number ||
      oldDelegate.firstName != firstName ||
      oldDelegate.textDirection != textDirection ||
      !mapEquals(oldDelegate.parts, parts);
}
