import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../core/services/connectivity_service.dart';
import '../../core/ui/tokens/vsp_tokens.dart';
import '../../core/ui/tokens/vsp_type_size.dart';

/// Global network banner wrapper that floats at the top of the entire application
/// whenever the device loses internet connection.
class VSPNetworkBanner extends StatelessWidget {
  final Widget child;

  const VSPNetworkBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityService.instance.isOnlineNotifier,
      builder: (context, isOnline, _) {
        final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';

        return Stack(
          children: [
            child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: isOnline,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOutCubic,
                  offset: isOnline ? const Offset(0, -1.5) : Offset.zero,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    opacity: isOnline ? 0.0 : 1.0,
                    child: Material(
                      color: Colors.transparent,
                      child: SafeArea(
                        bottom: false,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: VSPColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(VSPRadius.lg),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              const Icon(
                                Iconsax.wifi_square_copy,
                                color: VSPColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: VspSpace.compact),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'لا يوجد اتصال — قد لا تكون البيانات محدثة'
                                      : 'No internet connection — data may be outdated',
                                  style: const TextStyle(
                                    color: VSPColors.textPrimary,
                                    fontSize: VspTypeSize.label,
                                    fontWeight: FontWeight.bold,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
