import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_env.dart';

class TeamLogoUpload {
  static const _edge = 512;
  static const maxBytes = 256 * 1024;

  static Future<String> upload(XFile file, {required String actorId}) async {
    final length = await file.length();
    if (length <= 0 || length > 10 * 1024 * 1024) {
      throw StateError('Invalid team logo file size');
    }
    final webp = await _encode(await file.readAsBytes());
    final client = Supabase.instance.client;
    if (client.auth.currentUser?.id != actorId) {
      throw StateError('Team logo session changed');
    }
    final response = await client.functions.invoke(
      'vsp-image-upload',
      headers: const {
        'content-type': 'image/webp',
        'x-vsp-image-kind': 'team-logo',
      },
      body: webp,
    );
    if (client.auth.currentUser?.id != actorId) {
      throw StateError('Team logo session changed');
    }
    return confirmedUrl(
      response.status,
      response.data,
      Uri.parse(AppEnv.supabaseUrl),
      actorId,
    );
  }

  static String confirmedUrl(
    int status,
    Object? data,
    Uri base,
    String actorId,
  ) {
    if (status != 201 || data is! Map || data['bucket'] != 'profile-pictures') {
      throw StateError('Team logo upload was not confirmed');
    }
    final path = data['path'];
    final raw = data['url'];
    final pattern = RegExp(
      '^teams/${RegExp.escape(actorId)}/logos/[0-9a-f-]{36}\\.webp\$',
    );
    if (path is! String ||
        !pattern.hasMatch(path) ||
        raw is! String ||
        raw !=
            '${base.origin}/storage/v1/object/public/profile-pictures/$path') {
      throw StateError('Invalid team logo receipt');
    }
    return raw;
  }

  static Future<Uint8List> _encode(Uint8List original) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(original);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final scale = math.min(
          1.0,
          _edge / math.max(descriptor.width, descriptor.height),
        );
        final width = math.max(1, (descriptor.width * scale).floor());
        final height = math.max(1, (descriptor.height * scale).floor());
        final codec = await descriptor.instantiateCodec(
          targetWidth: width,
          targetHeight: height,
        );
        try {
          if (codec.frameCount != 1) {
            throw StateError('Animated team logos are not supported');
          }
          final frame = await codec.getNextFrame();
          try {
            final png = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (png == null) throw StateError('Unable to decode team logo');
            for (final quality in [86, 68, 48, 28]) {
              final bytes = await FlutterImageCompress.compressWithList(
                png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
                minWidth: width,
                minHeight: height,
                quality: quality,
                format: CompressFormat.webp,
                keepExif: false,
              );
              if (bytes.isNotEmpty && bytes.length <= maxBytes) return bytes;
            }
            throw StateError('Unable to fit team logo within the upload limit');
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}
