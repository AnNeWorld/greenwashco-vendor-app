import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/dashboard_controller.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:greenwashco_vendor/src/features/notifications/presentation/views/notification_view.dart';
import 'package:greenwashco_vendor/src/features/notifications/presentation/controllers/notification_controller.dart';
import 'main_view.dart';
import 'package:greenwashco_vendor/src/features/sales/presentation/views/sales_view.dart';
import 'package:greenwashco_vendor/src/features/riders/presentation/views/rider_view.dart';
import 'package:greenwashco_vendor/src/features/processing_board/presentation/views/processing_board_view.dart';
import 'package:greenwashco_vendor/src/features/reviews/presentation/views/reviews_view.dart';
import '../widgets/summary_chart.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/src/features/customers/presentation/controllers/customer_controller.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/controllers/laundry_service_controller.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/views/services_view.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';
import 'package:greenwashco_vendor/src/features/garment_bag_tracker/presentation/views/bag_tracker_view.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);
    final unreadCount = ref.watch(notificationControllerProvider).unreadCount;

    if (state.error != null && !state.isLoading) {
      return _ErrorScreen(error: state.error!, onRetry: controller.refresh);
    }

    if (state.isLoading && state.activities.isEmpty && state.totalSales == 0.0) {
      return const Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final userName = ref.watch(authControllerProvider).user?.name ?? 'Partner';
    final firstName = userName.split(' ').first;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              greeting: _greeting(),
              firstName: firstName,
              unreadCount: unreadCount,
              isShopOpen: state.isShopOpen,
              isUpdatingStatus: state.isUpdatingStatus,
              onToggleShop: () async {
                final success = await controller.toggleShopStatus();
                if (success && context.mounted) {
                  final isOpen = ref.read(dashboardControllerProvider).isShopOpen;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.xl2Br),
                      backgroundColor: isOpen ? AppColors.primary : AppColors.error,
                      content: Row(
                        children: [
                          Icon(
                            isOpen ? Icons.check_circle_outline : Icons.info_outline,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isOpen
                                  ? 'Welcome! Our shop is now open.'
                                  : 'Sorry, the shop is currently closed.',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              },
              onNotificationTap: () => SafeNav.push(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: 'NotificationView'),
                  builder: (_) => const NotificationView(),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.refresh(),
                color: AppColors.primary,
                child: CustomScrollView(
                  slivers: [
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),

                    // Stats 2×2 grid
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: _SummaryGrid(state: state, context: context, ref: ref),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 20)),

                    // Quick actions
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: _QuickActions(context: context, ref: ref),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 20)),

                    // Prep list banner
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: _PrepListBanner(
                          onTap: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(name: 'ProcessingBoardView'),
                              builder: (_) => const ProcessingBoardView(),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 20)),

                    // Sales chart
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: _SalesChartCard(state: state),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String greeting;
  final String firstName;
  final int unreadCount;
  final bool isShopOpen;
  final bool isUpdatingStatus;
  final VoidCallback onToggleShop;
  final VoidCallback onNotificationTap;

  const _Header({
    required this.greeting,
    required this.firstName,
    required this.unreadCount,
    required this.isShopOpen,
    required this.isUpdatingStatus,
    required this.onToggleShop,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  greeting,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: isUpdatingStatus ? null : onToggleShop,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isUpdatingStatus
                    ? AppColors.slate100
                    : isShopOpen
                        ? AppColors.successLight
                        : AppColors.errorLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: isUpdatingStatus
                  ? const SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textSecondary),
                    )
                  : Text(
                      isShopOpen ? 'OPEN' : 'CLOSED',
                      style: TextStyle(
                        color: isShopOpen ? AppColors.success : AppColors.error,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onNotificationTap,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.slate100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                backgroundColor: AppColors.error,
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Summary grid ──────────────────────────────────────────────────────────────

class _SummaryGrid extends StatelessWidget {
  final DashboardState state;
  final BuildContext context;
  final WidgetRef ref;

  const _SummaryGrid({required this.state, required this.context, required this.ref});

  @override
  Widget build(BuildContext ctx) {
    final totalServices = ref.watch(laundryServiceControllerProvider).services.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Today's overview",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Revenue',
                value: '₹${state.totalSales.toInt()}',
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
                onTap: () => SafeNav.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(name: 'SalesView'),
                    builder: (_) => const SalesView(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Services',
                value: '$totalServices',
                icon: Icons.local_laundry_service_outlined,
                color: AppColors.primaryColorNew,
                onTap: () => SafeNav.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(name: 'ServicesView'),
                    builder: (_) => const ServicesView(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Orders',
                value: '${state.totalOrders}',
                icon: Icons.shopping_bag_outlined,
                color: const Color(0xFF6366F1),
                onTap: () => ref.read(mainNavIndexProvider.notifier).setIndex(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Customers',
                value: '${ref.watch(customerControllerProvider).customers.length}',
                icon: Icons.people_outline_rounded,
                color: const Color(0xFF8B5CF6),
                onTap: () => ref.read(mainNavIndexProvider.notifier).setIndex(3),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Stat tile ─────────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.slate200),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick actions ─────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  final BuildContext context;
  final WidgetRef ref;

  const _QuickActions({required this.context, required this.ref});

  @override
  Widget build(BuildContext ctx) {
    final items = [
      (label: 'Riders',      icon: Icons.moped_outlined,          color: const Color(0xFF10B981)),
      (label: 'Customers',   icon: Icons.people_outline_rounded,  color: const Color(0xFF8B5CF6)),
      (label: 'Reviews',     icon: Icons.star_outline_rounded,    color: const Color(0xFFF59E0B)),
      (label: 'Sales',       icon: Icons.bar_chart_rounded,       color: AppColors.primary),
      (label: 'Bag Tracker', icon: Icons.local_laundry_service,     color: AppColors.primaryColorNew),
    ];

    final taps = [
      () => SafeNav.push(context, MaterialPageRoute(
            settings: const RouteSettings(name: 'RiderView'),
            builder: (_) => const RiderView())),
      () => ref.read(mainNavIndexProvider.notifier).setIndex(3),
      () => SafeNav.push(context, MaterialPageRoute(
            settings: const RouteSettings(name: 'ReviewsView'),
            builder: (_) => const ReviewsView())),
      () => SafeNav.push(context, MaterialPageRoute(
            settings: const RouteSettings(name: 'SalesView'),
            builder: (_) => const SalesView())),
      () => SafeNav.push(context, MaterialPageRoute(
            settings: const RouteSettings(name: 'BagTrackerView'),
            builder: (_) => const BagTrackerView())),
    ];

    Widget tile(int i) {
      final item = items[i];
      return GestureDetector(
        onTap: taps[i],
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.slate200),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, size: 20, color: item.color),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Row 1: 3 items, Row 2: 2 items (centered)
    return Column(
      children: [
        Row(
          children: [0, 1, 2].map((i) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 10 : 0),
              child: tile(i),
            ),
          )).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [3, 4].map((i) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == 3 ? 10 : 0),
              child: tile(i),
            ),
          )).toList(),
        ),
      ],
    );
  }
}

