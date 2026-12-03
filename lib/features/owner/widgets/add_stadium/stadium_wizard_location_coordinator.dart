import 'package:flutter/material.dart';
import '../../../../core/utils/vsp_feedback.dart';
import 'add_stadium_location_picker_sheet.dart';
import 'stadium_wizard_draft_service.dart';

/// Coordinates location picker bottom sheet display, draft saving, and feedback toast.
class StadiumWizardLocationCoordinator {
  const StadiumWizardLocationCoordinator._();

  /// Opens the location picker modal and persists the picked coordinates and address.
  static Future<LocationResult?> pickLocation(
    BuildContext context, {
    required double? currentLat,
    required double? currentLng,
    required String? uid,
    required bool isEditing,
  }) async {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final result = await AddStadiumLocationPickerSheet.show(
      context,
      initialLat: currentLat,
      initialLng: currentLng,
    );

    if (result != null) {
      if (!isEditing) {
        await StadiumWizardDraftService.saveBool(uid, 'map_confirmed', false);
        await StadiumWizardDraftService.saveDouble(uid, 'lat', result.latitude);
        await StadiumWizardDraftService.saveDouble(uid, 'lng', result.longitude);
        await StadiumWizardDraftService.saveString(uid, 'location', result.address);
        await StadiumWizardDraftService.saveBool(
          uid, 'map_confirmed', result.latitude != null && result.longitude != null,
        );
        if (result.governorate != null) {
          StadiumWizardDraftService.saveString(uid, 'governorate', result.governorate!);
        }
      }
      if (context.mounted) {
        VSPFeedback.showSuccess(
          context,
          result.latitude == null
              ? (isArabic
                  ? 'اتحفظ العنوان كمسودة. أكّد مكان الملعب على الخريطة قبل النشر.'
                  : 'Address saved as a draft. Confirm the pitch on the map before publishing.')
              : (isArabic ? 'تم تحديد موقع الملعب بنجاح' : 'Stadium location selected successfully'),
        );
      }
    }

    return result;
  }
}
