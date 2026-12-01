import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dashboard_view.dart';
import 'package:greenwashco_vendor/src/features/orders/presentation/views/orders_view.dart';
import 'package:greenwashco_vendor/src/features/processing_board/presentation/views/processing_board_view.dart';
import 'package:greenwashco_vendor/src/features/profile/presentation/views/profile_view.dart';
import 'package:greenwashco_vendor/src/features/customers/presentation/views/customers_view.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:greenwashco_vendor/src/features/orders/presentation/controllers/orders_controller.dart';
import 'package:greenwashco_vendor/src/features/notifications/presentation/controllers/notification_controller.dart';
import 'package:greenwashco_vendor/core/utils/order_item_display.dart';

// ── Nav index provider ────────────────────────────────────────────────────────

class MainNavNotifier extends Notifier<int> {
  final List<int> _history = [];

  @override
  int build() {
    _history.clear();
    return 0;
  }

  void setIndex(int index) {
    if (state != index) {
      if (_history.length > 20) _history.removeAt(0);
      _history.add(state);
      state = index;
    }
  }

  void goBack() {
    if (_history.isNotEmpty) {
      state = _history.removeLast();
    } else {
      state = 0;
    }
  }

  bool get canGoBack => _history.isNotEmpty;
}

final mainNavIndexProvider = NotifierProvider<MainNavNotifier, int>(() {
  return MainNavNotifier();
});

// ── Main shell ────────────────────────────────────────────────────────────────

class MainView extends ConsumerStatefulWidget {
  const MainView({super.key});

  @override
  ConsumerState<MainView> createState() => _MainViewState();
}

