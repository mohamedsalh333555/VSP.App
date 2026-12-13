import 'package:vsp_application/core/ui/tokens/vsp_type_size.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../../shared/widgets/custom_text_field.dart';

class QuickBookingCustomerFields extends StatelessWidget {
  final TextEditingController customerNameController;
  final TextEditingController phoneController;

  const QuickBookingCustomerFields({
    super.key,
    required this.customerNameController,
    required this.phoneController,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Customer Name
        Text(
          isAr ? 'اسم العميل / الكابتن *' : 'Captain Name *',
          style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.bodySmall, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: VspSpace.tight),
        CustomTextField(
          controller: customerNameController,
          hintText: isAr ? 'أدخل اسم العميل أو الكابتن' : 'Enter captain or customer name',
          prefixIcon: Iconsax.user_copy,
        ),
        const SizedBox(height: VspSpace.inset),

        // Customer WhatsApp Phone (Optional)
        Text(
          isAr ? 'رقم الواتساب (لإرسال إيصال الحجز)' : 'WhatsApp Phone (for receipt)',
          style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.bodySmall, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: VspSpace.tight),
        CustomTextField(
          controller: phoneController,
          hintText: '010xxxxxxxxx',
          prefixIcon: Iconsax.call_copy,
          keyboardType: TextInputType.phone,
        ),
      ],
    );
  }
}
