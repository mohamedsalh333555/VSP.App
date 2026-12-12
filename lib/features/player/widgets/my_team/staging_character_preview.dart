import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/tokens/vsp_tokens.dart';

/// Staging-only personal preview. It never reads or writes profile or roster data.
class StagingCharacterPreview extends StatefulWidget {
  const StagingCharacterPreview({super.key});

  static const canvasKey = ValueKey('staging-character-canvas');

  @override
  State<StagingCharacterPreview> createState() =>
      _StagingCharacterPreviewState();
}

class _StagingCharacterPreviewState extends State<StagingCharacterPreview> {
  static const _kits = [VSPColors.accent, Color(0xff5ba8ff), Color(0xffe47b42)];
  double _yaw = -0.27;
  int _kit = 0;

  void _turn(double radians) =>
      setState(() => _yaw = (_yaw + radians) % (math.pi * 2));

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final colors = ar ? ['أخضر', 'أزرق', 'برتقالي'] : ['Green', 'Blue', 'Orange'];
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
                    child: CustomPaint(painter: _PlayerPainter(_yaw, _kits[_kit])),
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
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
                for (var i = 0; i < _kits.length; i++)
                  ChoiceChip(
                    label: Text(colors[i]),
                    selected: _kit == i,
                    onSelected: (_) => setState(() => _kit = i),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Point = ({double x, double y, double z});
typedef _Face = ({List<Offset> points, double depth, Color paint});

/// Projects modular 3D ellipsoid meshes through a perspective camera.
class _PlayerPainter extends CustomPainter {
  _PlayerPainter(this.yaw, this.kit);

  final double yaw;
  final Color kit;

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
      for (var row = 0; row < lat; row++) {
        final a0 = -math.pi / 2 + math.pi * row / lat;
        final a1 = a0 + math.pi / lat;
        for (var col = 0; col < lon; col++) {
          final b0 = 2 * math.pi * col / lon;
          final b1 = b0 + 2 * math.pi / lon;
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

    const skin = Color(0xffbc825c);
    const hair = Color(0xff292022);
    const shorts = Color(0xff263245);
    const socks = Color(0xffdce5ef);
    const boot = Color(0xff303743);

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final ground = screen((x: 0, y: 0.05, z: 0));
    canvas.drawOval(Rect.fromCenter(center: ground, width: scale * 1.6,
        height: scale * 0.23), Paint()..color = const Color(0x66000000));

    for (final side in [-1.0, 1.0]) {
      solid(side * 0.23, 0.12, 0.15, 0.19, 0.12, 0.30, boot);
      solid(side * 0.23, 0.40, 0, 0.125, 0.30, 0.13, socks);
      solid(side * 0.23, 0.75, 0, 0.14, 0.22, 0.14, skin);
      solid(side * 0.22, 0.99, 0, 0.21, 0.25, 0.23, shorts);
      solid(side * 0.61, 1.80, 0, 0.18, 0.24, 0.19, kit);
      solid(side * 0.70, 1.47, 0.035, 0.12, 0.25, 0.13, skin);
      solid(side * 0.72, 1.19, 0.065, 0.13, 0.15, 0.14, skin);
    }
    solid(0, 1.12, 0, 0.43, 0.23, 0.25, shorts);
    solid(0, 1.65, 0, 0.53, 0.55, 0.28, kit, lat: 7, lon: 14);
    solid(0.21, 1.82, 0.255, 0.08, 0.09, 0.03, socks);
    solid(0, 2.13, 0, 0.17, 0.20, 0.17, skin);
    solid(0, 2.71, 0, 0.53, 0.59, 0.46, skin, lat: 9, lon: 16);
    solid(0, 3.10, -0.11, 0.51, 0.28, 0.40, hair, lat: 7, lon: 14);
    for (final side in [-1.0, 1.0]) {
      solid(side * 0.48, 2.71, 0.01, 0.12, 0.17, 0.12, skin);
      solid(side * 0.18, 2.78, 0.414, 0.091, 0.071, 0.046, socks);
      solid(side * 0.18, 2.78, 0.455, 0.040, 0.051, 0.026, hair);
    }
    solid(0, 2.66, 0.45, 0.095, 0.14, 0.09, skin);
    solid(0, 2.53, 0.412, 0.122, 0.031, 0.037, const Color(0xff8c4d42));

    faces.sort((a, b) => a.depth.compareTo(b.depth));
    final fill = Paint();
    for (final face in faces) {
      final path = Path()..addPolygon(face.points, true);
      canvas.drawPath(path, fill..color = face.paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PlayerPainter oldDelegate) =>
      oldDelegate.yaw != yaw || oldDelegate.kit != kit;
}
