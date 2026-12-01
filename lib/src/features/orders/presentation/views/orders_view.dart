import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/orders_controller.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';
import '../../../riders/presentation/controllers/rider_controller.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
// import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/subscribed_customers_sheet.dart';
import 'package:greenwashco_vendor/core/utils/order_item_display.dart';

class OrdersView extends ConsumerStatefulWidget {
  const OrdersView({super.key});

  @override
  ConsumerState<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends ConsumerState<OrdersView>
    with SingleTickerProviderStateMixin {
  late AnimationController _blinkController;
  late Animation<double> _blinkAnimation;
  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _blinkAnimation = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersControllerProvider);
    final notifier = ref.read(ordersControllerProvider.notifier);

    ref.listen<OrdersState>(ordersControllerProvider, (previous, next) {
      if (next.statusUpdateMessage != null &&
          next.statusUpdateMessage != previous?.statusUpdateMessage) {
        AppSnackBar.show(context, next.statusUpdateMessage!);
      }
    });

    final filteredOrders = state.orders.where((order) {
      final orderMap = order as Map<String, dynamic>;
      final rawStatus = (orderMap['status'] ?? '').toString();
      final matchesFilter =
          state.selectedFilter == 'All' ||
          (state.selectedFilter == 'Pickup Queue' &&
              ['Pending', 'Pickup Scheduled', 'Pickup Assigned'].contains(rawStatus)) ||
          (state.selectedFilter == 'In Processing' &&
              ['Picked Up', 'Received at Shop', 'Washing', 'Drying', 'Ironing'].contains(rawStatus)) ||
          (state.selectedFilter == 'Ready' &&
              ['Packed', 'Ready', 'Out for Delivery'].contains(rawStatus)) ||
          (state.selectedFilter == 'History' &&
              ['Delivered', 'Completed', 'Cancelled'].contains(rawStatus));

      final query = state.searchQuery.toLowerCase().trim().replaceAll('#', '');
      final cleanQuery = query.replaceAll(RegExp(r'\s+'), '');

      String getCleanField(dynamic val) => (val ?? '')
          .toString()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), '')
          .replaceAll('#', '');

      final orderId = getCleanField(orderMap['_id'] ?? orderMap['id']);
      final productName = (orderMap['product'] ?? '').toString().toLowerCase();
      final customerName =
          (orderMap['user']?['fullName'] ??
                  orderMap['user']?['name'] ??
                  orderMap['customer']?['fullName'] ??
                  orderMap['customer']?['name'] ??
                  orderMap['fullName'] ??
                  orderMap['customerName'] ??
                  orderMap['name'] ??
                  'Guest')
              .toString()
              .toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          orderId.contains(cleanQuery) ||
          productName.contains(query) ||
          customerName.contains(query);

      final statusMatch = (() {
        if (state.statusFilter == 'All') return true;
        final s = (orderMap['status'] ?? '').toString();
        if (state.statusFilter == 'Pending') {
          return !['Completed', 'Delivered', 'Cancelled'].contains(s);
        }
        if (state.statusFilter == 'Done') {
          return s == 'Completed' || s == 'Delivered';
        }
        if (state.statusFilter == 'Delivery') {
          return s == 'Out for Delivery' || s == 'Ready';
        }
        return true;
      })();

