import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import '../controllers/processing_board_controller.dart';
import 'package:intl/intl.dart';

class ProcessingBoardView extends ConsumerStatefulWidget {
  const ProcessingBoardView({super.key});

  @override
  ConsumerState<ProcessingBoardView> createState() => _ProcessingBoardViewState();
}

class _ProcessingBoardViewState extends ConsumerState<ProcessingBoardView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(processingBoardControllerProvider);
    final notifier = ref.read(processingBoardControllerProvider.notifier);

    // Filter items based on selected filter and search query
    final filteredItems = state.items.where((item) {
      if (item == null) return false;

      final itemSlot =
          (item['slot'] ??
                  item['shiftSlot'] ??
                  item['deliverySlot'] ??
                  item['shift'] ??
                  item['delivery_slot'] ??
                  item['time_slot'] ??
                  '')
              .toString()
              .toUpperCase();
      final matchesFilter =
          state.selectedFilter == 'ALL' ||
          (itemSlot == state.selectedFilter.toUpperCase());

      final query = state.searchQuery.toLowerCase().trim().replaceAll('#', '');
      final cleanQuery = query.replaceAll(RegExp(r'\s+'), '');

      String getCleanField(dynamic val) => (val ?? '')
          .toString()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll('#', '');

      final customerName =
          (item['customerName'] ??
                  item['name'] ??
                  item['user']?['fullName'] ??
                  item['user']?['name'] ??
                  'Guest')
              .toString()
              .toLowerCase();
      final productName = (item['productName'] ?? item['product'] ?? 'ITEM')
          .toString()
          .toLowerCase();
      final customerId = getCleanField(
        item['customerId'] ?? item['id'] ?? item['_id'] ?? item['user']?['id'],
      );

      final matchesSearch =
          query.isEmpty ||
          customerName.contains(query) ||
          productName.contains(query) ||
          customerId.contains(cleanQuery);

      return matchesFilter && matchesSearch;
    }).toList();
    final now = DateTime.now();
    final isToday =
        state.selectedDate.year == now.year &&
        state.selectedDate.month == now.month &&
        state.selectedDate.day == now.day;
    final tomorrow = now.add(const Duration(days: 1));
    final isTomorrow =
        state.selectedDate.year == tomorrow.year &&
        state.selectedDate.month == tomorrow.month &&
        state.selectedDate.day == tomorrow.day;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Sticky Header
            _buildStickyHeader(state, notifier),

            // Subtle refresh bar while re-fetching existing data
            if (state.isLoading && state.items.isNotEmpty)
              const LinearProgressIndicator(
                color: AppColors.primaryMid,
                backgroundColor: AppColors.primaryLight,
                minHeight: 2,
              ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                physics: const BouncingScrollPhysics(),
                children: [
                  const SizedBox(height: 12),

                  // Search and Date Row
                  _buildSearchAndActions(state, notifier),

                  const SizedBox(height: 20),

                  // Stats & Filters
                  _buildStatsAndFilters(state, notifier, filteredItems.length),

                  const SizedBox(height: 24),

                  // Section Title with Compact Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.calendar_month_rounded,
                              color: AppColors.primaryMid,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    isToday
                                        ? 'SCHEDULED FOR TODAY'
                                        : isTomorrow
                                        ? 'SCHEDULED FOR TOMORROW'
                                        : 'SCHEDULED FOR ${DateFormat('EEEE').format(state.selectedDate).toUpperCase()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11,
                                      color: Color(0xFF1E293B),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  if (isTomorrow) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFF0091FF,
                                        ).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'NEXT DAY',
                                        style: TextStyle(
                                          color: Color(0xFF0091FF),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isToday || isTomorrow
                                    ? DateFormat(
                                        'EEEE, d MMM',
                                      ).format(state.selectedDate)
                                    : 'Showing all scheduled deliveries',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Processing Board Content
                  if (state.isLoading && state.items.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(80),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else ...[
                    if (filteredItems.isEmpty && state.pausedItems.isEmpty)
                      _buildEmptyState(state.rawResponse)
                    else ...[
                      // Active Groups
                      ..._buildGroupedCards(
                        filteredItems,
                        state,
                        notifier,
                        isTomorrow: isTomorrow,
                      ),

                      // Paused Section
                      if (state.pausedItems.isNotEmpty) ...[
                        const SizedBox(height: 32),
                        _buildPausedSectionHeader(),
                        const SizedBox(height: 12),
                        ..._buildGroupedCards(
                          state.pausedItems,
                          state,
                          notifier,
                          isPaused: true,
                          isTomorrow: isTomorrow,
                        ),
                      ],
                    ],
                    const SizedBox(height: 40),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGroupedCards(
    List<dynamic> items,
    ProcessingBoardState state,
    ProcessingBoardController notifier, {
    bool isPaused = false,
    bool isTomorrow = false,
  }) {
    final Map<String, List<dynamic>> grouped = {};
    for (var item in items) {
      final name =
          item['customerName'] ??
          item['name'] ??
          item['user']?['fullName'] ??
          item['user']?['name'] ??
          'Guest';
      grouped.putIfAbsent(name, () => []).add(item);
    }

    return grouped.entries
        .map(
          (entry) => _buildCustomerCard(
            entry.key,
            entry.value,
            state,
            notifier,
            isPaused,
            isTomorrow,
          ),
        )
        .toList();
  }

  Widget _buildCustomerCard(
    String customerName,
    List<dynamic> items,
    ProcessingBoardState state,
    ProcessingBoardController notifier,
    bool isPaused,
    bool isTomorrow,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isPaused ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: AppRadius.xl4Br,
        border: Border.all(
          color: isPaused ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9),
        ),
        boxShadow: isPaused
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isPaused
                        ? Colors.grey.shade200
                        : AppColors.primaryMid.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      customerName[0].toUpperCase(),
                      style: TextStyle(
                        color: isPaused ? Colors.grey : AppColors.primaryMid,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    customerName.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: isPaused ? Colors.grey : const Color(0xFF1E293B),
                      letterSpacing: 0.5,
                      decoration: isPaused ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (!isPaused)
                  _buildSlotTag(
                    items.first['slot'] ?? items.first['deliverySlot'] ?? '-',
                  ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Order Items List
          ...items.map((item) {
            final id =
                item['id']?.toString() ??
                item['_id']?.toString() ??
                '${item['customerName']}_${item['productName']}';
            final isPrepped = state.preppedItemIds.contains(id);

            return _buildTaskRow(
              item,
              id,
              isPrepped,
              isPaused,
              notifier,
              isTomorrow,
            );
          }),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSlotTag(String slot) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryMid.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        slot.toUpperCase(),
        style: const TextStyle(
          color: AppColors.primaryMid,
          fontWeight: FontWeight.w900,
          fontSize: 9,
        ),
      ),
    );
  }

  Widget _buildTaskRow(
    dynamic item,
    String id,
    bool isPrepped,
    bool isPaused,
    ProcessingBoardController notifier,
    bool isTomorrow,
  ) {
    final productName = item['productName']?.toString() ?? 'ITEM';
    final qty = item['quantity'] ?? 1;

    final String statusText;
    final Color statusColor;

    if (isPaused) {
      statusText = 'Paused';
      statusColor = const Color(0xFFF43F5E);
    } else if (isTomorrow) {
      statusText = 'Predicted';
      statusColor = const Color(0xFF8B5CF6);
    } else {
      final rawStatus = (item['status'] ?? 'Pending').toString();
      final upperStatus = rawStatus.toUpperCase();
      if (upperStatus == 'PENDING') {
        statusText = 'Pending';
        statusColor = const Color(0xFFF59E0B);
      } else if (upperStatus.contains('RIDER') ||
          upperStatus.contains('ASSIGNED')) {
        statusText = 'Rider Assigned';
        statusColor = AppColors.primaryMid;
      } else if (upperStatus == 'DELIVERED' || upperStatus == 'COMPLETED') {
        statusText = 'Delivered';
        statusColor = const Color(0xFF10B981);
      } else if (upperStatus == 'OUT FOR DELIVERY') {
        statusText = 'Out For Delivery';
        statusColor = AppColors.primary;
      } else if (upperStatus == 'CANCELLED') {
        statusText = 'Cancelled';
        statusColor = const Color(0xFFEF4444);
      } else {
        statusText = rawStatus
            .split(' ')
            .map(
              (w) => w.isNotEmpty
                  ? w[0].toUpperCase() + w.substring(1).toLowerCase()
                  : '',
            )
            .join(' ');
        statusColor = const Color(0xFF64748B);
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade50, width: 1),
        ),
      ),
      child: Row(
        children: [
          _getProductIcon(productName),
          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'x$qty',
              style: const TextStyle(
                color: AppColors.primaryMid,
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 16),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _getProductIcon(String productName) {
    productName = productName.toLowerCase();
    if (productName.contains('iron') || productName.contains('dry clean')) {
      return const Icon(
        Icons.dry_cleaning_rounded,
        color: AppColors.primaryMid,
        size: 18,
      );
    } else if (productName.contains('wash')) {
      return const Icon(
        Icons.local_laundry_service_rounded,
        color: AppColors.primaryMid,
        size: 18,
      );
    }
    return const Icon(
      Icons.checkroom_rounded,
      color: Color(0xFF94A3B8),
      size: 18,
    );
  }

  // Delete old table helpers
  // Widget _buildTableHeader() => const SizedBox.shrink();
  // Widget _buildTableRow(dynamic item) => const SizedBox.shrink();

  Widget _buildStickyHeader(ProcessingBoardState state, ProcessingBoardController notifier) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 20, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                      'Processing Board',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Daily production & delivery schedule',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: Color(0xFF0EA5E9),
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'LIVE UPDATES',
                      style: TextStyle(
                        color: Color(0xFF0EA5E9),
                        fontWeight: FontWeight.w900,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndActions(
    ProcessingBoardState state,
    ProcessingBoardController notifier,
  ) {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));

    final isToday =
        state.selectedDate.year == now.year &&
        state.selectedDate.month == now.month &&
        state.selectedDate.day == now.day;

    final isTomorrow =
        state.selectedDate.year == tomorrow.year &&
        state.selectedDate.month == tomorrow.month &&
        state.selectedDate.day == tomorrow.day;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: AppRadius.xl4Br,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.1),
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: notifier.setSearchQuery,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Search by customer...',
                    hintStyle: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: Color(0xFF94A3B8),
                      size: 18,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: AppRadius.xl4Br,
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildDateOption(
                  'TODAY',
                  DateFormat('d MMM').format(now),
                  isToday,
                  () => notifier.setDate(now),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _buildDateOption(
                  'TOMORROW',
                  DateFormat('d MMM').format(tomorrow),
                  isTomorrow,
                  () => notifier.setDate(tomorrow),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateOption(
    String label,
    String date,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: AppRadius.xl4Br,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.primaryMid
                    : const Color(0xFF64748B),
                fontWeight: FontWeight.w900,
                fontSize: 9,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              date,
              style: TextStyle(
                color: isSelected
                    ? AppColors.primaryMid.withValues(alpha: 0.7)
                    : const Color(0xFF94A3B8),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsAndFilters(
    ProcessingBoardState state,
    ProcessingBoardController notifier,
    int count,
  ) {
    final filters = ['ALL', ...state.availableSlots];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Horizontal Scrollable Filters in a Grey Track
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: AppRadius.xl4Br,
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final filter = filters[index];
                final isSelected =
                    state.selectedFilter.toUpperCase() == filter.toUpperCase();
                return GestureDetector(
                  onTap: () => notifier.setFilter(filter),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.transparent,
                      borderRadius: AppRadius.xl4Br,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        filter.toUpperCase(),
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primaryMid
                              : const Color(0xFF64748B),
                          fontWeight: isSelected
                              ? FontWeight.w900
                              : FontWeight.w700,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Total Items Badge (Web Style)
        Container(
          height: 64,
          width: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppRadius.xl4Br,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL ITEMS',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B),
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primaryMid,
                size: 18,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String? rawResponse) {
    return Column(
      children: [
        const SizedBox(height: 60),
        Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade200),
        const SizedBox(height: 16),
        const Text(
          'No deliveries found',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Try changing the date or slot filter',
          style: TextStyle(color: Colors.grey, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildPausedSectionHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.pause_circle_filled_rounded,
            color: Color(0xFFF43F5E),
            size: 20,
          ),
          const SizedBox(width: 8),
          const Text(
            'PAUSED OR VACATION ORDERS',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 11,
              color: Color(0xFFF43F5E),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // Widget _buildPausedTableRow(dynamic item) {
  //   return Container(
  //     margin: const EdgeInsets.only(bottom: 10),
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: const Color(0xFFFFF1F2).withOpacity(0.5),
  //       borderRadius: BorderRadius.circular(14),
  //       border: Border.all(color: const Color(0xFFFECDD3)),
  //     ),
  //     child: Row(
  //       children: [
  //         Expanded(
  //           flex: 3,
  //           child: Text(
  //             item['customerName'] ??
  //                 item['name'] ??
  //                 item['user']?['fullName'] ??
  //                 item['user']?['name'] ??
  //                 'Guest',
  //             style: const TextStyle(
  //               fontWeight: FontWeight.w700,
  //               fontSize: 12,
  //               color: Color(0xFF9F1239),
  //             ),
  //           ),
  //         ),
  //         Expanded(
  //           flex: 4,
  //           child: Text(
  //             item['productName'] ?? 'Laundry Service Pack',
  //             style: const TextStyle(fontSize: 11, color: Color(0xFFBE123C)),
  //           ),
  //         ),
  //         Expanded(
  //           flex: 1,
  //           child: Center(
  //             child: Text(
  //               '${item['quantity'] ?? 1}',
  //               style: const TextStyle(
  //                 color: Color(0xFF9F1239),
  //                 fontWeight: FontWeight.w900,
  //                 fontSize: 12,
  //               ),
  //             ),
  //           ),
  //         ),
  //         Expanded(
  //           flex: 2,
  //           child: Align(
  //             alignment: Alignment.centerRight,
  //             child: Container(
  //               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  //               decoration: BoxDecoration(
  //                 color: Colors.white70,
  //                 borderRadius: BorderRadius.circular(6),
  //               ),
  //               child: const Text(
  //                 'PAUSED',
  //                 style: TextStyle(
  //                   color: Color(0xFF9F1239),
  //                   fontWeight: FontWeight.w900,
  //                   fontSize: 8,
  //                 ),
  //               ),
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
}

// extension on Widget {
//   Widget get textAlignRight =>
//       Align(alignment: Alignment.centerRight, child: this);
// }
