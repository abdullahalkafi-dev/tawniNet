import 'package:awnneaapp/app/core/values/app_colors.dart';
import 'package:awnneaapp/app/core/values/app_styles.dart';
import 'package:awnneaapp/app/core/widgets/custom_button.dart';
import 'package:awnneaapp/app/services/role_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/location_controller.dart';

class LocationAllowView extends GetView<LocationController> {
  const LocationAllowView({super.key});

  bool get _isHelper {
    try {
      return Get.find<RoleService>().isHelper;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
      },
      child: Scaffold(
        body: SafeArea(
        // Fills the screen on normal phones, scrolls on small ones / big fonts.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 80,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 40),
              Text(
                _isHelper ? 'location_find_jobs'.tr : 'location_find_helpers'.tr,
                style: AppStyles.h1Of(context).copyWith(fontSize: 26),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _isHelper
                    ? 'location_jobs_desc'.tr
                    : 'location_helpers_desc'.tr,
                style: AppStyles.bodyMediumOf(context).copyWith(fontSize: 16, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 3),
              Obx(() => CustomButton(
                text: controller.isGettingLocation.value
                    ? 'location_getting'.tr
                    : 'location_allow'.tr,
                onPressed: controller.isGettingLocation.value
                    ? () {}
                    : controller.onAllowLocation,
                icon: controller.isGettingLocation.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Icon(Icons.send, color: AppColors.onPrimary, size: 20),
              )),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: controller.onEnterManually,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        'location_manual'.tr,
                        textAlign: TextAlign.center,
                        style: AppStyles.bodyLarge.copyWith(
                          color: context.isDarkMode
                              ? AppColors.primary
                              : const Color(0xFF157A68),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.arrow_forward,
                        color: context.isDarkMode ? AppColors.primary : const Color(0xFF157A68),
                        size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 40),
            ],
          ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
