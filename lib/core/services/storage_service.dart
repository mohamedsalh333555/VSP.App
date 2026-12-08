import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_env.dart';
import 'image_upload_pipeline.dart';

export 'image_upload_pipeline.dart' show ImageUploadKind;

/// Uploads only normalized assets through the server-authorized media endpoint.
class StorageService {
  StorageService({
    SupabaseClient? client,
    ImageUploadPipeline pipeline = const ImageUploadPipeline(),
  }) : _client = client,
       _pipeline = pipeline;

  final SupabaseClient? _client;
  final ImageUploadPipeline _pipeline;
  SupabaseClient get _supabase => _client ?? Supabase.instance.client;
  static const _endpoint = 'vsp-image-upload';

  Future<String> uploadImage({
    required XFile file,
    required ImageUploadKind kind,
    required String userId,
  }) async {
    if (_supabase.auth.currentUser?.id != userId) {
      throw const FormatException('Please sign in again.');
    }
    final prepared = await _pipeline.prepare(file, kind);
    if (_supabase.auth.currentUser?.id != userId) {
      throw const FormatException(
        'The signed-in account changed. Please try again.',
      );
    }
    final result = await _supabase.functions.invoke(
      _endpoint,
      headers: {
        'Content-Type': prepared.mime,
        'x-vsp-image-kind': kind.wireName,
      },
      body: prepared.bytes,
    );
    if (_supabase.auth.currentUser?.id != userId) {
      // The backend's deferred cleanup can retire an interrupted, unreferenced upload.
      throw const FormatException(
        'The signed-in account changed. Please try again.',
      );
    }
    final data = result.data;
    if (data is! Map ||
        data['bucket'] != kind.bucket ||
        data['url'] is! String ||
        data['path'] is! String) {
      throw const FormatException('Invalid storage response.');
    }
    final url = data['url'] as String;
    final locator = _locator(url);
    if (locator == null ||
        locator.bucket != kind.bucket ||
        locator.path != data['path']) {
      throw const FormatException('Invalid storage response.');
    }
    return url;
  }

  /// The server refuses deletion while a stored asset is still referenced.
  Future<bool> deleteFile(String url) async {
    final locator = _locator(url);
    if (locator == null) return false;
    try {
      await _supabase.functions.invoke(
        _endpoint,
        method: HttpMethod.delete,
        body: {'bucket': locator.bucket, 'path': locator.path},
      );
      // Cache keys are absolute URLs (project-specific, with immutable object names).
      try {
        await CachedNetworkImage.evictFromCache(url);
      } catch (_) {}
      return true;
    } catch (_) {
      debugPrint('Media cleanup deferred.');
      return false;
    }
  }

  Future<String?> getOwnerDocumentSignedUrl(
    String path, {
    int expiresIn = 3600,
  }) async {
    try {
      final locator = _locator(path);
      if (locator != null && locator.bucket != 'owner_documents') return null;
      if (locator == null && (path.contains('://') || path.startsWith('/'))) {
        return null;
      }
      return await _supabase.storage
          .from('owner_documents')
          .createSignedUrl(locator?.path ?? path, expiresIn);
    } catch (_) {
      return null;
    }
  }

  static ({String bucket, String path})? _locator(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.originOrNull != Uri.parse(AppEnv.supabaseUrl).originOrNull) {
      return null;
    }
    final parts = uri.pathSegments;
    if (parts.length < 6 ||
        parts[0] != 'storage' ||
        parts[1] != 'v1' ||
        parts[2] != 'object' ||
        !const ['public', 'authenticated', 'sign'].contains(parts[3]) ||
        parts
            .skip(4)
            .any(
              (part) =>
                  part.isEmpty ||
                  part == '.' ||
                  part == '..' ||
                  part.contains('/'),
            )) {
      return null;
    }
    return (bucket: parts[4], path: parts.skip(5).join('/'));
  }
}

extension on Uri {
  String? get originOrNull =>
      (scheme == 'https' || scheme == 'http') &&
          hasAuthority &&
          userInfo.isEmpty
      ? origin
      : null;
}
