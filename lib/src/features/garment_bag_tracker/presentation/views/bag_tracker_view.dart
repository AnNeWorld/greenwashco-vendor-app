import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/widgets/app_loading_state.dart';
import 'package:greenwashco_vendor/core/widgets/app_empty_state.dart';
import '../controllers/bag_controller.dart';

class BagTrackerView extends ConsumerWidget {
  const BagTrackerView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bagControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Garment Bag Tracker'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(bagControllerProvider.notifier).fetchBags(),
          ),
        ],
      ),
      body: state.isLoading
          ? const AppLoadingState()
          : state.bags.isEmpty
              ? const AppEmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'No bag records yet',
                  subtitle: 'Bag tracking records will appear here after first pickup.',
                )
              : RefreshIndicator(
                  onRefresh: () => ref.read(bagControllerProvider.notifier).fetchBags(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.bags.length,
                    itemBuilder: (context, i) {
                      final bag = state.bags[i] as Map;
                      final customer = bag['customerId'] is Map
                          ? bag['customerId'] as Map
                          : <String, dynamic>{};
                      final name = customer['fullName'] ?? customer['name'] ?? 'Customer';
                      final issued = bag['bagsIssued'] ?? 0;
                      final returned = bag['bagsReturned'] ?? 0;
                      final outstanding = bag['bagsOutstanding'] ?? (issued - returned);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.primaryLight,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'C',
                                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _BagStat('Issued', issued, AppColors.primary),
                                        const SizedBox(width: 12),
                                        _BagStat('Returned', returned, AppColors.success),
                                        const SizedBox(width: 12),
                                        _BagStat('Out', outstanding, outstanding > 0 ? AppColors.warning : AppColors.textSecondary),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _BagStat extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _BagStat(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$count', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }
}
