import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/sales_controller.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'settlement_accounts_view.dart';

class SalesView extends ConsumerWidget {
  const SalesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(salesControllerProvider);

    final stats = state.stats;
    final availablePayout =
        (stats['availableBalance'] ??
                stats['availableForPayout'] ??
                stats['availablePayout'] ??
                stats['walletBalance'] ??
                '0')
            .toString();
    final estimatedEarnings =
        (stats['estimatedEarnings'] ??
                stats['monthlyEarnings'] ??
                stats['monthlyRevenue'] ??
                '0')
            .toString();
    // final totalSettled =
    //     (stats['totalSettled'] ??
    //             stats['settledAmount'] ??
    //             stats['totalSettlements'] ??
    //             '0')
    //         .toString();
    final commissionPaid =
        (stats['totalCommissionDeducted'] ??
                stats['commissionPaid'] ??
                stats['totalCommission'] ??
                '0')
            .toString();
    final netEarnings =
        (stats['totalEarnings'] ??
                stats['netEarnings'] ??
                stats['totalRevenue'] ??
                stats['totalSales'] ??
                '0')
            .toString();
    final deliveryIncome =
        ((stats['totalDeliveryIncome'] as num?)?.toDouble() ??
                (stats['deliveryIncome'] as num?)?.toDouble() ??
                (stats['deliveryRevenue'] as num?)?.toDouble() ??
                (stats['totalDeliveryRevenue'] as num?)?.toDouble() ??
                (stats['delivery_income'] as num?)?.toDouble() ??
                0.0)
            .toString();

    final String estimatedEarningsSubtitle;
    switch (state.selectedRange) {
      case 'today':
        estimatedEarningsSubtitle = 'TODAY';
        break;
      case 'yesterday':
        estimatedEarningsSubtitle = 'YESTERDAY';
        break;
      case 'tomorrow':
        estimatedEarningsSubtitle = 'EXPECTED TOMORROW';
        break;
      case 'this_week':
        estimatedEarningsSubtitle = 'THIS WEEK';
        break;
      case 'this_month':
        estimatedEarningsSubtitle = 'THIS MONTH';
        break;
      case 'custom':
        estimatedEarningsSubtitle = 'CUSTOM RANGE';
        break;
      default:
        estimatedEarningsSubtitle = 'THIS MONTH';
    }

