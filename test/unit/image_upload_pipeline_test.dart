import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vsp_application/core/services/image_upload_pipeline.dart';

Future<Uint8List> _transparentPng(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width / 2, height.toDouble()),
    ui.Paint()..color = const ui.Color(0xffff2200),
  );
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

// The encoder is injected: these tests target Flutter's pre-encoder validation
// and pixels. Release QA must also exercise the platform's real WebP codec.
Uint8List _chunk(String tag, List<int> payload) {
  final bytes = Uint8List(8 + payload.length + (payload.length & 1));
  bytes.setRange(0, 4, tag.codeUnits);
  ByteData.sublistView(bytes).setUint32(4, payload.length, Endian.little);
  bytes.setRange(8, 8 + payload.length, payload);
  return bytes;
}

Uint8List _container(List<Uint8List> chunks) {
  final header = Uint8List(12)
    ..setRange(0, 4, 'RIFF'.codeUnits)
    ..setRange(8, 12, 'WEBP'.codeUnits);
  final bytes = Uint8List.fromList([
    ...header,
    for (final chunk in chunks) ...chunk,
  ]);
  ByteData.sublistView(bytes).setUint32(4, bytes.length - 8, Endian.little);
  return bytes;
}

Uint8List _webpResult(int length) {
  final pixels = Uint8List(length - 20)..[0] = 0x2f;
  return _container([_chunk('VP8L', pixels)]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'portrait logo is resized by longest edge; its transparency survives',
    () async {
      final source = await _transparentPng(300, 1000);
      final pipeline = ImageUploadPipeline(
        encoder: (png, width, height, quality) async {
          expect((width, height), (153, 512));
          final codec = await ui.instantiateImageCodec(png);
          try {
            final image = (await codec.getNextFrame()).image;
            try {
              final raster = (await image.toByteData())!;
              expect(raster.getUint8(3), 255);
              expect(raster.getUint8((width - 1) * 4 + 3), 0);
            } finally {
              image.dispose();
            }
          } finally {
            codec.dispose();
          }
          return _webpResult(100);
        },
      );
      final result = await pipeline.prepare(
        XFile.fromData(source, name: 'fake.jpg'),
        ImageUploadKind.teamLogo,
      );
      expect(result.mime, 'image/webp');
      expect(result.bytes.length, 100);
    },
  );

  test(
    'reduces quality, then dimensions, to reach the profile budget',
    () async {
      final source = await _transparentPng(800, 800);
      final attempts = <(int, int)>[];
      final pipeline = ImageUploadPipeline(
        encoder: (png, width, height, quality) async {
          attempts.add((width, quality));
          return _webpResult(attempts.length < 4 ? 300 * 1024 : 200 * 1024);
        },
      );
      final result = await pipeline.prepare(
        XFile.fromData(source),
        ImageUploadKind.avatar,
      );
      expect(attempts, [(512, 86), (512, 76), (512, 66), (409, 86)]);
      expect(result.bytes.length, 200 * 1024);
    },
  );

  test('fails closed when encoder returns PNG or image is forged', () async {
    final source = await _transparentPng(5, 5);
    final pipeline = ImageUploadPipeline(encoder: (png, _, _, _) async => png);
    await expectLater(
      pipeline.prepare(XFile.fromData(source), ImageUploadKind.avatar),
      throwsFormatException,
    );
    await expectLater(
      pipeline.prepare(
        XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'fake.png'),
        ImageUploadKind.avatar,
      ),
      throwsFormatException,
    );
  });

  test('strips encoder metadata and keeps alpha and encoded pixels intact', () {
    final metadataFlags = [0x3c, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    final alpha = _chunk('ALPH', [1, 2]);
    final pixels = _chunk('VP8 ', [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    final source = _container([
      _chunk('VP8X', metadataFlags),
      _chunk('ICCP', [1, 2, 3]),
      alpha,
      pixels,
      _chunk('EXIF', [4, 5, 6]),
      _chunk('XMP ', [7, 8, 9]),
    ]);
    final result = ImageUploadPipeline.pixelOnlyWebp(source);
    expect(
      result,
      _container([
        _chunk('VP8X', [0x10, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        alpha,
        pixels,
      ]),
    );
    final truncated = Uint8List.sublistView(source, 0, source.length - 1);
    expect(
      () => ImageUploadPipeline.pixelOnlyWebp(truncated),
      throwsFormatException,
    );
  });

  test('only private verification route accepts PDF input', () async {
    final pdf = Uint8List.fromList('%PDF-1.4\n%%EOF'.codeUnits);
    const pipeline = ImageUploadPipeline();
    final file = XFile.fromData(pdf, name: 'doc.pdf');
    final result = await pipeline.prepare(file, ImageUploadKind.ownerDocument);
    expect(result.mime, 'application/pdf');
    expect(result.bytes, pdf);
    await expectLater(
      pipeline.prepare(file, ImageUploadKind.avatar),
      throwsFormatException,
    );
  });
}