      return matchesFilter && matchesSearch && statusMatch;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: const BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () =>
                            ref.read(mainNavIndexProvider.notifier).setIndex(0),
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
                              'Orders',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                letterSpacing: -0.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Manage your orders',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildAutoProcessButton(state, notifier),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildStatsCards(state, notifier),
                  const SizedBox(height: 14),
                  _buildFilterChips(state, notifier),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            Expanded(
              child: state.isLoading && state.orders.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: notifier.refresh,
                      color: AppColors.primary,
                      child: state.error != null && state.orders.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.6,
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.error_outline,
                                            size: 48,
                                            color: AppColors.error,
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            state.error!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          ElevatedButton(
                                            onPressed: notifier.refresh,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.primary,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            child: const Text('Try Again'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : filteredOrders.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.6,
                                  child: _buildEmptyState(),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                12,
                              ),
                              itemCount: filteredOrders.length,
                              itemBuilder: (context, index) {
                                final order = filteredOrders[index];
                                final id = (order['_id'] ?? order['id'] ?? '')
                                    .toString();
                                return _buildOrderCard(order, id);
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(dynamic order, String id) {
    final apiOrderId = (order['orderId'] ?? order['orderNumber'] ?? id)
        .toString();
    final displayId = apiOrderId != id && apiOrderId.isNotEmpty
        ? apiOrderId
        : (id.length > 8 ? id.substring(id.length - 8) : id);

    final status = (order['status'] ?? 'PENDING').toString().toUpperCase();

    final cName =
        (order['user']?['fullName'] ??
                order['user']?['name'] ??
                order['customer']?['fullName'] ??
                order['customer']?['name'] ??
                order['customerName'] ??
                order['fullName'] ??
                order['name'] ??
                'Guest')
            .toString();

    final cPhone = (() {
      for (final src in [order['user'], order['customer']]) {
        if (src is Map) {
          final p = src['phone'] ?? src['phoneNumber'] ?? src['mobile'];
          if (p != null && p.toString().isNotEmpty) return p.toString();
        }
      }
      return (order['phone'] ?? order['customerPhone'] ?? '').toString();
    })();

    String address = '';
    final rawAddr = order['deliveryAddress'] ?? order['address'];
    if (rawAddr is String && rawAddr.isNotEmpty) {
      address = rawAddr;
    } else if (rawAddr is Map) {
      final joined = [
        rawAddr['address'],
        rawAddr['street'],
        rawAddr['area'],
        rawAddr['city'],
        rawAddr['state'],
      ].where((e) => e != null && e.toString().isNotEmpty).join(', ');
      address = joined.isNotEmpty
          ? joined
          : (rawAddr['line1'] ?? '').toString();
    }

    String itemsSummary = '';
    final items = order['items'];
    if (items is List && items.isNotEmpty) {
      itemsSummary = items
          .map(
            (i) =>
                '${i['quantity'] ?? 1}× ${getItemDisplayName(i)}',
          )
          .join(', ');
    } else if (order['product'] is Map) {
      itemsSummary =
          '${order['quantity'] ?? 1}× ${order['product']['name'] ?? 'Item'}';
    } else if (order['product'] is String &&
        (order['product'] as String).isNotEmpty) {
      itemsSummary = '${order['quantity'] ?? 1}× ${order['product']}';
    }

    // ── Bottle calculations ──────────────────────────────────────────────────
    // Total bottles ordered (sum of all item quantities — every item in this
    // app is a water jar, but we guard with requiresBottleDeposit when possible)
    int totalBottlesOrdered = 0;
    if (items is List && items.isNotEmpty) {
      for (final item in items) {
        final product = item['product'];
        // If the product has requiresBottleDeposit explicitly set to false,
        // skip it; otherwise count it (default: all jars need a bottle).
        final needsDeposit = product is Map
            ? (product['requiresBottleDeposit'] != false)
            : true;
        if (needsDeposit) {
          totalBottlesOrdered +=
              int.tryParse((item['quantity'] ?? 1).toString()) ?? 1;
        }
      }
    }

    // Customer is returning some empties?
    final bool hasEmptyBottles = order['hasEmptyBottles'] == true ||
        order['hasEmptyBottles'].toString() == 'true';
    final int returnedBottles = hasEmptyBottles
        ? (int.tryParse((order['returnedBottlesCount'] ?? 0).toString()) ?? 0)
        : 0;

    // New bottles to load on the van = total ordered - those being swapped
    final int newBottlesToTake =
        (totalBottlesOrdered - returnedBottles).clamp(0, totalBottlesOrdered);
    // Bottles being swapped/replaced (customer hands back an empty, gets a full)
    final int replaceableBottles = returnedBottles.clamp(0, totalBottlesOrdered);

    // Show the strip only when there is at least one bottle in this order
    final bool showBottleInfo = totalBottlesOrdered > 0;

    final slot = (order['slot'] ?? order['deliverySlot'] ?? '').toString();

    // Date formatting
    String dateStr = '';
    try {
      final d = DateTime.parse(
        (order['createdAt'] ?? order['date'] ?? '').toString(),
      ).toLocal();
      final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
      final ampm = d.hour >= 12 ? 'pm' : 'am';
      dateStr =
          '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}, $h:${d.minute.toString().padLeft(2, '0')} $ampm';
    } catch (_) {}

    final paymentStatus = (order['paymentStatus'] ?? 'Due').toString();
    final bool isPaid = paymentStatus.toUpperCase() == 'PAID';
    final orderType = (order['orderType'] ?? '').toString();
    final bool isSub = orderType == 'Subscription';
    final bool isManual = orderType.toLowerCase() == 'manual';

    double itemsSum = 0;
    if (items is List && items.isNotEmpty) {
      for (final item in items) {
        itemsSum += double.tryParse((item['price'] ?? 0).toString()) ?? 0.0;
      }
    }

    double totalAmt = itemsSum;
    if (itemsSum > 0) {
      totalAmt += double.tryParse((order['deliveryFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['bottleDepositFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['floorChargeFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['weatherSurgeFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['nightSurgeFee'] ?? 0).toString()) ?? 0.0;
    } else {
      for (final key in [
        'price',
        'totalAmount',
        'amount',
        'total',
        'grandTotal',
      ]) {
        final v = order[key];
        if (v != null) {
          final d = double.tryParse(v.toString());
          if (d != null && d > 0) {
            totalAmt = d;
            break;
          }
        }
      }
    }

    Color statusColor;
    Color statusBg;
    switch (status) {
      case 'DELIVERED':
      case 'COMPLETED':
        statusColor = AppColors.statusDelivered;
        statusBg = AppColors.successLight;
        break;
      case 'CANCELLED':
      case 'REJECTED':
        statusColor = AppColors.statusCancelled;
        statusBg = AppColors.errorLight;
        break;
      case 'PENDING':
        statusColor = AppColors.warning;
        statusBg = AppColors.warningLight;
        break;
      case 'ACCEPTED':
        statusColor = AppColors.primary;
        statusBg = AppColors.primaryLight;
        break;
      case 'OUT FOR DELIVERY':
      case 'SHIPPED':
        statusColor = AppColors.statusDelivering;
        statusBg = AppColors.statusDelivering.withValues(alpha: 0.1);
        break;
      default:
        statusColor = AppColors.primaryMid;
        statusBg = AppColors.primaryMid.withValues(alpha: 0.1);
    }

    final typeLabel = isSub
        ? 'SUBSCRIPTION'
        : isManual
        ? 'MANUAL'
        : 'ONE-OFF';
    final typeColor = isSub
        ? AppColors.primaryMid
        : isManual
        ? AppColors.warning
        : AppColors.primary;
    final typeBg = isSub
        ? AppColors.primaryMid.withValues(alpha: 0.1)
        : isManual
        ? AppColors.warning.withValues(alpha: 0.12)
        : AppColors.primaryLight;

    return GestureDetector(
      onTap: () => SafeNav.push(
        context,
        MaterialPageRoute(
          settings: RouteSettings(name: 'OrderDetailPage_$id'),
          builder: (_) =>
              _OrderDetailPage(order: order, id: id, apiOrderId: apiOrderId),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.slate100),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top row: Order ID + type + status ──────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: typeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isSub
                          ? Icons.repeat_rounded
                          : isManual
                          ? Icons.edit_note_rounded
                          : Icons.shopping_bag_outlined,
                      size: 16,
                      color: typeColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            '#$displayId',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: typeBg,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            typeLabel,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: typeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      status.isEmpty ? 'PENDING' : status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // ── Info rows ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left column: customer + address + items
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _infoRow(Icons.person_rounded, cName, bold: true),
                        if (cPhone.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _infoRow(Icons.phone_rounded, cPhone),
                        ],
                        if (itemsSummary.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _infoRow(Icons.inventory_2_outlined, itemsSummary),
                        ],
                        if (address.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _infoRow(Icons.location_on_outlined, address),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Right column: slot + date + price + payment
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (slot.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 10,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                slot,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (dateStr.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        '₹${totalAmt.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isPaid
                              ? AppColors.successLight
                              : AppColors.warningLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          paymentStatus,
                          style: TextStyle(
                            color: isPaid
                                ? AppColors.success
                                : AppColors.warning,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Bottle Info Strip ────────────────────────────────────────
            if (showBottleInfo) ...[
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                child: Row(
                  children: [
                    // Label
                    const Icon(
                      Icons.local_laundry_service_rounded,
                      size: 11,
                      color: Color(0xFF0288D1),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Bottles:',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0288D1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // NEW bottles chip
                    _bottleChip(
                      icon: Icons.add_circle_outline_rounded,
                      label: 'New',
                      count: newBottlesToTake,
                      bg: const Color(0xFFE3F2FD),
                      fg: const Color(0xFF0277BD),
                    ),
                    if (replaceableBottles > 0) ...[
                      const SizedBox(width: 6),
                      // REPLACEABLE (empty exchange) chip
                      _bottleChip(
                        icon: Icons.recycling_rounded,
                        label: 'Exchange',
                        count: replaceableBottles,
                        bg: const Color(0xFFE8F5E9),
                        fg: const Color(0xFF2E7D32),
                      ),
                    ],
                    const Spacer(),
                    // Total bottles reminder
                    Text(
                      '$totalBottlesOrdered jar${totalBottlesOrdered == 1 ? '' : 's'} total',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF78909C),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Compact pill chip used in the bottle strip.
  Widget _bottleChip({
    required IconData icon,
    required String label,
    required int count,
    required Color bg,
    required Color fg,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
            Text(
              '$count $label',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      );

  Widget _infoRow(IconData icon, String text, {bool bold = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 11, color: AppColors.slate400),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    ],
  );

  // Widget _buildDetailItem(
  //   IconData icon,
  //   String label,
  //   String value, {
  //   Color? color,
  // }) {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Text(
  //         label,
  //         style: const TextStyle(
  //           color: AppColors.textMuted,
  //           fontSize: 11,
  //           fontWeight: FontWeight.w500,
  //         ),
  //       ),
  //       const SizedBox(height: 6),
  //       Row(
  //         children: [
  //           Icon(icon, size: 14, color: color ?? AppColors.primaryMid),
  //           const SizedBox(width: 6),
  //           Expanded(
  //             child: Text(
  //               value,
  //               style: TextStyle(
  //                 fontSize: 13,
  //                 fontWeight: FontWeight.w700,
  //                 color: color ?? AppColors.textPrimary,
  //               ),
  //             ),
  //           ),
  //         ],
  //       ),
  //     ],
  //   );
  // }

  // Widget _buildStatusBadge(String status) {
  //   Color color;
  //   switch (status) {
  //     case 'PENDING':
  //       color = AppColors.statusPending;
  //       break;
  //     case 'ACCEPTED':
  //     case 'RIDER ASSIGNED':
  //       color = AppColors.statusAccepted;
  //       break;
  //     case 'PROCESSED':
  //       color = AppColors.statusProcessing;
  //       break;
  //     case 'COMPLETED':
  //     case 'DELIVERED':
  //       color = AppColors.statusDelivered;
  //       break;
  //     case 'CANCELLED':
  //       color = AppColors.statusCancelled;
  //       break;
  //     default:
  //       color = AppColors.slate500;
  //   }

  //   return Container(
  //     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  //     decoration: BoxDecoration(
  //       color: color.withValues(alpha: 0.1),
  //       borderRadius: BorderRadius.circular(8),
  //     ),
  //     child: Text(
  //       status,
  //       style: TextStyle(
  //         color: color,
  //         fontSize: 9,
  //         fontWeight: FontWeight.w800,
  //         letterSpacing: 0.3,
  //       ),
  //     ),
  //   );
  // }

  // Future<void> _printInvoice(dynamic order, String id) async {
  //   final status = (order['status'] ?? 'PENDING').toString().toUpperCase();
  //   final shortId = id.substring(id.length > 8 ? id.length - 8 : 0);
  //   final price = order['price'] ?? '0';
  //   final paymentStatus = (order['paymentStatus'] ?? 'Due').toString();
  //   final paymentMethod = (order['paymentMethod'] ?? 'COD').toString();
  //   final customerName =
  //       (order['user']?['fullName'] ??
  //               order['user']?['name'] ??
  //               order['customer']?['fullName'] ??
  //               order['customer']?['name'] ??
  //               order['customerName'] ??
  //               order['fullName'] ??
  //               order['name'] ??
  //               'Guest Customer')
  //           .toString()
  //           .toUpperCase();
  //   final customerPhone = (order['user']?['phone'] ?? 'No Contact').toString();
  //   final deliveryAddress =
  //       (order['deliveryAddress']?['address'] ?? 'No Address Provided')
  //           .toString();
  //   final riderName = (order['rider']?['name'] ?? 'Not Assigned')
  //       .toString()
  //       .toUpperCase();
  //   final productName = order['product'] is String
  //       ? order['product']
  //       : (order['product']?['name'] ?? 'Laundry Service');
  //   final date = order['date'] ?? 'N/A';
  //   final quantity = (order['quantity'] ?? order['qty'] ?? 1).toString();

  //   await Printing.layoutPdf(
  //     onLayout: (PdfPageFormat format) async {
  //       final doc = pw.Document();
  //       final font = await PdfGoogleFonts.robotoRegular();
  //       final boldFont = await PdfGoogleFonts.robotoBold();

  //       doc.addPage(
  //         pw.Page(
  //           pageFormat: format,
  //           theme: pw.ThemeData.withFont(base: font, bold: boldFont),
  //           build: (pw.Context context) {
  //             return pw.Padding(
  //               padding: const pw.EdgeInsets.all(20),
  //               child: pw.Column(
  //                 crossAxisAlignment: pw.CrossAxisAlignment.start,
  //                 children: [
  //                   pw.Row(
  //                     mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
  //                     children: [
  //                       pw.Column(
  //                         crossAxisAlignment: pw.CrossAxisAlignment.start,
  //                         children: [
  //                           pw.Text(
  //                             'GreenWashCo INVOICE',
  //                             style: pw.TextStyle(
  //                               fontSize: 24,
  //                               fontWeight: pw.FontWeight.bold,
  //                               color: PdfColors.blue600,
  //                             ),
  //                           ),
  //                           pw.SizedBox(height: 4),
  //                           pw.Text(
  //                             'Order #$shortId',
  //                             style: pw.TextStyle(
  //                               fontSize: 16,
  //                               fontWeight: pw.FontWeight.bold,
  //                               color: PdfColors.grey700,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                       pw.Column(
  //                         crossAxisAlignment: pw.CrossAxisAlignment.end,
  //                         children: [
  //                           pw.Text(
  //                             'DATE',
  //                             style: const pw.TextStyle(
  //                               fontSize: 10,
  //                               color: PdfColors.grey500,
  //                             ),
  //                           ),
  //                           pw.Text(
  //                             date,
  //                             style: pw.TextStyle(
  //                               fontWeight: pw.FontWeight.bold,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ],
  //                   ),
  //                   pw.SizedBox(height: 20),
  //                   pw.Divider(thickness: 1, color: PdfColors.grey300),
  //                   pw.SizedBox(height: 20),
  //                   pw.Row(
  //                     crossAxisAlignment: pw.CrossAxisAlignment.start,
  //                     children: [
  //                       pw.Expanded(
  //                         child: pw.Column(
  //                           crossAxisAlignment: pw.CrossAxisAlignment.start,
  //                           children: [
  //                             pw.Text(
  //                               'BILLED TO:',
  //                               style: pw.TextStyle(
  //                                 fontSize: 10,
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 color: PdfColors.blue700,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 6),
  //                             pw.Text(
  //                               customerName,
  //                               style: pw.TextStyle(
  //                                 fontSize: 14,
  //                                 fontWeight: pw.FontWeight.bold,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 4),
  //                             pw.Text(
  //                               'Phone: $customerPhone',
  //                               style: const pw.TextStyle(
  //                                 fontSize: 11,
  //                                 color: PdfColors.grey700,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 4),
  //                             pw.Text(
  //                               'Address: $deliveryAddress',
  //                               style: const pw.TextStyle(
  //                                 fontSize: 11,
  //                                 color: PdfColors.grey700,
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                       ),
  //                       pw.SizedBox(width: 20),
  //                       pw.Expanded(
  //                         child: pw.Column(
  //                           crossAxisAlignment: pw.CrossAxisAlignment.start,
  //                           children: [
  //                             pw.Text(
  //                               'ORDER DETAILS:',
  //                               style: pw.TextStyle(
  //                                 fontSize: 10,
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 color: PdfColors.blue700,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 6),
  //                             pw.Text(
  //                               'Status: $status',
  //                               style: pw.TextStyle(
  //                                 fontSize: 11,
  //                                 fontWeight: pw.FontWeight.bold,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 4),
  //                             pw.Text(
  //                               'Payment: $paymentMethod ($paymentStatus)',
  //                               style: const pw.TextStyle(
  //                                 fontSize: 11,
  //                                 color: PdfColors.grey700,
  //                               ),
  //                             ),
  //                             pw.SizedBox(height: 4),
  //                             pw.Text(
  //                               'Delivery Partner: $riderName',
  //                               style: const pw.TextStyle(
  //                                 fontSize: 11,
  //                                 color: PdfColors.grey700,
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                       ),
  //                     ],
  //                   ),
  //                   pw.SizedBox(height: 30),
  //                   pw.Table(
  //                     border: const pw.TableBorder(
  //                       bottom: pw.BorderSide(color: PdfColors.grey300),
  //                       horizontalInside: pw.BorderSide(
  //                         color: PdfColors.grey200,
  //                       ),
  //                     ),
  //                     children: [
  //                       pw.TableRow(
  //                         decoration: const pw.BoxDecoration(
  //                           color: PdfColors.grey100,
  //                         ),
  //                         children: [
  //                           pw.Padding(
  //                             padding: const pw.EdgeInsets.all(10),
  //                             child: pw.Text(
  //                               'ITEM DESCRIPTION',
  //                               style: pw.TextStyle(
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 fontSize: 10,
  //                               ),
  //                             ),
  //                           ),
  //                           pw.Padding(
  //                             padding: const pw.EdgeInsets.all(10),
  //                             child: pw.Text(
  //                               'QTY',
  //                               textAlign: pw.TextAlign.center,
  //                               style: pw.TextStyle(
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 fontSize: 10,
  //                               ),
  //                             ),
  //                           ),
  //                           pw.Padding(
  //                             padding: const pw.EdgeInsets.all(10),
  //                             child: pw.Text(
  //                               'PRICE',
  //                               textAlign: pw.TextAlign.right,
  //                               style: pw.TextStyle(
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 fontSize: 10,
  //                               ),
  //                             ),
  //                           ),
  //                           pw.Padding(
  //                             padding: const pw.EdgeInsets.all(10),
  //                             child: pw.Text(
  //                               'TOTAL',
  //                               textAlign: pw.TextAlign.right,
  //                               style: pw.TextStyle(
  //                                 fontWeight: pw.FontWeight.bold,
  //                                 fontSize: 10,
  //                               ),
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                       if (order['items'] != null &&
  //                           order['items'] is List &&
  //                           (order['items'] as List).isNotEmpty)
  //                         ...((order['items'] as List).map((item) {
  //                           final itemPrice =
  //                               item['price'] ?? item['amount'] ?? price;
  //                           final itemQty =
  //                               item['quantity'] ?? item['qty'] ?? '1';
  //                           final itemName =
  //                               item['productName'] ??
  //                               item['name'] ??
  //                               item['product'] ??
  //                               'Item';
  //                           final itemTotal =
  //                               (double.tryParse(itemPrice.toString()) ?? 0.0) *
  //                               (int.tryParse(itemQty.toString()) ?? 1);
  //                           return pw.TableRow(
  //                             children: [
  //                               pw.Padding(
  //                                 padding: const pw.EdgeInsets.all(10),
  //                                 child: pw.Text(
  //                                   itemName.toString(),
  //                                   style: const pw.TextStyle(fontSize: 11),
  //                                 ),
  //                               ),
  //                               pw.Padding(
  //                                 padding: const pw.EdgeInsets.all(10),
  //                                 child: pw.Text(
  //                                   itemQty.toString(),
  //                                   textAlign: pw.TextAlign.center,
  //                                   style: const pw.TextStyle(fontSize: 11),
  //                                 ),
  //                               ),
  //                               pw.Padding(
  //                                 padding: const pw.EdgeInsets.all(10),
  //                                 child: pw.Text(
  //                                   '₹$itemPrice',
  //                                   textAlign: pw.TextAlign.right,
  //                                   style: const pw.TextStyle(fontSize: 11),
  //                                 ),
  //                               ),
  //                               pw.Padding(
  //                                 padding: const pw.EdgeInsets.all(10),
  //                                 child: pw.Text(
  //                                   '₹$itemTotal',
  //                                   textAlign: pw.TextAlign.right,
  //                                   style: pw.TextStyle(
  //                                     fontWeight: pw.FontWeight.bold,
  //                                     fontSize: 11,
  //                                   ),
  //                                 ),
  //                               ),
  //                             ],
  //                           );
  //                         }).toList())
  //                       else
  //                         pw.TableRow(
  //                           children: [
  //                             pw.Padding(
  //                               padding: const pw.EdgeInsets.all(10),
  //                               child: pw.Text(
  //                                 productName,
  //                                 style: const pw.TextStyle(fontSize: 11),
  //                               ),
  //                             ),
  //                             pw.Padding(
  //                               padding: const pw.EdgeInsets.all(10),
  //                               child: pw.Text(
  //                                 quantity,
  //                                 textAlign: pw.TextAlign.center,
  //                                 style: const pw.TextStyle(fontSize: 11),
  //                               ),
  //                             ),
  //                             pw.Padding(
  //                               padding: const pw.EdgeInsets.all(10),
  //                               child: pw.Text(
  //                                 '₹$price',
  //                                 textAlign: pw.TextAlign.right,
  //                                 style: const pw.TextStyle(fontSize: 11),
  //                               ),
  //                             ),
  //                             pw.Padding(
  //                               padding: const pw.EdgeInsets.all(10),
  //                               child: pw.Text(
  //                                 '₹$price',
  //                                 textAlign: pw.TextAlign.right,
  //                                 style: pw.TextStyle(
  //                                   fontWeight: pw.FontWeight.bold,
  //                                   fontSize: 11,
  //                                 ),
  //                               ),
  //                             ),
  //                           ],
  //                         ),
  //                     ],
  //                   ),
  //                   pw.SizedBox(height: 20),
  //                   pw.Row(
  //                     mainAxisAlignment: pw.MainAxisAlignment.end,
  //                     children: [
  //                       pw.Column(
  //                         crossAxisAlignment: pw.CrossAxisAlignment.end,
  //                         children: [
  //                           pw.Row(
  //                             children: [
  //                               pw.Text(
  //                                 'GRAND TOTAL: ',
  //                                 style: pw.TextStyle(
  //                                   fontSize: 14,
  //                                   fontWeight: pw.FontWeight.bold,
  //                                 ),
  //                               ),
  //                               pw.Text(
  //                                 '₹$price',
  //                                 style: pw.TextStyle(
  //                                   fontSize: 18,
  //                                   fontWeight: pw.FontWeight.bold,
  //                                   color: PdfColors.blue700,
  //                                 ),
  //                               ),
  //                             ],
  //                           ),
  //                           pw.SizedBox(height: 4),
  //                           pw.Text(
  //                             'Inclusive of GST',
  //                             style: const pw.TextStyle(
  //                               fontSize: 9,
  //                               color: PdfColors.grey500,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ],
  //                   ),
  //                   pw.Spacer(),
  //                   pw.Center(
  //                     child: pw.Column(
  //                       children: [
  //                         pw.Text(
  //                           'Thank you for your business!',
  //                           style: pw.TextStyle(
  //                             fontSize: 12,
  //                             fontStyle: pw.FontStyle.italic,
  //                             color: PdfColors.grey600,
  //                           ),
  //                         ),
  //                         pw.SizedBox(height: 4),
  //                         pw.Text(
  //                           'GreenWashCo - Premium Water Delivery Service',
  //                           style: const pw.TextStyle(
  //                             fontSize: 10,
  //                             color: PdfColors.grey500,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             );
  //           },
  //         ),
  //       );

  //       return doc.save();
  //     },
  //   );
  // }

  // void _showOrderDetailsDialog(dynamic order, String id) {
  //   final status = (order['status'] ?? 'PENDING').toString().toUpperCase();
  //   final shortId = id.substring(id.length > 8 ? id.length - 8 : 0);
  //   final price = order['price'] ?? '0';
  //   final paymentStatus = (order['paymentStatus'] ?? 'Due').toString();
  //   final paymentMethod = (order['paymentMethod'] ?? 'COD').toString();

  //   SafeNav.showGenDlg(
  //     context,
  //     key: 'OrderDetailsDialog_$id',
  //     barrierDismissible: true,
  //     barrierLabel: 'Order Details',
  //     transitionDuration: const Duration(milliseconds: 350),
  //     pageBuilder: (context, anim1, anim2) {
  //       return Scaffold(
  //         backgroundColor: Colors.black.withValues(alpha: 0.5),
  //         body: Center(
  //           child: Container(
  //             width: MediaQuery.of(context).size.width * 0.95,
  //             constraints: BoxConstraints(
  //               maxHeight: MediaQuery.of(context).size.height * 0.9,
  //             ),
  //             decoration: BoxDecoration(
  //               color: AppColors.white,
  //               borderRadius: BorderRadius.circular(28),
  //             ),
  //             child: ClipRRect(
  //               borderRadius: BorderRadius.circular(28),
  //               child: Column(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   // Dialog header
  //                   Container(
  //                     padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
  //                     color: AppColors.slate50,
  //                     child: Row(
  //                       children: [
  //                         Container(
  //                           padding: const EdgeInsets.all(10),
  //                           decoration: BoxDecoration(
  //                             color: AppColors.primaryMid.withValues(
  //                               alpha: 0.1,
  //                             ),
  //                             borderRadius: BorderRadius.circular(12),
  //                           ),
  //                           child: const Icon(
  //                             Icons.receipt_long_rounded,
  //                             color: AppColors.primaryMid,
  //                             size: 22,
  //                           ),
  //                         ),
  //                         const SizedBox(width: 14),
  //                         Expanded(
  //                           child: Column(
  //                             crossAxisAlignment: CrossAxisAlignment.start,
  //                             children: [
  //                               Text(
  //                                 'Order #$shortId',
  //                                 style: const TextStyle(
  //                                   fontSize: 18,
  //                                   fontWeight: FontWeight.w800,
  //                                   color: AppColors.textPrimary,
  //                                   letterSpacing: -0.5,
  //                                 ),
  //                               ),
  //                               Text(
  //                                 order['date'] ?? 'N/A',
  //                                 style: const TextStyle(
  //                                   fontSize: 12,
  //                                   color: AppColors.textSecondary,
  //                                   fontWeight: FontWeight.w500,
  //                                 ),
  //                               ),
  //                             ],
  //                           ),
  //                         ),
  //                         IconButton(
  //                           onPressed: () => Navigator.pop(context),
  //                           icon: const Icon(
  //                             Icons.close_rounded,
  //                             color: AppColors.slate400,
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),

  //                   Flexible(
  //                     child: SingleChildScrollView(
  //                       padding: const EdgeInsets.all(20),
  //                       child: Column(
  //                         crossAxisAlignment: CrossAxisAlignment.start,
  //                         children: [
  //                           // Status & payment bar
  //                           Container(
  //                             padding: const EdgeInsets.symmetric(
  //                               horizontal: 16,
  //                               vertical: 12,
  //                             ),
  //                             decoration: BoxDecoration(
  //                               color: AppColors.slate100,
  //                               borderRadius: BorderRadius.circular(14),
  //                             ),
  //                             child: Row(
  //                               mainAxisAlignment:
  //                                   MainAxisAlignment.spaceBetween,
  //                               children: [
  //                                 Row(
  //                                   children: [
  //                                     const Icon(
  //                                       Icons.check_circle_rounded,
  //                                       size: 16,
  //                                       color: AppColors.success,
  //                                     ),
  //                                     const SizedBox(width: 8),
  //                                     Text(
  //                                       status,
  //                                       style: const TextStyle(
  //                                         color: AppColors.success,
  //                                         fontWeight: FontWeight.w700,
  //                                         fontSize: 12,
  //                                       ),
  //                                     ),
  //                                   ],
  //                                 ),
  //                                 Text(
  //                                   '$paymentMethod · $paymentStatus',
  //                                   style: const TextStyle(
  //                                     color: AppColors.textPrimary,
  //                                     fontWeight: FontWeight.w600,
  //                                     fontSize: 12,
  //                                   ),
  //                                 ),
  //                               ],
  //                             ),
  //                           ),
  //                           const SizedBox(height: 20),

  //                           _buildInvoiceSection('Customer & delivery', [
  //                             _buildInfoRow(
  //                               Icons.person_rounded,
  //                               (order['user']?['fullName'] ??
  //                                       order['user']?['name'] ??
  //                                       order['customer']?['fullName'] ??
  //                                       order['customer']?['name'] ??
  //                                       order['customerName'] ??
  //                                       order['fullName'] ??
  //                                       order['name'] ??
  //                                       'Guest Customer')
  //                                   .toString(),
  //                             ),
  //                             _buildInfoRow(
  //                               Icons.phone_iphone_rounded,
  //                               (order['user']?['phone'] ?? 'No contact')
  //                                   .toString(),
  //                             ),
  //                             _buildInfoRow(
  //                               Icons.location_on_rounded,
  //                               (order['deliveryAddress']?['address'] ??
  //                                       'No address provided')
  //                                   .toString(),
  //                             ),
  //                           ]),
  //                           const SizedBox(height: 20),

  //                           _buildInvoiceSection('Assigned rider', [
  //                             Row(
  //                               children: [
  //                                 Container(
  //                                   padding: const EdgeInsets.all(10),
  //                                   decoration: BoxDecoration(
  //                                     color: AppColors.primaryMid.withValues(
  //                                       alpha: 0.1,
  //                                     ),
  //                                     shape: BoxShape.circle,
  //                                   ),
  //                                   child: const Icon(
  //                                     Icons.moped_rounded,
  //                                     color: AppColors.primaryMid,
  //                                     size: 18,
  //                                   ),
  //                                 ),
  //                                 const SizedBox(width: 12),
  //                                 Expanded(
  //                                   child: Column(
  //                                     crossAxisAlignment:
  //                                         CrossAxisAlignment.start,
  //                                     children: [
  //                                       Text(
  //                                         (order['rider']?['name'] ??
  //                                                 'Not assigned')
  //                                             .toString(),
  //                                         style: const TextStyle(
  //                                           fontSize: 14,
  //                                           fontWeight: FontWeight.w700,
  //                                           color: AppColors.textPrimary,
  //                                         ),
  //                                       ),
  //                                       Text(
  //                                         status == 'RIDER ASSIGNED'
  //                                             ? 'Partner is on the way'
  //                                             : 'Waiting for assignment',
  //                                         style: const TextStyle(
  //                                           fontSize: 12,
  //                                           color: AppColors.textSecondary,
  //                                         ),
  //                                       ),
  //                                     ],
  //                                   ),
  //                                 ),
  //                               ],
  //                             ),
  //                           ]),
  //                           const SizedBox(height: 20),

  //                           const Text(
  //                             'Order summary',
  //                             style: TextStyle(
  //                               fontSize: 13,
  //                               fontWeight: FontWeight.w700,
  //                               color: AppColors.textPrimary,
  //                             ),
  //                           ),
  //                           const SizedBox(height: 12),
  //                           if (order['items'] != null &&
  //                               order['items'] is List &&
  //                               (order['items'] as List).isNotEmpty)
  //                             ...((order['items'] as List).map((item) {
  //                               final itemPrice =
  //                                   item['price'] ?? item['amount'] ?? price;
  //                               final itemQty =
  //                                   item['quantity'] ?? item['qty'] ?? '1';
  //                               final itemName =
  //                                   item['productName'] ??
  //                                   item['name'] ??
  //                                   item['product'] ??
  //                                   'Item';
  //                               return Padding(
  //                                 padding: const EdgeInsets.only(bottom: 8),
  //                                 child: _buildInvoiceItem(
  //                                   itemName.toString(),
  //                                   itemQty.toString(),
  //                                   itemPrice.toString(),
  //                                   imageUrl:
  //                                       (item['image'] ?? item['productImage'])
  //                                           ?.toString(),
  //                                 ),
  //                               );
  //                             }).toList())
  //                           else
  //                             _buildInvoiceItem(
  //                               order['product'] is String
  //                                   ? order['product']
  //                                   : (order['product']?['name'] ??
  //                                         'Laundry Service'),
  //                               (order['quantity'] ?? order['qty'] ?? 1)
  //                                   .toString(),
  //                               price,
  //                               imageUrl: (() {
  //                                 final productData = order['product'];
  //                                 final images =
  //                                     order['images'] ??
  //                                     (productData is Map
  //                                         ? productData['images']
  //                                         : null);
  //                                 final imagePath =
  //                                     (images is List && images.isNotEmpty)
  //                                     ? images[0]
  //                                     : (order['image'] ??
  //                                           order['productImage'] ??
  //                                           (productData is Map
  //                                               ? productData['image']
  //                                               : null));
  //                                 return imagePath?.toString();
  //                               }()),
  //                             ),

  //                           const SizedBox(height: 20),
  //                           Container(
  //                             padding: const EdgeInsets.all(20),
  //                             decoration: BoxDecoration(
  //                               color: AppColors.slate900,
  //                               borderRadius: BorderRadius.circular(16),
  //                             ),
  //                             child: Row(
  //                               mainAxisAlignment:
  //                                   MainAxisAlignment.spaceBetween,
  //                               children: [
  //                                 const Column(
  //                                   crossAxisAlignment:
  //                                       CrossAxisAlignment.start,
  //                                   children: [
  //                                     Text(
  //                                       'Total',
  //                                       style: TextStyle(
  //                                         color: Colors.white60,
  //                                         fontWeight: FontWeight.w600,
  //                                         fontSize: 13,
  //                                       ),
  //                                     ),
  //                                     SizedBox(height: 2),
  //                                     Text(
  //                                       'Inclusive of GST',
  //                                       style: TextStyle(
  //                                         color: Colors.white38,
  //                                         fontSize: 11,
  //                                       ),
  //                                     ),
  //                                   ],
  //                                 ),
  //                                 Text(
  //                                   '₹$price',
  //                                   style: const TextStyle(
  //                                     fontWeight: FontWeight.w800,
  //                                     fontSize: 22,
  //                                     color: Colors.white,
  //                                   ),
  //                                 ),
  //                               ],
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ),
  //                   ),

  //                   Container(
  //                     padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
  //                     decoration: const BoxDecoration(
  //                       color: AppColors.white,
  //                       border: Border(
  //                         top: BorderSide(color: AppColors.slate100),
  //                       ),
  //                     ),
  //                     child: Row(
  //                       children: [
  //                         Expanded(
  //                           child: OutlinedButton(
  //                             onPressed: () => Navigator.pop(context),
  //                             style: OutlinedButton.styleFrom(
  //                               padding: const EdgeInsets.symmetric(
  //                                 vertical: 16,
  //                               ),
  //                               side: const BorderSide(
  //                                 color: AppColors.slate200,
  //                               ),
  //                               shape: RoundedRectangleBorder(
  //                                 borderRadius: BorderRadius.circular(14),
  //                               ),
  //                             ),
  //                             child: const Text(
  //                               'Close',
  //                               style: TextStyle(
  //                                 fontWeight: FontWeight.w700,
  //                                 fontSize: 14,
  //                                 color: AppColors.textSecondary,
  //                               ),
  //                             ),
  //                           ),
  //                         ),
  //                         const SizedBox(width: 12),
  //                         Expanded(
  //                           flex: 2,
  //                           child: ElevatedButton.icon(
  //                             onPressed: () => _printInvoice(order, id),
  //                             icon: const Icon(Icons.print_rounded, size: 18),
  //                             label: const Text(
  //                               'Print invoice',
  //                               style: TextStyle(
  //                                 fontWeight: FontWeight.w700,
  //                                 fontSize: 14,
  //                               ),
  //                             ),
  //                             style: ElevatedButton.styleFrom(
  //                               backgroundColor: AppColors.primary,
  //                               foregroundColor: Colors.white,
  //                               elevation: 0,
  //                               padding: const EdgeInsets.symmetric(
  //                                 vertical: 16,
  //                               ),
  //                               shape: RoundedRectangleBorder(
  //                                 borderRadius: BorderRadius.circular(14),
  //                               ),
  //                             ),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //           ),
  //         ),
  //       );
  //     },
  //     transitionBuilder: (context, anim1, anim2, child) {
  //       return FadeTransition(
  //         opacity: anim1,
  //         child: ScaleTransition(
  //           scale: anim1.drive(CurveTween(curve: Curves.easeOutBack)),
  //           child: child,
  //         ),
  //       );
  //     },
  //   );
  // }

  // Widget _buildInvoiceSection(String title, List<Widget> children) {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Text(
  //         title,
  //         style: const TextStyle(
  //           fontSize: 13,
  //           fontWeight: FontWeight.w700,
  //           color: AppColors.textPrimary,
  //         ),
  //       ),
  //       const SizedBox(height: 10),
  //       ...children,
  //     ],
  //   );
  // }

  // Widget _buildInfoRow(IconData icon, String text) {
  //   return Padding(
  //     padding: const EdgeInsets.only(bottom: 8),
  //     child: Row(
  //       children: [
  //         Icon(icon, size: 14, color: AppColors.slate400),
  //         const SizedBox(width: 8),
  //         Expanded(
  //           child: Text(
  //             text,
  //             style: const TextStyle(
  //               fontSize: 13,
  //               fontWeight: FontWeight.w500,
  //               color: AppColors.textPrimary,
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildInvoiceItem(
  //   String name,
  //   String qty,
  //   String price, {
  //   String? imageUrl,
  // }) {
  //   return Container(
  //     padding: const EdgeInsets.all(14),
  //     decoration: BoxDecoration(
  //       color: AppColors.slate50,
  //       borderRadius: BorderRadius.circular(14),
  //     ),
  //     child: Row(
  //       children: [
  //         Container(
  //           width: 40,
  //           height: 40,
  //           decoration: BoxDecoration(
  //             color: AppColors.white,
  //             borderRadius: BorderRadius.circular(10),
  //           ),
  //           clipBehavior: Clip.antiAlias,
  //           child: imageUrl != null && imageUrl.isNotEmpty
  //               ? Image.network(
  //                   imageUrl.startsWith('http')
  //                       ? imageUrl
  //                       : 'https://api.difwa.com/${imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl}',
  //                   fit: BoxFit.cover,
  //                   errorBuilder: (c, e, s) => const Icon(
  //                     Icons.local_laundry_service,
  //                     color: AppColors.primaryMid,
  //                     size: 16,
  //                   ),
  //                 )
  //               : const Icon(
  //                   Icons.local_laundry_service,
  //                   color: AppColors.primaryMid,
  //                   size: 16,
  //                 ),
  //         ),
  //         const SizedBox(width: 14),
  //         Expanded(
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Text(
  //                 name,
  //                 style: const TextStyle(
  //                   fontWeight: FontWeight.w700,
  //                   fontSize: 13,
  //                   color: AppColors.textPrimary,
  //                 ),
  //               ),
  //               Text(
  //                 '₹$price / unit',
  //                 style: const TextStyle(
  //                   fontSize: 11,
  //                   color: AppColors.textSecondary,
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ),
  //         Container(
  //           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  //           decoration: BoxDecoration(
  //             color: AppColors.slate100,
  //             borderRadius: BorderRadius.circular(8),
  //           ),
  //           child: Text(
  //             'x$qty',
  //             style: const TextStyle(
  //               fontSize: 11,
  //               fontWeight: FontWeight.w700,
  //               color: AppColors.textSecondary,
  //             ),
  //           ),
  //         ),
  //         const SizedBox(width: 12),
  //         Text(
  //           '₹$price',
  //           style: const TextStyle(
  //             fontWeight: FontWeight.w800,
  //             fontSize: 14,
  //             color: AppColors.primaryMid,
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Future<void> _handleStatusUpdate(String id, String targetStatus) async {
  //   try {
  //     final success = await ref
  //         .read(ordersControllerProvider.notifier)
  //         .updateStatus(id, targetStatus);
  //     if (!mounted) return;
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text(
  //           success
  //               ? 'Order updated to $targetStatus'
  //               : 'Failed to update status',
  //         ),
  //         backgroundColor: success ? AppColors.success : AppColors.error,
  //         behavior: SnackBarBehavior.floating,
  //         shape: RoundedRectangleBorder(
  //           borderRadius: BorderRadius.circular(10),
  //         ),
  //       ),
  //     );
  //   } catch (e) {
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text(e.toString()),
  //           backgroundColor: AppColors.slate900,
  //           behavior: SnackBarBehavior.floating,
  //           shape: RoundedRectangleBorder(
  //             borderRadius: BorderRadius.circular(10),
  //           ),
  //         ),
  //       );
  //     }
  //   }
  // }

  // Widget _buildOrderActions(
  //   String id,
  //   String status,
  //   dynamic order,
  //   RiderState riderState,
  // ) {
  //   if (status == 'PENDING') {
  //     return _buildActionButton(
  //       'Accept',
  //       () => _handleStatusUpdate(id, 'Accepted'),
  //       AppColors.primary,
  //     );
  //   }
  //   if (status == 'ACCEPTED' || status == 'RIDER ASSIGNED') {
  //     return Row(
  //       mainAxisSize: MainAxisSize.min,
  //       children: [
  //         _buildActionButton(
  //           'Process',
  //           () => _handleStatusUpdate(id, 'Processed'),
  //           AppColors.statusProcessing,
  //         ),
  //         const SizedBox(width: 8),
  //         _buildRiderDropdown(ref, order, riderState),
  //       ],
  //     );
  //   }
  //   if (status == 'PROCESSED') {
  //     return _buildActionButton(
  //       'Complete',
  //       () => _handleStatusUpdate(id, 'Completed'),
  //       AppColors.success,
  //     );
  //   }
  //   return const SizedBox.shrink();
  // }

  // Widget _buildActionButton(String label, VoidCallback onPressed, Color color) {
  //   return ElevatedButton(
  //     onPressed: onPressed,
  //     style: ElevatedButton.styleFrom(
  //       backgroundColor: color,
  //       foregroundColor: Colors.white,
  //       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  //       elevation: 0,
  //     ),
  //     child: Text(
  //       label,
  //       style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
  //     ),
  //   );
  // }

  Widget _buildFilterChips(OrdersState state, OrdersController notifier) {
    final filters = ['All', 'Pickup Queue', 'In Processing', 'Ready', 'History'];
    return Theme(
      data: Theme.of(context).copyWith(
        // Remove scroll glow
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            Row(
              children: filters.map((filter) {
                final isSelected = state.selectedFilter == filter;
                return GestureDetector(
                  onTap: () => notifier.setFilter(filter),
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.slate200,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (state.selectedFilter == 'Subscription')
              Padding(
                padding: const EdgeInsets.only(left: 6, right: 10),
                child: GestureDetector(
                  onTap: () => SafeNav.showSheet(
                    context,
                    (context) => const SubscribedCustomersSheet(),
                    key: 'SubscribedCustomersSheet',
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_rounded,
                          size: 15,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Subscribed Customers',
                          style: TextStyle(
                            color: AppColors.success,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Widget _buildSearchBar(OrdersController notifier) {
  //   return Container(
  //     height: 46,
  //     padding: const EdgeInsets.symmetric(horizontal: 14),
  //     decoration: BoxDecoration(
  //       color: AppColors.slate100,
  //       borderRadius: BorderRadius.circular(12),
  //     ),
  //     child: Row(
  //       children: [
  //         const Icon(Icons.search, color: AppColors.slate400, size: 20),
  //         const SizedBox(width: 10),
  //         Expanded(
  //           child: TextField(
  //             onChanged: notifier.setSearchQuery,
  //             style: const TextStyle(
  //               fontSize: 13,
  //               color: AppColors.textPrimary,
  //             ),
  //             decoration: const InputDecoration(
  //               hintText: 'Search by order ID or product...',
  //               hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 13),
  //               border: InputBorder.none,
  //               isDense: true,
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Widget _buildRiderDropdown(
  //   WidgetRef ref,
  //   dynamic order,
  //   RiderState riderState,
  // ) {
  //   final currentRiderId =
  //       (order['riderId'] ?? order['rider']?['_id'] ?? order['rider']?['id'])
  //           ?.toString();

  //   if (riderState.isLoading && riderState.riders.isEmpty) {
  //     return const Padding(
  //       padding: EdgeInsets.symmetric(horizontal: 12),
  //       child: SizedBox(
  //         width: 20,
  //         height: 20,
  //         child: CircularProgressIndicator(
  //           strokeWidth: 2,
  //           color: AppColors.primaryMid,
  //         ),
  //       ),
  //     );
  //   }

  //   final selectedRider = riderState.riders
  //       .cast<Map<String, dynamic>?>()
  //       .firstWhere(
  //         (r) => (r?['_id'] ?? r?['id']).toString() == currentRiderId,
  //         orElse: () => null,
  //       );

  //   final String riderName = selectedRider != null
  //       ? (selectedRider['user']?['name'] ?? selectedRider['name'] ?? 'Rider')
  //             .toString()
  //       : (riderState.riders.isEmpty ? 'No riders' : 'Assign rider');

  //   return PopupMenuButton<String>(
  //     offset: const Offset(0, 42),
  //     shape: RoundedRectangleBorder(
  //       borderRadius: BorderRadius.circular(12),
  //       side: const BorderSide(color: AppColors.slate200),
  //     ),
  //     elevation: 6,
  //     color: AppColors.white,
  //     onSelected: (value) async {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('Assigning rider...'),
  //           duration: Duration(seconds: 1),
  //           behavior: SnackBarBehavior.floating,
  //         ),
  //       );
  //       final success = await ref
  //           .read(ordersControllerProvider.notifier)
  //           .assignRider(order['_id'] ?? order['id'], value);
  //       if (success && mounted) {
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           SnackBar(
  //             content: const Text('Rider assigned successfully'),
  //             backgroundColor: AppColors.success,
  //             behavior: SnackBarBehavior.floating,
  //             shape: RoundedRectangleBorder(
  //               borderRadius: BorderRadius.circular(10),
  //             ),
  //           ),
  //         );
  //       }
  //     },
  //     itemBuilder: (context) => riderState.riders.map((rider) {
  //       final riderId = (rider['_id'] ?? rider['id']).toString();
  //       final user = rider['user'] ?? rider;
  //       final name = (user['name'] ?? 'Rider').toString();
  //       final isSelected = riderId == currentRiderId;
  //       return PopupMenuItem<String>(
  //         value: riderId,
  //         height: 40,
  //         child: Row(
  //           children: [
  //             Text(
  //               name,
  //               style: TextStyle(
  //                 fontSize: 13,
  //                 fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
  //                 color: isSelected ? AppColors.primary : AppColors.textPrimary,
  //               ),
  //             ),
  //             if (isSelected) ...[
  //               const Spacer(),
  //               const Icon(
  //                 Icons.check_circle_rounded,
  //                 size: 16,
  //                 color: AppColors.primary,
  //               ),
  //             ],
  //           ],
  //         ),
  //       );
  //     }).toList(),
  //     child: Container(
  //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  //       decoration: BoxDecoration(
  //         color: AppColors.white,
  //         borderRadius: BorderRadius.circular(10),
  //         border: Border.all(color: AppColors.slate300),
  //       ),
  //       child: Row(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           Text(
  //             riderName,
  //             style: TextStyle(
  //               color: selectedRider != null
  //                   ? AppColors.primary
  //                   : AppColors.textSecondary,
  //               fontSize: 11,
  //               fontWeight: FontWeight.w600,
  //             ),
  //           ),
  //           const SizedBox(width: 6),
  //           const Icon(
  //             Icons.keyboard_arrow_down_rounded,
  //             size: 14,
  //             color: AppColors.slate400,
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.slate100,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_outlined,
              size: 56,
              color: AppColors.slate300,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No orders found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try adjusting your filters or search',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoProcessButton(OrdersState state, OrdersController notifier) {
    final isActive = state.isAutoProcessActive;
    return GestureDetector(
      onTap: () => notifier.toggleAutoProcess(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? AppColors.success : AppColors.slate100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? AppColors.success : AppColors.slate200,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bolt,
              color: isActive ? Colors.white : AppColors.slate400,
              size: 18,
            ),
            if (isActive) ...[
              const SizedBox(width: 6),
              const Text(
                'Auto',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCards(OrdersState state, OrdersController notifier) {
    final total = state.orders.length;
    final pending = state.orders.where((o) {
      final s = (o['status'] ?? '').toString().toUpperCase();
      return s != 'COMPLETED' && s != 'DELIVERED' && s != 'CANCELLED';
    }).length;
    final completed = state.orders.where((o) {
      final s = (o['status'] ?? '').toString().toUpperCase();
      return s == 'COMPLETED' || s == 'DELIVERED';
    }).length;
    final outForDelivery = state.orders.where((o) {
      final s = (o['status'] ?? '').toString().toUpperCase();
      return s == 'OUT FOR DELIVERY' || s == 'RIDER ASSIGNED';
    }).length;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Total',
            total.toString(),
            AppColors.primaryMid,
            state.statusFilter == 'All',
            () => notifier.setStatusFilter('All'),
          ),
        ),
        const SizedBox(width: 10),
        pending > 0
            ? Expanded(
                child: FadeTransition(
                  opacity: _blinkAnimation,
                  child: _buildStatCard(
                    'Pending',
                    pending.toString(),
                    AppColors.statusPending,
                    state.statusFilter == 'Pending',
                    () => notifier.setStatusFilter('Pending'),
                  ),
                ),
              )
            : Expanded(
                child: _buildStatCard(
                  'Pending',
                  pending.toString(),
                  AppColors.statusPending,
                  state.statusFilter == 'Pending',
                  () => notifier.setStatusFilter('Pending'),
                ),
              ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            'Done',
            completed.toString(),
            AppColors.success,
            state.statusFilter == 'Done',
            () => notifier.setStatusFilter('Done'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            'Delivery',
            outForDelivery.toString(),
            AppColors.statusProcessing,
            state.statusFilter == 'Delivery',
            () => notifier.setStatusFilter('Delivery'),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    Color color,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : color,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white70 : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// ORDER DETAIL PAGE
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _OrderDetailPage extends ConsumerStatefulWidget {
  final dynamic order;
  final String id;
  final String apiOrderId;
  const _OrderDetailPage({
    required this.order,
    required this.id,
    required this.apiOrderId,
  });

  @override
  ConsumerState<_OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<_OrderDetailPage> {
  bool _actionLoading = false;

  Future<void> _updateStatus(String targetStatus) async {
    setState(() => _actionLoading = true);
    try {
      final success = await ref
          .read(ordersControllerProvider.notifier)
          .updateStatus(widget.apiOrderId, targetStatus);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Order updated to $targetStatus'
                : 'Failed to update status',
          ),
          backgroundColor: success ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      if (success && mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.slate900,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _assignRider(String riderId) async {
    setState(() => _actionLoading = true);
    try {
      final success = await ref
          .read(ordersControllerProvider.notifier)
          .assignRider(widget.apiOrderId, riderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Rider assigned' : 'Failed to assign rider'),
          backgroundColor: success ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  static String _custPhone(dynamic order) {
    for (final src in [order['user'], order['customer']]) {
      if (src is Map) {
        final p = src['phone'] ?? src['phoneNumber'] ?? src['mobile'];
        if (p != null && p.toString().isNotEmpty) return p.toString();
      }
    }
    return (order['phone'] ?? order['mobile'] ?? order['customerPhone'] ?? '')
        .toString();
  }

  static String _deliveryAddr(dynamic order) {
    final addr = order['deliveryAddress'] ?? order['address'];
    if (addr is Map) {
      return [
        addr['street'],
        addr['area'],
        addr['city'],
        addr['state'],
      ].where((e) => e != null && e.toString().isNotEmpty).join(', ');
    }
    return (addr ?? '').toString();
  }

  static String _itemLabel(dynamic item) => getItemDisplayName(item);

  Color _statusClr(String s) {
    switch (s) {
      case 'DELIVERED':
      case 'COMPLETED':
        return AppColors.statusDelivered;
      case 'CANCELLED':
      case 'REJECTED':
        return AppColors.statusCancelled;
      case 'PENDING':
        return AppColors.warning;
      case 'ACCEPTED':
        return AppColors.primary;
      case 'OUT FOR DELIVERY':
      case 'SHIPPED':
        return AppColors.statusProcessing;
      default:
        return AppColors.primaryMid;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final status = (order['status'] ?? '').toString().toUpperCase();
    final paymentStatus = (order['paymentStatus'] ?? 'Due').toString();
    final isPaid = paymentStatus.toUpperCase() == 'PAID';
    final paymentMethod = (order['paymentMethod'] ?? 'COD').toString();
    final orderType = (order['orderType'] ?? '').toString();
    final bool isSub = orderType == 'Subscription';
    final bool isManual = orderType.toLowerCase() == 'manual';
    final cName =
        (order['user']?['fullName'] ??
                order['user']?['name'] ??
                order['customer']?['fullName'] ??
                order['customer']?['name'] ??
                order['customerName'] ??
                order['fullName'] ??
                order['name'] ??
                'Guest')
            .toString();
    final cPhone = _custPhone(order);
    final addr = _deliveryAddr(order);
    final distance = (order['distance'] ?? '').toString();
    final slot = (order['slot'] ?? order['deliverySlot'] ?? '').toString();
    final List<dynamic> items = order['items'] is List
        ? order['items'] as List
        : [];
    final riderState = ref.watch(riderControllerProvider);

    // ── Floor & Lift ─────────────────────────────────────────────────────
    final rawDeliveryAddr = order['deliveryAddress'] ?? order['address'];
    int floorNumber = 0;
    bool hasLift = true;
    if (rawDeliveryAddr is Map) {
      floorNumber =
          int.tryParse((rawDeliveryAddr['floorNumber'] ?? 0).toString()) ?? 0;
      final liftVal = rawDeliveryAddr['hasLift'];
      hasLift = liftVal == true || liftVal.toString() == 'true';
    }

    double itemsSum = 0;
    if (items.isNotEmpty) {
      for (final item in items) {
        itemsSum += double.tryParse((item['price'] ?? 0).toString()) ?? 0.0;
      }
    }

    double totalAmt = itemsSum;
    if (itemsSum > 0) {
      totalAmt += double.tryParse((order['deliveryFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['bottleDepositFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['floorChargeFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['weatherSurgeFee'] ?? 0).toString()) ?? 0.0;
      totalAmt += double.tryParse((order['nightSurgeFee'] ?? 0).toString()) ?? 0.0;
    } else {
      for (final key in [
        'price',
        'totalAmount',
        'amount',
        'total',
        'grandTotal',
      ]) {
        final v = order[key];
        if (v != null) {
          final d = double.tryParse(v.toString());
          if (d != null && d > 0) {
            totalAmt = d;
            break;
          }
        }
      }
    }

    final statusColor = _statusClr(status);
    final typeLabel = isSub
        ? 'Subscription'
        : isManual
        ? 'Manual'
        : 'One-time';

    // Date
    String dateStr = '';
    try {
      final d = DateTime.parse(
        (order['createdAt'] ?? order['date'] ?? '').toString(),
      ).toLocal();
      final h = d.hour > 12 ? d.hour - 12 : (d.hour == 0 ? 12 : d.hour);
      final ampm = d.hour >= 12 ? 'pm' : 'am';
      dateStr =
          '${d.day.toString().padLeft(2, '0')} ${['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}  $h:${d.minute.toString().padLeft(2, '0')} $ampm';
    } catch (_) {}

    Widget sectionCard({required Widget child}) => Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );

    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.textMuted,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );

    Widget detailRow(
      IconData icon,
      String label,
      String value, {
      Color? valueColor,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.slate400),
          const SizedBox(width: 8),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '#${widget.apiOrderId}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              typeLabel,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status.isEmpty ? 'PENDING' : status,
              style: TextStyle(
                color: statusColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Grand Total banner
            Container(
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryMid],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Grand Total',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${totalAmt.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (dateStr.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            dateStr,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isPaid
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFF97316),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          paymentStatus,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        paymentMethod,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                      if (slot.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                slot,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (distance.isNotEmpty && distance != '0.0') ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.map_outlined,
                              size: 11,
                              color: Colors.white60,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$distance km',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Customer card
            sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('Customer'),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(
                          cName.isNotEmpty ? cName[0].toUpperCase() : 'G',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (cPhone.isNotEmpty)
                              Text(
                                cPhone,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (cPhone.isNotEmpty) ...[
                        InkWell(
                          onTap: () async {
                            try {
                              await launchUrl(Uri.parse('tel:$cPhone'));
                            } catch (_) {}
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.call_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () async {
                            final phone = cPhone.replaceAll(RegExp(r'\D'), '');
                            final e164 = phone.startsWith('91')
                                ? phone
                                : '91$phone';
                            final uri = Uri.parse(
                              'https://wa.me/$e164?text=${Uri.encodeComponent('Hello $cName, regarding your order #${widget.apiOrderId}')}',
                            );
                            try {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {}
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF25D366,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              size: 18,
                              color: Color(0xFF25D366),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (addr.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppColors.slate100),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 15,
                          color: AppColors.primaryMid,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            addr,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // ── Floor & Lift info ───────────────────────────────────────
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        // Floor chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.deepOrange.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.apartment_rounded,
                                  size: 13,
                                  color: Colors.deepOrange.shade700),
                              const SizedBox(width: 5),
                              Text(
                                floorNumber == 0
                                    ? 'Ground Floor'
                                    : 'Floor $floorNumber',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.deepOrange.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Lift chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: hasLift
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: hasLift
                                  ? Colors.green.shade300
                                  : Colors.red.shade300,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                hasLift
                                    ? Icons.elevator_rounded
                                    : Icons.stairs_rounded,
                                size: 13,
                                color: hasLift
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                hasLift ? 'Lift ✓' : 'No Lift – Stairs',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: hasLift
                                      ? Colors.green.shade800
                                      : Colors.red.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    // Alert banner for stairs-only on high floor
                    if (floorNumber >= 2 && !hasLift) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 14, color: Colors.red.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No lift! Rider must carry bottles up $floorNumber floor(s) via stairs.',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.red.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),

            // Products card
            sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('Services Ordered'),
                  if (items.isEmpty)
                    const Text(
                      'No items found',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    )
                  else ...[
                    const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Item',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 50,
                          child: Center(
                            child: Text(
                              'Qty',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 60,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Price',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: AppColors.slate100),
                    const SizedBox(height: 8),
                    ...items.map((item) {
                      final name = _itemLabel(item);
                      final qty =
                          int.tryParse(
                            (item['quantity'] ?? item['qty'] ?? 1).toString(),
                          ) ??
                          1;
                      // item['price'] is the LINE TOTAL (qty × unit price) from the backend
                      final lineTotal =
                          double.tryParse((item['price'] ?? 0).toString()) ??
                          0.0;
                      // Prefer explicit per-unit fields; fall back to dividing line total
                      final rawUnit =
                          double.tryParse(
                            (item['pricePerPiece'] ??
                                    item['pricePerKg'] ??
                                    item['rate'] ??
                                    0)
                                .toString(),
                          ) ??
                          0.0;
                      final perUnit =
                          rawUnit > 0
                              ? rawUnit
                              : (qty > 0 ? lineTotal / qty : lineTotal);
                      final unitLabel =
                          (item['unit']?.toString() ?? 'piece') == 'kg'
                              ? '/kg'
                              : '/pc';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.local_laundry_service,
                                size: 16,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '₹${perUnit % 1 == 0 ? perUnit.toInt() : perUnit.toStringAsFixed(2)}$unitLabel',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 50,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.slate100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '×$qty',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 60,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '₹${lineTotal.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.primaryMid,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 1, color: AppColors.slate100),
                    const SizedBox(height: 10),
                    if (order['deliveryFee'] != null &&
                        (double.tryParse(order['deliveryFee'].toString()) ??
                                0.0) >
                            0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Delivery Fee',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${(double.tryParse(order['deliveryFee'].toString()) ?? 0.0).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (order['bottleDepositFee'] != null &&
                        (double.tryParse(
                                  order['bottleDepositFee'].toString(),
                                ) ??
                                0.0) >
                            0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Garment Bag Fee',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${(double.tryParse(order['bottleDepositFee'].toString()) ?? 0.0).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (order['hasEmptyBottles'] == true ||
                        order['hasEmptyBottles'] == 'true') ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Exchange Bottles (To Replace)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '${order['returnedBottlesCount'] ?? 0} Units',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryMid,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (order['newBottlesCount'] != null &&
                        (int.tryParse(order['newBottlesCount'].toString()) ?? 0) > 0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'New Bottles (With Deposit)',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '${order['newBottlesCount']} Units',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryMid,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    // ── Floor Charge ────────────────────────────────────────
                    if (order['floorChargeFee'] != null &&
                        (double.tryParse(
                                  order['floorChargeFee'].toString(),
                                ) ??
                                0.0) >
                            0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.stairs_rounded,
                                  size: 13,
                                  color: Colors.deepOrange.shade600),
                              const SizedBox(width: 5),
                              const Text(
                                'Floor Charge',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '₹${(double.tryParse(order['floorChargeFee'].toString()) ?? 0.0).toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepOrange.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    // ── Weather Surge ──────────────────────────────────────
                    if (order['weatherSurgeFee'] != null &&
                        (double.tryParse(
                                  order['weatherSurgeFee'].toString(),
                                ) ??
                                0.0) >
                            0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Weather Surge',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${(double.tryParse(order['weatherSurgeFee'].toString()) ?? 0.0).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.indigo,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    // ── Night Surge ─────────────────────────────────────────
                    if (order['nightSurgeFee'] != null &&
                        (double.tryParse(
                                  order['nightSurgeFee'].toString(),
                                ) ??
                                0.0) >
                            0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Night Surge',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${(double.tryParse(order['nightSurgeFee'].toString()) ?? 0.0).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Grand Total',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '₹${totalAmt.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Order details card
            sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionLabel('Order Details'),
                  detailRow(
                    Icons.tag_rounded,
                    'Order ID',
                    '#${widget.apiOrderId}',
                    valueColor: AppColors.primary,
                  ),
                  detailRow(Icons.category_outlined, 'Type', typeLabel),
                  detailRow(
                    Icons.payment_rounded,
                    'Payment',
                    '$paymentStatus · $paymentMethod',
                    valueColor: isPaid ? AppColors.success : AppColors.warning,
                  ),
                  if (slot.isNotEmpty)
                    detailRow(
                      Icons.access_time_rounded,
                      'Slot',
                      slot,
                      valueColor: AppColors.warning,
                    ),
                  if (dateStr.isNotEmpty)
                    detailRow(Icons.calendar_today_rounded, 'Date', dateStr),
                ],
              ),
            ),

            // Rider card (if assigned)
            if (order['rider'] is Map)
              sectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel('Delivery Rider'),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryMid.withValues(
                            alpha: 0.1,
                          ),
                          child: const Icon(
                            Icons.delivery_dining_rounded,
                            size: 18,
                            color: AppColors.primaryMid,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (order['rider']['user']?['name'] ??
                                        order['rider']['name'] ??
                                        'Rider')
                                    .toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                (order['rider']['user']?['phone'] ??
                                        order['rider']['phone'] ??
                                        '')
                                    .toString(),
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: _buildActionBar(status, order, riderState),
    );
  }

  Widget _buildActionBar(String status, dynamic order, RiderState riderState) {
    switch (status) {
      case 'PENDING':
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: ElevatedButton(
              onPressed: _actionLoading
                  ? null
                  : () => _updateStatus('Accepted'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _actionLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Accept Order',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );

      case 'ACCEPTED':
      case 'RIDER ASSIGNED':
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _buildRiderDropdown(order, riderState),
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildRiderDropdown(dynamic order, RiderState riderState) {
    final riderField = order['rider'];
    final riderM = riderField is Map ? riderField : null;
    final currentRiderId =
        (order['riderId'] ??
                riderM?['_id'] ??
                riderM?['id'] ??
                (riderField is String && riderField.isNotEmpty
                    ? riderField
                    : null))
            ?.toString();

    if (riderState.isLoading && riderState.riders.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryMid,
          strokeWidth: 2,
        ),
      );
    }

    final selectedRider = riderState.riders
        .cast<Map<String, dynamic>?>()
        .firstWhere((r) {
          final userMap = r?['user'];
          final userId =
              (userMap is Map
                      ? (userMap['_id'] ?? userMap['id'])
                      : (r?['_id'] ?? r?['id']))
                  ?.toString() ??
              '';
          return userId == currentRiderId;
        }, orElse: () => null);

    final riderName = selectedRider != null
        ? (selectedRider['user']?['name'] ?? selectedRider['name'] ?? 'Rider')
              .toString()
        : (riderM != null
              ? (riderM['user']?['name'] ?? riderM['name'] ?? 'Rider')
                    .toString()
              : (riderState.riders.isEmpty
                    ? 'No riders available'
                    : 'Assign Rider'));

    return PopupMenuButton<String>(
      offset: const Offset(0, -200),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.slate200),
      ),
      elevation: 6,
      color: AppColors.white,
      onSelected: _assignRider,
      itemBuilder: (ctx) => riderState.riders.map((rider) {
        final userMap = rider['user'];
        final riderId =
            ((userMap is Map ? (userMap['_id'] ?? userMap['id']) : null) ??
                    rider['_id'] ??
                    rider['id'])
                .toString();
        final user = rider['user'] ?? rider;
        final name = (user['name'] ?? 'Rider').toString();
        final isSelected = riderId == currentRiderId;
        return PopupMenuItem<String>(
          value: riderId,
          height: 40,
          child: Row(
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
              if (isSelected) ...[
                const Spacer(),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
        );
      }).toList(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.delivery_dining_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              _actionLoading ? 'Saving...' : riderName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.expand_less_rounded,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