    final payoutHistory = state.payoutHistory;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(salesControllerProvider.notifier).refresh(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).canPop()
                                ? Navigator.of(context).pop()
                                : ref
                                      .read(mainNavIndexProvider.notifier)
                                      .goBack(),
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
                                  'Revenue & Payouts',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  'Earnings and payouts summary',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () => SafeNav.push(
                            context,
                            MaterialPageRoute(
                              settings: const RouteSettings(
                                name: 'SettlementAccountsView',
                              ),
                              builder: (c) => const SettlementAccountsView(),
                            ),
                          ),
                          icon: const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        ElevatedButton.icon(
                          onPressed: () => _showPayoutInfoDialog(
                            context,
                            ref,
                            availablePayout,
                          ),
                          icon: const Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'PAYOUT',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 28),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                    _buildRangeDropdown(context, ref, state),
                  ],
                ),
                const SizedBox(height: 12),

                if (state.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  // Top Primary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildPayoutCard(
                          'AVAILABLE FOR PAYOUT',
                          '₹$availablePayout',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildCashInHandCard(
                          'CASH IN HAND',
                          '₹${state.cashInHand.toStringAsFixed(0)}',
                          context,
                          ref,
                          state.cashInHand,
                          state.cashDeposits,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDeliveryIncomeCard(
                          'PICKUP & DELIVERY',
                          '₹$deliveryIncome',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'ESTIMATED EARNINGS',
                          '₹$estimatedEarnings',
                          estimatedEarningsSubtitle,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  // Active Bank Account Banner (Priortized)
                  _buildBankDetailBanner(state.banks, context),

                  const SizedBox(height: 20),
                  // Platform Commission Banner
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppRadius.xl4Br,
                      border: Border.all(color: Colors.orange.shade100),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.percent_rounded,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PLATFORM COMMISSION',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    'CURRENT ACTIVE RATE: 0%',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'GROSS REVENUE',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '₹$netEarnings',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Divider(),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildMiniStat(
                              'TOTAL COMMISSION PAID',
                              '- ₹$commissionPaid',
                              Colors.red,
                            ),
                            _buildMiniStat(
                              'NET EARNINGS (AFTER COMMISSION)',
                              '₹$netEarnings',
                              Colors.blue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Recent Settlements Section
                  const Text(
                    'RECENT SETTLEMENTS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Payout History Table
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppRadius.xl4Br,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: payoutHistory.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: Text(
                                'No payout requests yet.',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              _buildTableHeader(),
                              const Divider(height: 1),
                              ...payoutHistory.map((p) => _buildPayoutRow(p)),
                            ],
                          ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBankDetailBanner(List<dynamic> banks, BuildContext context) {
    final defaultBank = banks.firstWhere(
      (b) => b['isDefault'] == true,
      orElse: () => banks.isNotEmpty ? banks[0] : null,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.xl4Br,
        border: Border.all(color: AppColors.primaryMid.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: AppColors.primaryMid,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ACTIVE SETTLEMENT ACCOUNT',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      defaultBank != null
                          ? '${defaultBank['bankName']} • ${defaultBank['accountNumber']}'
                          : 'No bank account linked',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => SafeNav.push(
                  context,
                  MaterialPageRoute(
                    settings: const RouteSettings(
                      name: 'SettlementAccountsView',
                    ),
                    builder: (c) => const SettlementAccountsView(),
                  ),
                ),
                child: const Text(
                  'CHANGE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryMid,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryIncomeCard(String label, String value) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            bottom: -5,
            child: Opacity(
              opacity: 0.15,
              child: const Icon(
                Icons.local_shipping_rounded,
                size: 50,
                color: Colors.white,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 8,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              const Text(
                'From custom slabs',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutCard(String label, String value) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryMid, Color(0xFF0EA5E9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryMid.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            bottom: -5,
            child: Opacity(
              opacity: 0.15,
              child: const Icon(
                Icons.wallet_rounded,
                size: 50,
                color: Colors.white,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 8,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              const Text(
                'Based on completed orders',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCashInHandCard(
    String label,
    String value,
    BuildContext context,
    WidgetRef ref,
    double cashInHand,
    List<dynamic> cashDeposits,
  ) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)], // Amber gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            bottom: -5,
            child: Opacity(
              opacity: 0.15,
              child: const Icon(
                Icons.money_rounded,
                size: 50,
                color: Colors.white,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 8,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Vendor Debt',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      _showCashDepositModal(
                        context,
                        ref,
                        cashInHand,
                        cashDeposits,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'DEPOSIT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, String subtitle) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 8,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF1E293B),
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Spacer(),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: const [
          Expanded(
            flex: 2,
            child: Text(
              'PAYOUT ID',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'AMOUNT',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'DATE',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'STATUS',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutRow(dynamic p) {
    // final id = ((p['_id'] ?? p['id'])?.toString() ?? '').replaceAll(
    //   RegExp(r'.{20}$'),
    //   '',
    // );
    final shortId =
        '#${((p['_id'] ?? p['id'])?.toString() ?? '--').substring(0, 8)}';
    final amount = '₹${(p['amount'] ?? 0).toString()}';
    final status = (p['status'] ?? 'Pending').toString();
    final txnId = p['transactionId']?.toString();

    final rawDate = p['createdAt']?.toString() ?? '';
    String displayDate = '--';
    if (rawDate.isNotEmpty) {
      try {
        final dt = DateTime.parse(rawDate).toLocal();
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        displayDate = '${dt.day} ${months[dt.month - 1]}';
      } catch (_) {}
    }

    final (bg, border, textColor) = switch (status.toLowerCase()) {
      'approved' => (
        const Color(0xFFF0FDF4),
        const Color(0xFFBBF7D0),
        const Color(0xFF16A34A),
      ),
      'paid' => (
        const Color(0xFFF0FDFA),
        const Color(0xFF99F6E4),
        const Color(0xFF0D9488),
      ),
      'rejected' => (
        const Color(0xFFFFF1F2),
        const Color(0xFFFFCDD2),
        const Color(0xFFDC2626),
      ),
      _ => (
        const Color(0xFFFFFBEB),
        const Color(0xFFFDE68A),
        const Color(0xFFD97706),
      ),
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      shortId,
                      style: const TextStyle(
                        color: AppColors.primaryMid,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      amount,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      displayDate,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (txnId != null && txnId.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'TXN: $txnId',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }

  void _showPayoutInfoDialog(
    BuildContext context,
    WidgetRef ref,
    String availablePayout,
  ) {
    SafeNav.showSheet(
      context,
      key: 'PayoutInfoDialog',
      (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text(
                    'PAYOUT INFORMATION',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildInfoTile(
              Icons.autorenew_rounded,
              'Automatic Processing',
              'Your payout is processed automatically — no manual request needed.',
              Colors.blue,
            ),
            const SizedBox(height: 14),
            _buildInfoTile(
              Icons.calendar_month_rounded,
              'Last Week of Every Month',
              'Settlements are released in the last week of each calendar month.',
              Colors.orange,
            ),
            const SizedBox(height: 14),
            _buildInfoTile(
              Icons.account_balance_wallet_rounded,
              'Directly to Your Account',
              'Amount is credited directly to your registered bank account on file.',
              Colors.green,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.tips_and_updates_rounded,
                    color: Colors.blue,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Ensure your bank account is verified and set as default to receive payouts without delay.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  final available = double.tryParse(availablePayout) ?? 0.0;
                  if (available < 500) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'You must have at least ₹500 in your balance to request a payout.',
                        ),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(sheetCtx);
                  SafeNav.showDlg(
                    context,
                    (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      insetPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: _PayoutModal(
                        availablePayout: availablePayout,
                        ref: ref,
                      ),
                    ),
                    key: 'PayoutModal',
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'REQUEST PAYOUT',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                onPressed: () => Navigator.pop(sheetCtx),
                child: const Text(
                  'GOT IT',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    IconData icon,
    String title,
    String subtitle,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRangeDropdown(
    BuildContext context,
    WidgetRef ref,
    SalesState state,
  ) {
    const Map<String, String> rangeLabels = {
      'today': 'EARNINGS: TODAY',
      'yesterday': 'EARNINGS: YESTERDAY',
      'tomorrow': 'EXPECTED: TOMORROW',
      'this_week': 'THIS WEEK',
      'this_month': 'THIS MONTH',
      'custom': 'DATE RANGE: CUSTOM',
    };

    String currentLabel = rangeLabels[state.selectedRange] ?? 'THIS MONTH';
    if (state.selectedRange == 'custom' && state.customDateRange != null) {
      final start = state.customDateRange!.start;
      final end = state.customDateRange!.end;
      currentLabel = '${start.day}/${start.month} - ${end.day}/${end.month}';
    }

    return PopupMenuButton<String>(
      onSelected: (val) async {
        if (val == 'custom') {
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2025),
            lastDate: DateTime.now().add(const Duration(days: 365)),
            initialDateRange: state.customDateRange,
          );
          if (picked != null) {
            ref
                .read(salesControllerProvider.notifier)
                .updateRange('custom', customDateRange: picked);
          }
        } else {
          ref.read(salesControllerProvider.notifier).updateRange(val);
        }
      },
      itemBuilder: (context) {
        return rangeLabels.entries.map((e) {
          final isSelected = state.selectedRange == e.key;
          return PopupMenuItem<String>(
            value: e.key,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF0091FF)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                e.value,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currentLabel,
              style: const TextStyle(
                color: Color(0xFF0091FF),
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF0091FF),
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}

class _PayoutModal extends StatefulWidget {
  final String availablePayout;
  final WidgetRef ref;

  const _PayoutModal({required this.availablePayout, required this.ref});

  @override
  State<_PayoutModal> createState() => _PayoutModalState();
}

class _PayoutModalState extends State<_PayoutModal> {
  final _amountController = TextEditingController();
  String? _selectedBankId;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.ref.watch(salesControllerProvider);
    final banks = state.banks;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppRadius.xl4Br,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'REQUEST PAYOUT',
                  style: TextStyle(
                    color: AppColors.primaryMid,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Colors.blue,
                    size: 16,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payout is also processed automatically in the last week of every month to your registered account.',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'PAYOUT AMOUNT (₹)',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Available: ₹${widget.availablePayout}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryMid,
              ),
              decoration: InputDecoration(
                prefixText: '₹ ',
                prefixStyle: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey,
                ),
                hintText: '0',
                hintStyle: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 20,
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: TextButton(
                  onPressed: () =>
                      _amountController.text = widget.availablePayout,
                  child: const Text(
                    'MAX',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryMid,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'SELECT SETTLEMENT ACCOUNT',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (banks.isEmpty)
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    SafeNav.push(
                      context,
                      MaterialPageRoute(
                        settings: const RouteSettings(
                          name: 'SettlementAccountsView',
                        ),
                        builder: (c) => const SettlementAccountsView(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add Bank Account first'),
                ),
              )
            else
              Column(
                children: banks.map((bank) {
                  final isSelected =
                      _selectedBankId == bank['_id'] ||
                      (bank['isDefault'] == true && _selectedBankId == null);
                  if (bank['isDefault'] == true && _selectedBankId == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() => _selectedBankId = bank['_id']);
                      }
                    });
                  }
                  return GestureDetector(
                    onTap: () => setState(() => _selectedBankId = bank['_id']),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryLight
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.account_balance_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bank['bankName'] ?? '--',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  bank['accountNumber'] ?? '--',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'SUBMIT PAYOUT REQUEST',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() async {
    final amount = double.tryParse(_amountController.text) ?? 0;
    final banks = widget.ref.read(salesControllerProvider).banks;

    if (_selectedBankId == null) {
      AppSnackBar.error(context, 'Please select a bank account.');
      return;
    }
    if (amount <= 0) return;
    if (amount < 500) {
      AppSnackBar.error(context, 'Minimum payout request amount is ₹500.');
      return;
    }

    final bank = banks.firstWhere(
      (b) => b['_id'] == _selectedBankId,
      orElse: () => <String, dynamic>{},
    );

    setState(() => _isSaving = true);
    final nav = Navigator.of(context);

    final success = await widget.ref
        .read(salesControllerProvider.notifier)
        .requestPayout({
          'amount': amount,
          'bankName': bank['bankName'] ?? '',
          'accountNumber': bank['accountNumber'] ?? '',
          'ifsc': bank['ifscCode'] ?? bank['ifsc'] ?? '',
          'bankId': _selectedBankId,
        });

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      nav.pop();
      AppSnackBar.success(context, 'Payout requested successfully!');
    } else {
      final error = widget.ref.read(salesControllerProvider).error;
      AppSnackBar.error(context, error ?? 'Failed to request payout.');
    }
  }
}

void _showCashDepositModal(
  BuildContext context,
  WidgetRef ref,
  double cashInHand,
  List<dynamic> cashDeposits,
) {
  SafeNav.showSheet(
    context,
    (c) => CashDepositModal(
      cashInHand: cashInHand,
      cashDeposits: cashDeposits,
      ref: ref,
    ),
    key: 'CashDepositModal',
  );
}

class CashDepositModal extends StatefulWidget {
  final double cashInHand;
  final List<dynamic> cashDeposits;
  final WidgetRef ref;

  const CashDepositModal({
    super.key,
    required this.cashInHand,
    required this.cashDeposits,
    required this.ref,
  });

  @override
  State<CashDepositModal> createState() => _CashDepositModalState();
}

class _CashDepositModalState extends State<CashDepositModal> {
  late TextEditingController _amountController;
  late TextEditingController _noteController;
  String _depositMethod = 'cash';
  bool _isLoading = false;
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();

    final pendingAmount = widget.cashDeposits
        .where((d) => d['status'] == 'Pending')
        .fold(
          0.0,
          (sum, d) => sum + ((d['amount'] as num?)?.toDouble() ?? 0.0),
        );
    final maxAvailable = widget.cashInHand - pendingAmount;
    _amountController.text = maxAvailable > 0
        ? maxAvailable.toStringAsFixed(0)
        : '0';

    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment successful! Settlement verified.')),
    );
    await widget.ref.read(salesControllerProvider.notifier).refresh();
    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pop(context);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Payment failed: ${response.message}')),
    );
    setState(() => _isLoading = false);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('External Wallet Selected: ${response.walletName}'),
      ),
    );
    setState(() => _isLoading = false);
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text) ?? 0;
    final pendingAmount = widget.cashDeposits
        .where((d) => d['status'] == 'Pending')
        .fold(
          0.0,
          (sum, d) => sum + ((d['amount'] as num?)?.toDouble() ?? 0.0),
        );
    final maxAvailable = widget.cashInHand - pendingAmount;

    if (amount <= 0 || amount > maxAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Invalid amount. Max available: ₹${maxAvailable.toStringAsFixed(0)}',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    if (_depositMethod == 'online') {
      final res = await widget.ref
          .read(salesControllerProvider.notifier)
          .requestOnlineCashDeposit(amount, _noteController.text);
      if (res['success'] == true && res['razorpayOrder'] != null) {
        final order = res['razorpayOrder'];
        var options = {
          'key':
              'rzp_test_YourKeyId', // Use environment variable or constant in production
          'amount': order['amount'],
          'name': 'Difwa',
          'description': 'Vendor Cash Settlement',
          'order_id': order['id'],
          'theme': {'color': '#0f766e'},
        };
        try {
          _razorpay.open(options);
        } catch (e) {
          setState(() => _isLoading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error opening Razorpay: $e')),
            );
          }
        }
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(res['message'] ?? 'Failed to initialize payment'),
            ),
          );
        }
      }
    } else {
      final res = await widget.ref
          .read(salesControllerProvider.notifier)
          .requestCashDeposit(amount, _noteController.text);
      setState(() => _isLoading = false);
      if (res['success'] == true && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cash deposit request submitted successfully!'),
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Failed to submit request')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingAmount = widget.cashDeposits
        .where((d) => d['status'] == 'Pending')
        .fold(
          0.0,
          (sum, d) => sum + ((d['amount'] as num?)?.toDouble() ?? 0.0),
        );
    final maxAvailable = widget.cashInHand - pendingAmount;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Settle Cash',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'You currently have ₹${widget.cashInHand.toStringAsFixed(0)} in hand.',
                            style: TextStyle(
                              color: Colors.orange.shade900,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (pendingAmount > 0)
                            Text(
                              'Note: ₹${pendingAmount.toStringAsFixed(0)} is already pending deposit.',
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AMOUNT TO DEPOSIT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.grey,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Available: ₹${maxAvailable > 0 ? maxAvailable.toStringAsFixed(0) : '0'}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.grey,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: TextButton(
                    onPressed: () {
                      _amountController.text = maxAvailable > 0
                          ? maxAvailable.toStringAsFixed(0)
                          : '0';
                    },
                    child: const Text(
                      'MAX',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Colors.orange,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'PAYMENT METHOD',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _depositMethod = 'cash'),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _depositMethod == 'cash'
                              ? Colors.orange.shade50
                              : Colors.white,
                          border: Border.all(
                            color: _depositMethod == 'cash'
                                ? Colors.orange
                                : Colors.grey.shade300,
                            width: _depositMethod == 'cash' ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _depositMethod == 'cash'
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: _depositMethod == 'cash'
                                  ? Colors.orange
                                  : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Handover Cash',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _depositMethod = 'online'),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _depositMethod == 'online'
                              ? const Color(0xFFF0FDFA)
                              : Colors.white,
                          border: Border.all(
                            color: _depositMethod == 'online'
                                ? const Color(0xFF0D9488)
                                : Colors.grey.shade300,
                            width: _depositMethod == 'online' ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _depositMethod == 'online'
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: _depositMethod == 'online'
                                  ? const Color(0xFF0D9488)
                                  : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Pay via Razorpay',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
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
              const SizedBox(height: 20),
              const Text(
                'REFERENCE NOTE (OPTIONAL)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.grey,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
                decoration: InputDecoration(
                  hintText: _depositMethod == 'online'
                      ? 'E.g., Settled via Razorpay'
                      : 'E.g., Given to admin in person',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Contact Admin
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ADMIN SUPPORT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Contact admin for cash handover coordination.',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                launchUrl(Uri.parse('tel:+919455791624')),
                            icon: const Icon(
                              Icons.phone,
                              size: 14,
                              color: Colors.blue,
                            ),
                            label: const Text(
                              'Call Admin',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse('mailto:support@greenwashco.in'),
                            ),
                            icon: const Icon(
                              Icons.mail,
                              size: 14,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Email Admin',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: const BorderSide(
                                  color: Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading || maxAvailable <= 0 ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _depositMethod == 'online'
                        ? const Color(0xFF0D9488)
                        : Colors.orange,
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          maxAvailable <= 0
                              ? 'No Cash Available'
                              : (_depositMethod == 'online'
                                    ? 'Pay ₹${_amountController.text} Online'
                                    : 'Request ₹${_amountController.text} Deposit'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