// ── Prep list banner ──────────────────────────────────────────────────────────

class _PrepListBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _PrepListBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, Color(0xFF4F46E5)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.checklist_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's prep list",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Review items for upcoming deliveries',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 22),
          ],
        ),
      ),
    );
  }
}

// ── Sales chart card ──────────────────────────────────────────────────────────

class _SalesChartCard extends StatelessWidget {
  final DashboardState state;

  const _SalesChartCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sales — last 7 days',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.slate200),
          ),
          child: SummaryChart(data: state.chartData, isRevenue: true),
        ),
      ],
    );
  }
}

// ── Error screen ──────────────────────────────────────────────────────────────

class _ErrorScreen extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorScreen({required this.error, required this.onRetry});

  String _getFriendlyErrorMessage(String rawError) {
    final lower = rawError.toLowerCase();
    if (lower.contains('application failed to respond') ||
        lower.contains('502') ||
        lower.contains('503') ||
        lower.contains('bad gateway') ||
        lower.contains('service unavailable')) {
      return 'The server is temporarily offline or undergoing maintenance. Please try again shortly.';
    }
    if (lower.contains('socketexception') ||
        lower.contains('connection refused') ||
        lower.contains('failed to connect') ||
        lower.contains('network') ||
        lower.contains('connection reset')) {
      return 'Unable to establish connection with our servers. Please check your internet connection and try again.';
    }
    if (lower.contains('timeout') || lower.contains('time out')) {
      return 'The connection timed out. Please check your network speed and try again.';
    }
    return rawError;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: RefreshIndicator(
        onRefresh: () async => onRetry(),
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.85,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 64, color: AppColors.slate300),
                      const SizedBox(height: 24),
                      const Text(
                        'Unable to connect',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getFriendlyErrorMessage(error),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: onRetry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Try again',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          ),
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
}
