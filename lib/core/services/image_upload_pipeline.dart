import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart' show XFile;

typedef WebpEncoder =
    Future<Uint8List> Function(
      Uint8List png,
      int width,
      int height,
      int quality,
    );

enum ImageUploadKind {
  avatar('avatar', 'profile-pictures', 512, 256 * 1024),
  teamLogo('team-logo', 'profile-pictures', 512, 256 * 1024),
  stadium('stadium', 'stadium-images', 1920, 1024 * 1024),
  ownerDocument('owner-document', 'owner_documents', 2400, 1536 * 1024),
  disputeEvidence('dispute-evidence', 'owner_documents', 2400, 1536 * 1024);

  const ImageUploadKind(
    this.wireName,
    this.bucket,
    this.maxSide,
    this.maxBytes,
  );

  final String wireName;
  final String bucket;
  final int maxSide;
  final int maxBytes;
}

class ImageUploadPipeline {
  const ImageUploadPipeline({WebpEncoder encoder = _encodeWebp})
    : _encoder = encoder;

  static const maxSourceBytes = 20 * 1024 * 1024;
  static const maxDocumentBytes = 10 * 1024 * 1024;
  static const _maxSourceSide = 12000;
  static const _maxSourcePixels = 50 * 1000 * 1000;
  final WebpEncoder _encoder;

  static bool _matches(Uint8List bytes, int offset, List<int> magic) {
    if (bytes.length < offset + magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (bytes[offset + i] != magic[i]) return false;
    }
    return true;
  }

  static bool isWebp(Uint8List bytes) =>
      _matches(bytes, 0, [82, 73, 70, 70]) &&
      _matches(bytes, 8, [87, 69, 66, 80]);

  /// Strip ancillary chunks that a platform encoder may add even if its input
  /// contains only pixels, while preserving the encoded image and its alpha.
  static Uint8List pixelOnlyWebp(Uint8List bytes) {
    if (!isWebp(bytes) || bytes.length < 26) {
      throw const FormatException('WebP encoding failed on this device.');
    }
    final buffer = ByteData.sublistView(bytes);
    if (buffer.getUint32(4, Endian.little) != bytes.length - 8) {
      throw const FormatException('Invalid WebP container length.');
    }

    final result = BytesBuilder(copy: false)
      ..add(Uint8List.sublistView(bytes, 0, 12));
    var pos = 12;
    var frames = 0;
    var changed = false;
    while (pos < bytes.length) {
      if (pos + 8 > bytes.length) {
        throw const FormatException('Truncated WebP chunk.');
      }
      final kind = String.fromCharCodes(bytes, pos, pos + 4);
      final data = pos + 8;
      final size = buffer.getUint32(pos + 4, Endian.little);
      final next = data + size + (size & 1);
      if (next > bytes.length) {
        throw const FormatException('Truncated WebP chunk.');
      }
      if (const ['ICCP', 'EXIF', 'XMP '].contains(kind)) {
        changed = true;
      } else if (kind == 'VP8X') {
        if (pos != 12 || size != 10 || (bytes[data] & 2) != 0) {
          throw const FormatException('Unsupported WebP container.');
        }
        final clean = Uint8List.fromList(
          Uint8List.sublistView(bytes, pos, next),
        );
        clean[8] &= ~0x2c; // ICCP, EXIF and XMP flags; keep alpha.
        changed = changed || clean[8] != bytes[data];
        result.add(clean);
      } else if (kind == 'VP8 ' || kind == 'VP8L' || kind == 'ALPH') {
        if (kind != 'ALPH') frames++;
        result.add(Uint8List.sublistView(bytes, pos, next));
      } else {
        throw const FormatException('Unsupported WebP chunk.');
      }
      pos = next;
    }
    if (frames != 1) throw const FormatException('Expected one still image.');
    if (!changed) return bytes;
    final clean = result.takeBytes();
    ByteData.sublistView(clean).setUint32(4, clean.length - 8, Endian.little);
    return clean;
  }

