import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../ui/tokens/vsp_tokens.dart';
import '../utils/vsp_feedback.dart';
import 'image_upload_pipeline.dart';

export 'package:image_cropper/image_cropper.dart' show CropAspectRatioPreset;

/// A centralised service that handles picking an image from the gallery
/// (or camera) and immediately opening an in-app crop/resize UI.
///
/// Usage:
/// ```dart
/// final XFile? file = await ImagePickService.pick(
///   context,
///   aspectRatio: CropAspectRatioPreset.square,
/// );
/// if (file != null) { /* upload */ }
/// ```
class ImagePickService {
  static final _picker = ImagePicker();

  /// Opens the gallery or camera, then shows the cropper UI.
  /// Returns an [XFile] containing the cropped image, or null if cancelled.
  static Future<XFile?> pick(
    BuildContext context, {
    CropAspectRatioPreset aspectRatio = CropAspectRatioPreset.square,
    ImageSource? source,
  }) async {
    final selected = source ?? await _chooseSource(context);
    if (selected == null || !context.mounted) return null;
    try {
      return await _pickAndCrop(context, selected, aspectRatio);
    } catch (_) {
      if (context.mounted) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(
          context,
          ar
              ? 'تعذّر فتح الصورة. اتأكد من الصلاحيات وحاول تاني.'
              : 'Could not open the image. Check permissions and try again.',
        );
      }
      return null;
    }
  }

  static Future<ImageSource?> _chooseSource(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: VSPColors.surfaceAlt,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(ar ? 'التقاط صورة' : 'Take a photo'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(ar ? 'اختيار من المعرض' : 'Choose from gallery'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  static Future<XFile?> _pickAndCrop(
    BuildContext context,
    ImageSource source,
    CropAspectRatioPreset aspectRatio,
  ) async {
    final picked = await _picker.pickImage(
      source: source,
      requestFullMetadata: false,
    );
    if (picked == null || !context.mounted) return null;
    try {
      await ImageUploadPipeline.validatePickerPhoto(picked);
    } catch (_) {
      if (context.mounted) {
        final ar = Localizations.localeOf(context).languageCode == 'ar';
        VSPFeedback.showError(
          context,
          ar
              ? 'اختار صورة JPG أو PNG أو WebP بحجم وأبعاد أصغر.'
              : 'Choose a JPG, PNG or WebP image within the size limits.',
        );
      }
      return null;
    }
    if (!context.mounted) return null;

    final isFree = aspectRatio == CropAspectRatioPreset.original;
    final isSquare = aspectRatio == CropAspectRatioPreset.square;

    // 2. Open cropper — aspect ratio presets go inside each platform UiSettings
    final ratios = _ratios(aspectRatio);

    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      compressFormat: ImageCompressFormat.png,
      maxWidth: 2400,
      maxHeight: 2400,
      uiSettings: [
        WebUiSettings(
          context: context,
          initialAspectRatio: isSquare
              ? 1
              : isFree
              ? null
              : 16 / 9,
        ),
        AndroidUiSettings(
          toolbarTitle: 'تعديل وقص الصورة',
          toolbarColor: VSPColors.surfaceAlt,
          toolbarWidgetColor: VSPColors
              .accent, // Bright VSP Accent Neon Green for checkmark & back icons
          activeControlsWidgetColor: VSPColors
              .accent, // Bright accent green for crop handles & sliders
          backgroundColor: VSPColors.background,
          dimmedLayerColor: Colors.black87,
          cropFrameColor: VSPColors.accent,
          cropGridColor: Colors.white24,
          cropStyle: isSquare ? CropStyle.circle : CropStyle.rectangle,
          showCropGrid: true,
          hideBottomControls: false,
          initAspectRatio: ratios.first,
          lockAspectRatio: !isFree,
          aspectRatioPresets: ratios,
        ),
        IOSUiSettings(
          title: 'تعديل وقص الصورة',
          doneButtonTitle: 'تم التعديل',
          cancelButtonTitle: 'إلغاء',
          aspectRatioLockEnabled: !isFree,
          aspectRatioPickerButtonHidden: !isFree,
          cropStyle: isSquare ? CropStyle.circle : CropStyle.rectangle,
          aspectRatioPresets: ratios,
        ),
      ],
    );

    if (cropped == null) return null;
    return XFile(cropped.path);
  }

  static List<CropAspectRatioPreset> _ratios(CropAspectRatioPreset preset) {
    switch (preset) {
      case CropAspectRatioPreset.square:
        return [CropAspectRatioPreset.square];
      case CropAspectRatioPreset.ratio16x9:
        return [CropAspectRatioPreset.ratio16x9];
      case CropAspectRatioPreset.original:
        // Free crop – give user multiple common options
        return [
          CropAspectRatioPreset.original,
          CropAspectRatioPreset.square,
          CropAspectRatioPreset.ratio4x3,
          CropAspectRatioPreset.ratio16x9,
        ];
      default:
        return [preset];
    }
  }
}
