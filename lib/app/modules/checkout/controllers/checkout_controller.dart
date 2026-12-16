import 'dart:async';
import 'package:awnneaapp/app/core/constants/api_constants.dart';
import 'package:awnneaapp/app/core/utils/app_feedback.dart';
import 'package:awnneaapp/app/core/constants/refetch_keys.dart';
import 'package:awnneaapp/app/routes/app_routes.dart';
import 'package:awnneaapp/app/services/api_client.dart';
import 'package:awnneaapp/app/services/auth_service.dart';
import 'package:awnneaapp/app/services/refetch_service.dart';
import 'package:awnneaapp/app/services/wallet_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CheckoutController extends GetxController {
  late final ApiClient _api;
  late final AuthService _authService;

  bool _didComplete = false;
  bool _didRefetch = false;

  // Order Details from arguments
  final orderId = ''.obs;
  final orderType = 'job'.obs; // 'job' | 'offer' | 'wallet_topup'
  final amount = 0.0.obs;
  final currency = 'MAD'.obs;
  final title = 'ui_service_payment'.tr.obs;
  final sessionId = ''.obs;
  final metadata = <String, dynamic>{}.obs;

  // State
  final selectedMethod = 'CashPlus'.obs;
  final isProcessing = false.obs;
  final isSuccess = false.obs;
  final errorMessage = ''.obs;

  final paymentMethods = [
    {
      'id': 'CashPlus',
      'name': 'CashPlus Morocco',
      'subtitle': 'Fast voucher & digital wallet payment',
      'icon': Icons.account_balance_wallet,
      'color': Color(0xFFE11D48),
    },
    {
      'id': 'ChariBaaS',
      'name': 'ChariBaaS Gateway',
      'subtitle': 'Instant Moroccan merchant checkout',
      'icon': Icons.payments_outlined,
      'color': Color(0xFF0D9488),
    },
    {
      'id': 'CMI',
      'name': 'Moroccan Bank Card (CMI)',
      'subtitle': 'Visa, Mastercard & Moroccan CMI cards',
      'icon': Icons.credit_card,
      'color': Color(0xFF2563EB),
    },
  ];

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiClient>();
    _authService = Get.find<AuthService>();

    _parseArguments();
  }

  void _parseArguments() {
    final args = Get.arguments;
    if (args is Map) {
      if (args['orderId'] != null) orderId.value = args['orderId'].toString();
      if (args['orderType'] != null) orderType.value = args['orderType'].toString();
      if (args['amount'] != null) {
        amount.value = (args['amount'] as num).toDouble();
      }
      if (args['currency'] != null) currency.value = args['currency'].toString();
      if (args['title'] != null) title.value = args['title'].toString();
      if (args['sessionId'] != null) sessionId.value = args['sessionId'].toString();
      if (args['metadata'] is Map) {
        metadata.assignAll(Map<String, dynamic>.from(args['metadata']));
      }
    }

    final uid = _authService.currentUser.value?.id;
    if (uid != null && !metadata.containsKey('userId')) {
      metadata['userId'] = uid;
    }
  }

  void selectMethod(String methodId) {
    selectedMethod.value = methodId;
  }

  /// Leave checkout after a successful payment with paid=true.
  /// Uses Navigator.pop (not Get.back) so PopScope(canPop:false) cannot swallow it.
  void completeSuccess() {
    isSuccess.value = true;

    if (!_didRefetch) {
      _didRefetch = true;
      try {
        final refetch = Get.find<RefetchService>();
        if (orderType.value == 'job') {
          refetch.invalidate(RefetchKeys.activeBookings);
        } else if (orderType.value == 'wallet_topup') {
          unawaited(() async {
            try {
              await Get.find<WalletService>().getWalletBalance();
            } catch (_) {}
          }());
        }
      } catch (_) {}
    }

    _didComplete = true;
    _popWithResult(true);
  }

  void _popWithResult(bool paid) {
    // 1) Preferred: force-pop the root navigator (bypasses PopScope).
    final nav = Get.key.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop(paid);
      return;
    }

    // 2) Fallback: GetX
    if (Get.currentRoute == Routes.checkout) {
      Get.back(result: paid);
      return;
    }

    // 3) Last resort: leave any checkout route
    Get.until((route) => route.settings.name != Routes.checkout);
  }

  /// AppBar / system back. Never returns null after a successful payment.
  void handleBack() {
    if (isSuccess.value) {
      completeSuccess();
      return;
    }
    if (isProcessing.value) {
      showCancelConfirm();
      return;
    }
    Get.back(result: false);
  }

  Future<void> confirmAndPay() async {
    if (isProcessing.value || isSuccess.value || _didComplete) return;
    isProcessing.value = true;
    errorMessage.value = '';

    final txnId = 'txn_sim_${DateTime.now().millisecondsSinceEpoch}_${(1000 + (DateTime.now().microsecond % 9000))}';

    try {
      final response = await _api.post(
        '/payment/webhook',
        data: {
          'event': 'payment.success',
          'transactionId': txnId,
          'orderId': orderId.value,
          'orderType': orderType.value,
          'amount': amount.value,
          'currency': currency.value,
          'metadata': {
            ...metadata,
            'paymentMethod': selectedMethod.value,
            'userId': metadata['userId'] ?? _authService.currentUser.value?.id,
          },
        },
      );

      if (sessionId.value.isNotEmpty) {
        // Best-effort notify simulator — must never block or fail the app return.
        final simHost = ApiConstants.serverHost;
        final isProd = ApiConstants.baseUrl.startsWith('https://');
        final simUrl = isProd
            ? 'https://$simHost/simulator/v1/process-payment'
            : 'http://$simHost:5099/simulator/v1/process-payment';
        unawaited(
          _api.client
              .post(
                simUrl,
                data: {
                  'sessionId': sessionId.value,
                  'action': 'success',
                },
              )
              .timeout(const Duration(seconds: 2))
              .catchError((_) => null as dynamic),
        );
      }

      if (response.success) {
        isSuccess.value = true;
        // Brief pause so the user sees the checkmark, then leave with paid=true.
        await Future.delayed(const Duration(milliseconds: 900));
        if (isClosed) return;
        completeSuccess();
        // Safety: if the first pop was swallowed, try again shortly.
        await Future.delayed(const Duration(milliseconds: 400));
        if (!isClosed && Get.currentRoute == Routes.checkout) {
          _popWithResult(true);
        }
      } else {
        errorMessage.value = response.message ?? 'ui_payment_failed_please_try_again'.tr;
        AppFeedback.error(errorMessage.value, title: 'ui_payment_failed'.tr);
      }
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      AppFeedback.error(errorMessage.value, title: 'ui_payment_failed'.tr);
    } finally {
      if (!isClosed) {
        isProcessing.value = false;
      }
    }
  }

  /// User confirms cancel → mark payment failed, show feedback, leave checkout.
  /// Job stays pending_payment so they can pay later (new session).
  Future<void> cancelPayment() async {
    if (isProcessing.value) return;
    isProcessing.value = true;
    errorMessage.value = '';

    try {
      final txnId = 'txn_fail_${DateTime.now().millisecondsSinceEpoch}';
      final response = await _api.post(
        '/payment/webhook',
        data: {
          'event': 'payment.failed',
          'transactionId': txnId,
          'orderId': orderId.value,
          'orderType': orderType.value,
          'amount': amount.value,
          'currency': currency.value,
          'metadata': {
            ...metadata,
            'paymentMethod': selectedMethod.value,
            'userId': metadata['userId'] ?? _authService.currentUser.value?.id,
          },
        },
      );

      if (response.success) {
        AppFeedback.success(
          'ui_you_can_try_again_later_from_buy'.tr,
          title: 'ui_payment_cancelled'.tr,
        );
      } else {
        // Still leave checkout — user asked to cancel
        AppFeedback.info(
          response.message ?? 'ui_checkout_closed_payment_was_not_completed'.tr,
          title: 'ui_payment_cancelled'.tr,
        );
      }
    } catch (e) {
      AppFeedback.error(
        e.toString().replaceAll('Exception: ', ''),
        title: 'ui_could_not_update_payment'.tr,
      );
    } finally {
      if (!isClosed) {
        isProcessing.value = false;
      }
      if (!_didComplete) {
        _didComplete = true;
        Get.back(result: false);
      }
    }
  }

  void showCancelConfirm() {
    if (isProcessing.value || isSuccess.value || _didComplete) return;
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('ui_cancel_payment'.tr),
        content: Text(
          orderType.value == 'wallet_topup'
              ? 'ui_your_wallet_will_not_be_charged_you'.tr
              : 'ui_you_can_complete_this_payment_later_from'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('ui_keep_paying'.tr),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () {
              Get.back(); // close dialog
              cancelPayment();
            },
            child: Text('checkout_cancel_payment'.tr, style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }
}