  static bool isPdf(Uint8List bytes) =>
      _matches(bytes, 0, [37, 80, 68, 70, 45]);

  static bool isAcceptedImage(Uint8List bytes) =>
      isWebp(bytes) ||
      _matches(bytes, 0, [0xff, 0xd8, 0xff]) ||
      _matches(bytes, 0, [137, 80, 78, 71, 13, 10, 26, 10]);

  static Future<void> validatePickerPhoto(XFile file) async {
    final length = await file.length();
    if (length <= 0 || length > maxSourceBytes) {
      throw const FormatException('Invalid image size.');
    }
    final source = await file.readAsBytes();
    if (source.length > maxSourceBytes || !isAcceptedImage(source)) {
      throw const FormatException('Unsupported image content.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        _validateDimensions(descriptor);
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  static void _validateDimensions(ui.ImageDescriptor descriptor) {
    final width = descriptor.width;
    final height = descriptor.height;
    if (width <= 0 ||
        height <= 0 ||
        width > _maxSourceSide ||
        height > _maxSourceSide ||
        width * height > _maxSourcePixels) {
      throw const FormatException('Image dimensions exceed limits.');
    }
  }

  Future<({Uint8List bytes, String mime})> prepare(
    XFile file,
    ImageUploadKind kind,
  ) async {
    final length = await file.length();
    if (length <= 0 || length > maxSourceBytes) {
      throw const FormatException('Invalid image size.');
    }

    final source = await file.readAsBytes();
    if (source.length > maxSourceBytes) {
      throw const FormatException('Invalid image size.');
    }
    if (kind == ImageUploadKind.ownerDocument && isPdf(source)) {
      if (source.length > maxDocumentBytes) {
        throw const FormatException('PDF exceeds 10 MiB.');
      }
      return (bytes: source, mime: 'application/pdf');
    }
    if (!isAcceptedImage(source)) {
      throw const FormatException('Use a JPEG, PNG or WebP image.');
    }

    // Decode before encoding; file names/MIME provided by file pickers are not trusted.
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        _validateDimensions(descriptor);
        final originalSide = math.max(descriptor.width, descriptor.height);
        for (final scale in [1.0, .80, .65]) {
          final factor = math.min(1.0, kind.maxSide * scale / originalSide);
          final width = math.max(1, (descriptor.width * factor).floor());
          final height = math.max(1, (descriptor.height * factor).floor());
          final codec = await descriptor.instantiateCodec(
            targetWidth: width,
            targetHeight: height,
          );
          try {
            if (codec.frameCount != 1) {
              throw const FormatException('Animated images are not accepted.');
            }
            final image = (await codec.getNextFrame()).image;
            try {
              // Pixel-only PNG intermediate preserves alpha and discards original EXIF/GPS.
              final png = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              if (png == null) {
                throw const FormatException('Could not decode image.');
              }
              final pixels = png.buffer.asUint8List(
                png.offsetInBytes,
                png.lengthInBytes,
              );
              for (final quality in [86, 76, 66]) {
                final webp = await _encoder(
                  pixels,
                  image.width,
                  image.height,
                  quality,
                );
                final clean = pixelOnlyWebp(webp);
                if (clean.length <= kind.maxBytes) {
                  return (bytes: clean, mime: 'image/webp');
                }
              }
            } finally {
              image.dispose();
            }
          } finally {
            codec.dispose();
          }
        }
        throw const FormatException(
          'Could not reach the image upload size limit.',
        );
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  static Future<Uint8List> _encodeWebp(
    Uint8List png,
    int width,
    int height,
    int quality,
  ) => FlutterImageCompress.compressWithList(
    png,
    minWidth: width,
    minHeight: height,
    quality: quality,
    autoCorrectionAngle: false,
    keepExif: false,
    format: CompressFormat.webp,
  );
}