class _MainViewState extends ConsumerState<MainView>
    with WidgetsBindingObserver {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _popupShowing = false;

  // 5 primary tabs — other features are pushed via Navigator from inside tabs
  static const List<Widget> _pages = [
    DashboardView(),
    OrdersView(),
    ProcessingBoardView(),
    CustomersView(),
    ProfileView(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioPlayer.dispose();
    super.dispose();
  }

  // Refresh orders and notifications the moment the app comes back to foreground
  // so any orders/alerts that arrived while backgrounded are detected immediately
  // rather than waiting for the 60-second polling tick.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(ordersControllerProvider.notifier).refresh();
      try {
        ref.read(notificationControllerProvider.notifier).refresh();
      } catch (_) {}
    }
  }

  Future<void> _playNotificationSound() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('audio/order_bell.mp3'));
    } catch (_) {
      // Asset may not exist in all builds — silent fallback
    }
  }

  Future<void> _stopNotificationSound() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
  }

  Widget _buildPopupItem(String name, String qty, String price) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: AppRadius.lgBr,
        border: Border.all(color: AppColors.slate200),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: AppRadius.smBr,
            ),
            child: const Icon(
              Icons.local_laundry_service,
              color: AppColors.primaryMid,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '₹$price / unit',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.slate200,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'x$qty',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNewOrderPopup(dynamic order) {
    if (_popupShowing) return;
    _popupShowing = true;
    final isStub = order['_stub'] == true;
    final mongoId = (order['_id'] ?? order['id'] ?? '').toString();
    // Use display orderId for API calls; fall back to MongoDB _id only if absent
    final id = mongoId;
    final apiOrderId = (order['orderId'] ?? mongoId).toString();
    final shortId = id.length > 8
        ? '#${id.substring(id.length - 8).toUpperCase()}'
        : '#$id';

    // If the order data hasn't been fetched yet (API lag), show a simple alert
    // and navigate to the Orders tab so the vendor can see the new order.
    if (isStub) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.xl4Br),
          title: const Row(
            children: [
              Icon(Icons.shopping_bag_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Text('New Order!', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          content: Text(
            'A new order $shortId has arrived. Go to Orders to review it.',
            style: const TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                ref.read(mainNavIndexProvider.notifier).setIndex(1);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
              ),
              child: const Text('View Orders'),
            ),
          ],
        ),
      ).then((_) {
        _popupShowing = false;
        _stopNotificationSound();
      });
      return;
    }

    final userData = (order['user'] is Map)
        ? order['user'] as Map
        : (order['customer'] is Map)
        ? order['customer'] as Map
        : {};
    final customerName =
        (userData['fullName'] ??
                userData['name'] ??
                order['fullName'] ??
                order['customerName'] ??
                'Guest Customer')
            .toString();
    final phone =
        (userData['phone'] ??
                userData['mobile'] ??
                userData['mobileNumber'] ??
                userData['phoneNumber'] ??
                order['phone'] ??
                order['mobile'] ??
                '')
            .toString()
            .trim();
    final da = order['deliveryAddress'] ?? order['shippingAddress'];
    final address = da is Map
        ? (da['address'] ??
                  da['fullAddress'] ??
                  da['line1'] ??
                  da['street'] ??
                  '')
              .toString()
              .trim()
        : (da is String
              ? da.trim()
              : (order['address']?.toString().trim() ?? ''));
    final isSub = (order['orderType'] ?? '') == 'Subscription';
    // Resolve price across multiple possible field names, fallback to items sum
    String price = '';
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
          price = d.toStringAsFixed(0);
          break;
        }
      }
    }
    if (price.isEmpty) {
      final items = order['items'];
      if (items is List && items.isNotEmpty) {
        double total = 0;
        for (final item in items) {
          final p =
              double.tryParse(
                (item['price'] ?? item['totalPrice'] ?? item['amount'] ?? 0)
                    .toString(),
              ) ??
              0;
          final q =
              int.tryParse((item['quantity'] ?? item['qty'] ?? 1).toString()) ??
              1;
          total += p * q;
        }
        if (total > 0) price = total.toStringAsFixed(0);
      }
    }
    if (price.isEmpty) price = '0';
    final slot = order['slot']?.toString() ?? '';

    final itemsList = (order['items'] != null && order['items'] is List)
        ? (order['items'] as List)
        : [];

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: AppRadius.xl4Br,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: AppRadius.xl2Br,
                    ),
                    child: const Icon(
                      Icons.shopping_bag_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'New Order! ',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        shortId,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Delivery slot card (Time slot)
                          if (slot.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.warning.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.access_time_rounded,
                                    size: 16,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Delivery Slot: $slot',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.warning,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'TIMED',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Customer details card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.slate50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.slate200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      size: 14,
                                      color: AppColors.slate400,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        customerName,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSub
                                            ? AppColors.success.withValues(
                                                alpha: 0.15,
                                              )
                                            : AppColors.warning.withValues(
                                                alpha: 0.15,
                                              ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isSub ? 'Subscription' : 'One-time',
                                        style: TextStyle(
                                          color: isSub
                                              ? AppColors.success
                                              : AppColors.warning,
                                          fontSize: 8,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (phone.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  _PopupRow(
                                    icon: Icons.phone_outlined,
                                    text: phone,
                                  ),
                                ],
                                if (address.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  _PopupRow(
                                    icon: Icons.location_on_outlined,
                                    text: address,
                                    maxLines: 2,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Order summary section
                          const Text(
                            'ORDER SUMMARY',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textSecondary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),

                          if (itemsList.isNotEmpty)
                            ...itemsList.map((item) {
                              final itemName = getItemDisplayName(item);
                              final itemQty =
                                  (item['quantity'] ?? item['qty'] ?? 1)
                                      .toString();
                              final itemPrice =
                                  (item['price'] ?? item['amount'] ?? price)
                                      .toString();
                              return _buildPopupItem(
                                itemName,
                                itemQty,
                                itemPrice,
                              );
                            })
                          else
                            _buildPopupItem(
                              order['service'] is String
                                  ? order['service']
                                  : (order['service']?['name'] ??
                                        order['serviceType'] ??
                                        'Laundry Service'),
                              (order['quantity'] ?? order['qty'] ?? 1)
                                  .toString(),
                              price,
                            ),
                          const SizedBox(height: 12),

                          // Total box
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.15,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Grand Total',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '₹$price',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 46),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.lgBr,
                            ),
                          ),
                          child: const Text(
                            'Dismiss',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            ref
                                .read(ordersControllerProvider.notifier)
                                .updateStatus(apiOrderId, 'Accepted');
                            ref.read(mainNavIndexProvider.notifier).setIndex(1);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 46),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.lgBr,
                            ),
                          ),
                          child: const Text(
                            'Accept',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.slate400,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      _popupShowing = false;
      _stopNotificationSound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(mainNavIndexProvider);

    ref.listen(ordersControllerProvider.select((s) => s.newOrderForPopup), (
      prev,
      next,
    ) {
      if (next != null) {
        _playNotificationSound();
        _showNewOrderPopup(next);
      }
    });

    ref.listen(ordersControllerProvider.select((s) => s.statusUpdateMessage), (
      prev,
      next,
    ) {
      if (next != null) {
        AppSnackBar.show(context, next);
      }
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final notifier = ref.read(mainNavIndexProvider.notifier);
          if (notifier.canGoBack) {
            notifier.goBack();
            return;
          }
          if (currentIndex != 0) {
            notifier.setIndex(0);
            return;
          }
          final shouldExit = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text(
                'Exit App',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              content: const Text('Are you sure you want to exit?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text(
                    'Exit',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
          if (shouldExit == true) await SystemNavigator.pop();
        },
        child: Scaffold(
          body: _LazyIndexedStack(index: currentIndex, children: _pages),
          bottomNavigationBar: _GWCNavBar(
            currentIndex: currentIndex,
            onTap: (i) => ref.read(mainNavIndexProvider.notifier).setIndex(i),
          ),
        ),
      ),
    );
  }
}

// ── Custom nav bar ────────────────────────────────────────────────────────────

class _GWCNavBar extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _GWCNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingCount = ref.watch(
      ordersControllerProvider.select(
        (s) => s.orders
            .where(
              (o) => (o['status'] ?? '').toString().toUpperCase() == 'PENDING',
            )
            .length,
      ),
    );
    // final unreadCount = ref.watch(
    //   notificationControllerProvider.select((s) => s.unreadCount),
    // );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.slate200, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Home',
                isActive: currentIndex == 0,
                // badge: unreadCount > 0 ? '$unreadCount' : null, // Disabled as per user request
                badgeColor: AppColors.primary,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long_rounded,
                label: 'Orders',
                isActive: currentIndex == 1,
                badge: pendingCount > 0 ? '$pendingCount' : null,
                badgeColor: AppColors.error,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.dry_cleaning_outlined,
                activeIcon: Icons.dry_cleaning,
                label: 'Processing',
                isActive: currentIndex == 2,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.people_outline_rounded,
                activeIcon: Icons.people_rounded,
                label: 'Customers',
                isActive: currentIndex == 3,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.storefront_outlined,
                activeIcon: Icons.storefront_rounded,
                label: 'Store',
                isActive: currentIndex == 4,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final String? badge;
  final Color badgeColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
    this.badgeColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primaryLight
                        : Colors.transparent,
                    borderRadius: AppRadius.xl3Br,
                  ),
                  child: Icon(
                    isActive ? activeIcon : icon,
                    size: 22,
                    color: isActive ? AppColors.primary : AppColors.slate400,
                  ),
                ),
                if (badge != null)
                  Positioned(
                    top: -3,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
                      ),
                      child: Text(
                        badge!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.slate400,
                letterSpacing: 0.1,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Popup helper row ──────────────────────────────────────────────────────────

class _PopupRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final int maxLines;

  const _PopupRow({required this.icon, required this.text, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: maxLines > 1
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: AppColors.slate400),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Lazy indexed stack ────────────────────────────────────────────────────────

class _LazyIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const _LazyIndexedStack({required this.index, required this.children});

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  late List<bool> _activated;

  @override
  void initState() {
    super.initState();
    _activated = List.filled(widget.children.length, false);
    _activated[widget.index] = true;
  }

  @override
  void didUpdateWidget(covariant _LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index < _activated.length) {
      _activated[widget.index] = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.index,
      children: List.generate(widget.children.length, (i) {
        return _activated[i] ? widget.children[i] : const SizedBox.shrink();
      }),
    );
  }
}
