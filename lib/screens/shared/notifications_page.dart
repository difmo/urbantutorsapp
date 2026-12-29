import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/controllers/notification_controller.dart';
import 'package:urbantutorsapp/models/notification/app_notification.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

/// Notifications of the logged-in user, for every role.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final NotificationController _n = Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : Get.put(NotificationController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _n.bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageBar('Notifications', actions: [
        Obx(() {
          final unread = _n.items.any((e) => e.isRead == 0);
          if (!unread) return const SizedBox.shrink();
          return TextButton(
            onPressed: _n.markingAll.value ? null : _n.markAll,
            child: const Text('Mark all read'),
          );
        }),
      ]),
      body: PageWidth(
        child: Obx(() {
          if (_n.isLoading.value && _n.items.isEmpty) {
            return const LoadingList();
          }
          if (_n.error.value.isNotEmpty) {
            return MessageView.error(
                message: _n.error.value, onRetry: _n.bootstrap);
          }
          return RefreshIndicator(
            onRefresh: _n.refreshAll,
            child: _n.items.isEmpty
                ? const MessageView(
                    icon: Icons.notifications_none,
                    title: 'Nothing new',
                    message: 'Updates about your account will appear here.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _n.items.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, i) {
                      final n = _n.items[i];
                      return _NotificationRow(n, onTap: () => _n.markOne(n));
                    },
                  ),
          );
        }),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow(this.item, {required this.onTap});
  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unread = item.isRead == 0;
    final raw = item.messageSentTime ?? item.messageCreatedAt ?? '';
    final date = DateTime.tryParse(raw);
    final path = item.image ?? '';
    final image = path.isEmpty || path.startsWith('http')
        ? path
        : 'https://urbantutors.pro/storage/$path';
    return Semantics(
      label: unread ? 'Unread' : null,
      child: InkWell(
        onTap: unread ? onTap : null,
        child: Container(
          color: unread ? AppColors.primarySoft.withValues(alpha: .5) : null,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6, right: 12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unread ? AppColors.primaryColor : Colors.transparent,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.message,
                        style: text.bodyMedium!.copyWith(
                            fontWeight: unread ? FontWeight.w500 : null)),
                    const SizedBox(height: 4),
                    Text(date == null ? raw : Fmt.ago(date),
                        style: text.bodySmall!.copyWith(fontSize: 12)),
                    if (image.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          image,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
