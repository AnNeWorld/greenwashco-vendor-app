import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../controllers/notification_controller.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';

class NotificationView extends ConsumerWidget {
  const NotificationView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationControllerProvider);
    final controller = ref.read(notificationControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.slate100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifications',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Recent updates & alerts',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.unreadCount > 0) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: controller.markAllRead,
                      child: const Text(
                        'Mark all read',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: state.isLoading && state.notifications.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : state.notifications.isEmpty
                      ? _EmptyState()
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: controller.refresh,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            itemCount: state.notifications.length,
                            itemBuilder: (context, index) {
                              final item = state.notifications[index];
                              return _NotificationItem(
                                item: item,
                                onTap: () {
                                  if (item['isRead'] == false) {
                                    controller.markAsRead(item['_id']);
                                  }
                                },
                              ).animate().fadeIn(delay: Duration(milliseconds: index * 40)).slideX(begin: 0.05);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.slate100,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.notifications_none_rounded, size: 40, color: AppColors.slate400),
          ),
          const SizedBox(height: 20),
          const Text(
            'No notifications yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Order updates and alerts will appear here',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final dynamic item;
  final VoidCallback onTap;

  const _NotificationItem({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool isRead = item['isRead'] ?? true;
    final color = _categoryColor(item['category']);
    final icon = _categoryIcon(item['category']);

    String timeLabel = '';
    try {
      final dt = DateTime.parse(item['createdAt']?.toString() ?? '').toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) {
        timeLabel = 'just now';
      } else if (diff.inMinutes < 60) {
        timeLabel = '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        timeLabel = '${diff.inHours}h ago';
      } else {
        timeLabel = DateFormat('d MMM').format(dt);
      }
    } catch (_) {
      timeLabel = '';
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isRead ? AppColors.white : AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isRead ? AppColors.slate200 : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item['title']?.toString() ?? 'Alert',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isRead ? FontWeight.w600 : FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeLabel,
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  if ((item['message']?.toString() ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item['message'].toString(),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
            if (!isRead)
              Container(
                margin: const EdgeInsets.only(left: 8, top: 4),
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String? category) {
    switch (category) {
      case 'order': return Icons.shopping_bag_outlined;
      case 'payment': return Icons.receipt_long_outlined;
      case 'stock': return Icons.inventory_2_outlined;
      case 'customer': return Icons.people_outline_rounded;
      default: return Icons.notifications_outlined;
    }
  }

  Color _categoryColor(String? category) {
    switch (category) {
      case 'order': return AppColors.info;
      case 'payment': return AppColors.success;
      case 'stock': return AppColors.warning;
      case 'customer': return AppColors.accent;
      default: return AppColors.primary;
    }
  }
}
