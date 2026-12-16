import 'package:awnneaapp/app/core/utils/app_feedback.dart';
import 'package:awnneaapp/app/core/utils/datetime_format.dart';
import 'package:awnneaapp/app/core/values/app_colors.dart';
import 'package:awnneaapp/app/core/widgets/skeleton.dart';
import 'package:awnneaapp/app/core/values/app_styles.dart';
import 'package:awnneaapp/app/modules/helper/settings/controllers/customer_service_controller.dart';
import 'package:awnneaapp/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Multi-ticket inbox: list all support tickets with status filter.
/// User taps a ticket to open its chat. Resolved tickets open read-only.
class SupportTicketListView extends StatefulWidget {
  const SupportTicketListView({super.key});

  @override
  State<SupportTicketListView> createState() => _SupportTicketListViewState();
}

class _SupportTicketListViewState extends State<SupportTicketListView> {
  late final CustomerServiceController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<CustomerServiceController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.fetchTickets();
      final args = Get.arguments;
      String? ticketId;
      if (args is Map) {
        ticketId = args['ticketId']?.toString();
      } else if (args is String) {
        ticketId = args;
      }
      if (ticketId != null && ticketId.isNotEmpty) {
        _controller.selectTicket(ticketId).then((_) {
          if (mounted) _openChat();
        });
      }
    });
  }

  void _openChat() {
    final isHelper = _controller.isHelper;
    Get.toNamed(isHelper ? Routes.customerService : Routes.userCustomerService);
  }

  String _formatTime(dynamic updatedAt) {
    final date = DateTime.tryParse(updatedAt?.toString() ?? '')?.toLocal();
    return date == null ? '' : AppDateTime.shortAgo(date);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'open':
        return Colors.green.shade400;
      case 'in_progress':
        return Colors.orange.shade400;
      case 'resolved':
        return context.textSecondaryColor;
      default:
        return Colors.blue.shade400;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'open':
        return 'ui_open'.tr;
      case 'in_progress':
        return 'status_in_progress'.tr;
      case 'resolved':
        return 'ui_resolved'.tr;
      case 'all':
        return 'label_all'.tr;
      default:
        return status;
    }
  }

  void _showFilterSheet() {
    final options = [
      ('open', 'ui_open'.tr),
      ('in_progress', 'status_in_progress'.tr),
      ('resolved', 'ui_resolved'.tr),
      ('all', 'label_all'.tr),
    ];
    Get.bottomSheet(
      Container(
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'ui_filter_by_status'.tr,
                  style: AppStyles.bodyLargeOf(context).copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimaryColor,
                  ),
                ),
              ),
              for (final option in options)
                Obx(() {
                  final value = option.$1;
                  final label = option.$2;
                  final selected = _controller.statusFilter.value == value;
                  return ListTile(
                    dense: true,
                    title: Text(
                      label,
                      style: TextStyle(
                        color: selected
                            ? AppColors.primary
                            : context.textPrimaryColor,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    trailing: selected
                        ? Icon(Icons.check_rounded,
                            color: AppColors.primary, size: 20)
                        : null,
                    onTap: () {
                      _controller.statusFilter.value = value;
                      Get.back();
                    },
                  );
                }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showNewTicketDialog() {
    final subjectController = TextEditingController();
    final messageController = TextEditingController();
    final category = 'other'.obs;
    final busy = false.obs;
    const categories = ['payment', 'safety', 'kyc', 'job', 'account', 'app', 'other'];

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.cardColor,
        title: Text(
          'ui_new_support_ticket'.tr,
          style: AppStyles.h2Of(dialogCtx).copyWith(fontSize: 18),
        ),
        content: SingleChildScrollView(
         child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Obx(() => DropdownButtonFormField<String>(
                  initialValue: category.value,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'support_category_label'.tr,
                    filled: true,
                    fillColor: dialogCtx.inputFillColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  dropdownColor: dialogCtx.cardColor,
                  items: [
                    for (final c in categories)
                      DropdownMenuItem(value: c, child: Text('support_cat_$c'.tr)),
                  ],
                  onChanged: (v) => category.value = v ?? 'other',
                )),
            const SizedBox(height: 12),
            TextField(
              controller: subjectController,
              maxLength: 120,
              style: TextStyle(color: dialogCtx.textPrimaryColor),
              decoration: InputDecoration(
                hintText: 'ui_subject_e_g_payment_issue_job_12'.tr,
                hintStyle: TextStyle(color: dialogCtx.textHintColor),
                filled: true,
                fillColor: dialogCtx.inputFillColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: dialogCtx.borderSecondary),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: dialogCtx.borderSecondary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.primary, width: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageController,
              maxLines: 3,
              maxLength: 4000,
              style: TextStyle(color: dialogCtx.textPrimaryColor),
              decoration: InputDecoration(
                hintText: 'ui_describe_your_issue'.tr,
                hintStyle: TextStyle(color: dialogCtx.textHintColor),
                filled: true,
                fillColor: dialogCtx.inputFillColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: dialogCtx.borderSecondary),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: dialogCtx.borderSecondary),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.primary, width: 1.4),
                ),
              ),
            ),
          ],
         ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'btn_cancel'.tr,
              style: TextStyle(color: dialogCtx.textSecondaryColor),
            ),
          ),
          Obx(() => ElevatedButton(
                onPressed: busy.value
                    ? null
                    : () async {
                        final subject = subjectController.text.trim();
                        final message = messageController.text.trim();
                        if (subject.length < 3) {
                          AppFeedback.error('support_subject_short'.tr);
                          return;
                        }
                        if (message.isEmpty) {
                          AppFeedback.error('ui_describe_your_issue'.tr);
                          return;
                        }
                        busy.value = true;
                        final ok = await _controller.createTicketAndSend(subject, message, category: category.value);
                        busy.value = false;
                        if (!ok) return; // the reason was shown; keep what was typed
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (mounted) _openChat();
                      },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: busy.value
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary))
                    : Text('btn_submit'.tr, style: TextStyle(color: AppColors.onPrimary)),
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'ui_support'.tr,
          style: AppStyles.h2Of(context).copyWith(fontSize: 20),
        ),
        centerTitle: true,
        actions: [
          Obx(() {
            final label = _statusLabel(_controller.statusFilter.value);
            return TextButton.icon(
              onPressed: _showFilterSheet,
              icon: Icon(Icons.tune_rounded, size: 18, color: AppColors.primary),
              label: Text(
                label,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            );
          }),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewTicketDialog,
        backgroundColor: AppColors.primary,
        child: Icon(Icons.add, color: AppColors.onPrimary),
      ),
      body: Obx(() {
        if (_controller.isLoading.value && _controller.tickets.isEmpty) {
          return SkeletonList(count: 6, itemBuilder: (_, _) => const ChatTileSkeleton());
        }

        final tickets = _controller.filteredTickets;

        if (tickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.support_agent,
                    size: 64, color: AppColors.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                Text(
                  _controller.statusFilter.value == 'all'
                      ? 'ui_no_support_tickets_yet'.tr
                      : 'ui_no_tickets_with_status'.trParams({'status': _statusLabel(_controller.statusFilter.value)}),
                  style: AppStyles.bodyMediumOf(context)
                      .copyWith(color: context.textSecondaryColor),
                ),
                const SizedBox(height: 8),
                Text(
                  'ui_tap_to_create_a_new_ticket'.tr,
                  style: AppStyles.bodySmallOf(context)
                      .copyWith(color: context.textHintColor, fontSize: 12),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: _showFilterSheet,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text('ui_change_filter'.tr),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => _controller.fetchTickets(),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: tickets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              final id = (ticket['id'] ?? ticket['_id']).toString();
              final subject =
                  (ticket['subject'] ?? 'support_inquiry_default'.tr).toString();
              final lastMessage = (ticket['lastMessage'] ?? '').toString();
              final status = (ticket['status'] ?? 'open').toString();
              final updatedAt = ticket['updatedAt'];
              final unreadByUser = ticket['unreadByUser'] == true;
              final resolved = status == 'resolved';

              return GestureDetector(
                onTap: () async {
                  await _controller.selectTicket(id);
                  if (context.mounted) {
                    _openChat();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    subject,
                                    style: AppStyles.bodyLargeOf(context)
                                        .copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: context.textPrimaryColor,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (unreadByUser)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsetsDirectional.only(start: 8),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            if (lastMessage.isNotEmpty)
                              Text(
                                lastMessage,
                                style:
                                    AppStyles.bodyMediumOf(context).copyWith(
                                  color: context.textSecondaryColor,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (resolved) ...[
                              const SizedBox(height: 6),
                              Text(
                                'ui_read_only_create_a_new_ticket_for'.tr,
                                style: AppStyles.bodySmallOf(context).copyWith(
                                  color: context.textHintColor,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatTime(updatedAt),
                            style: AppStyles.bodySmallOf(context).copyWith(
                              fontSize: 12,
                              color: context.textHintColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _statusColor(status).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _statusLabel(status),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: _statusColor(status),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
