import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../values/app_colors.dart';
import '../values/app_styles.dart';
import 'package:get/get.dart';
import '../utils/morocco_phone_helper.dart';

class MoroccoPhoneField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final ValueChanged<String>? onChanged;
  final String? errorText;

  const MoroccoPhoneField({
    super.key,
    required this.controller,
    this.label,
    this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() => _field(context, MoroccoPhoneHelper.dialCode.value == '+44'));
  }

  Widget _field(BuildContext context, bool uk) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          uk ? 'ui_phone_number'.tr : (label ?? 'ui_moroccan_mobile_phone'.tr),
          style: AppStyles.bodyMediumOf(context).copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: context.inputFillColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: errorText != null ? Colors.redAccent : context.borderSecondary,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              // Country code: tap to switch between Morocco and the UK
              GestureDetector(
                onTap: () => MoroccoPhoneHelper.dialCode.value = uk ? '+212' : '+44',
                child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: context.cardColor.withValues(alpha: 0.4),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(13),
                    bottomLeft: Radius.circular(13),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(uk ? '🇬🇧' : '🇲🇦', style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    Text(
                      uk ? '+44' : '+212',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: context.textPrimaryColor,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                    const SizedBox(width: 4),
                    Container(
                      width: 1,
                      height: 22,
                      color: context.borderSecondary.withValues(alpha: 0.8),
                    ),
                  ],
                ),
              ),
              ),
              // Phone Input Field
              Expanded(
                child: TextFormField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9\s]')),
                    LengthLimitingTextInputFormatter(14),
                  ],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: context.textPrimaryColor,
                    letterSpacing: 1.2,
                  ),
                  decoration: InputDecoration(
                    hintText: uk ? '7700 900123' : '6 12 34 56 78',
                    hintStyle: AppStyles.bodyMedium.copyWith(
                      color: context.textHintColor,
                      letterSpacing: 1.2,
                      fontSize: 15,
                    ),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  ),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 12),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.mark_chat_unread_outlined, size: 13, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              uk ? 'WhatsApp' : 'ui_whatsapp_otp_verification_06_07_mobile'.tr,
              style: TextStyle(fontSize: 12, color: context.textSecondaryColor),
            ),
          ],
        ),
      ],
    );
  }
}
