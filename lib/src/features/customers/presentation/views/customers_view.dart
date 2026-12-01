import 'package:greenwashco_vendor/core/api/api_client.dart';
import 'package:greenwashco_vendor/src/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/customer_controller.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:io';
import 'package:intl/intl.dart';
// import 'package:url_launcher/url_launcher.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/controllers/service_controller.dart';
import 'package:greenwashco_vendor/src/features/services/presentation/controllers/laundry_service_controller.dart';
import 'package:greenwashco_vendor/src/features/profile/presentation/controllers/profile_controller.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/widgets/summary_chart.dart';
import 'package:greenwashco_vendor/core/utils/order_item_display.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/core/widgets/app_snack_bar.dart';

String _formatCurrency(dynamic value) {
  if (value == null) return '₹0';
  final s = value.toString();
  return s.startsWith('₹') ? s : '₹$s';
}

class CustomersView extends ConsumerStatefulWidget {
  const CustomersView({super.key});

  @override
  ConsumerState<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends ConsumerState<CustomersView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Sync controller with current state if any
    _searchController.text = ref.read(customerControllerProvider).searchQuery;

    // Maintain sync if state changes from elsewhere
    ref.listenManual(customerControllerProvider, (prev, next) {
      if (next.searchQuery != _searchController.text && !next.isLoading) {
        _searchController.text = next.searchQuery;
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerControllerProvider);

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
                          'My Customers',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Customer directory',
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
            Expanded(
              child: state.isLoading && state.customers.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(customerControllerProvider.notifier)
                          .refresh(),
                      color: AppColors.primary,
                      child: state.customers.isEmpty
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
                          : _buildCustomerList(context, state, ref),
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => _showAddCustomerForm(context, ref),
            borderRadius: BorderRadius.circular(18),
            splashColor: Colors.white.withValues(alpha: 0.15),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_add_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Add customer',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 80,
            color: AppColors.slate300,
          ),
          const SizedBox(height: 16),
          const Text(
            'No customers found',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerList(
    BuildContext context,
    CustomerState state,
    WidgetRef ref,
  ) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          _buildSummaryStats(state),
          const SizedBox(height: 16),

          // Growth Chart
          _buildGrowthChart(),
          const SizedBox(height: 24),

          // Directory Header & Search
          _buildDirectoryHeader(),
          const SizedBox(height: 16),

          // Customer List
          state.filteredCustomers.isEmpty && state.searchQuery.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 48,
                        color: AppColors.slate300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No matching customers found for "${state.searchQuery}"',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.filteredCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = state.filteredCustomers[index];
                    return _buildEnhancedCustomerCard(context, customer, index);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildSummaryStats(CustomerState state) {
    final stats = state.stats;
    final total =
        stats['totalCustomers']?.toString() ?? '${state.customers.length}';
    final newCount = stats['newCustomers']?.toString() ?? '0';
    final active = stats['activeCustomers']?.toString() ?? '0';
    final outstanding = stats['outstandingTotal'];
    final outstandingStr = outstanding != null
        ? (outstanding.toString().startsWith('₹')
              ? outstanding.toString()
              : '₹$outstanding')
        : '₹0';

    return Row(
      children: [
        _buildStatCard(
          'Total',
          total,
          Icons.people_outline_rounded,
          AppColors.success,
        ),
        const SizedBox(width: 8),
        _buildStatCard(
          'New',
          newCount,
          Icons.person_add_outlined,
          AppColors.primaryMid,
        ),
        const SizedBox(width: 8),
        _buildStatCard(
          'Active',
          active,
          Icons.verified_user_outlined,
          const Color(0xFF7C3AED),
        ),
        const SizedBox(width: 8),
        _buildStatCard(
          'Due',
          outstandingStr,
          Icons.account_balance_wallet_outlined,
          AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrowthChart() {
    // Mock growth data
    final growthData = [
      {'name': 'Wed', 'orders': 4},
      {'name': 'Thu', 'orders': 4},
      {'name': 'Fri', 'orders': 5},
      {'name': 'Sat', 'orders': 4},
      {'name': 'Sun', 'orders': 3},
      {'name': 'Mon', 'orders': 3},
      {'name': 'Tue', 'orders': 3},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
          width: 1.5,
        ),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Customer growth',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Last 7 Days',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.trending_up, color: AppColors.success, size: 14),
                    SizedBox(width: 4),
                    Text(
                      '+12%',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 120, // Keep the "chhota" (small) height
            child: SummaryChart(data: growthData, isRevenue: false),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectoryHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Customer Directory',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (v) =>
              ref.read(customerControllerProvider.notifier).setSearchQuery(v),
          decoration: InputDecoration(
            hintText: 'Search by name, phone or ID',
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    onPressed: () {
                      _searchController.clear();
                      ref
                          .read(customerControllerProvider.notifier)
                          .setSearchQuery('');
                    },
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedCustomerCard(
    BuildContext context,
    dynamic customer,
    int index,
  ) {
    final name = (customer['name'] ?? 'Guest Customer').toString();
    final phone = (customer['phone'] ?? '').toString();
    final orderCount = customer['orderCount'] ?? 0;
    final spend = _formatCurrency(customer['spend']);
    final balance = customer['balance'];
    final balanceVal = double.tryParse(balance?.toString() ?? '0') ?? 0;
    final hasBalance = balanceVal > 0;

    return GestureDetector(
      onTap: () => _showCustomerDetails(context, customer),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.slate200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'C',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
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
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (phone.isNotEmpty)
                    Text(
                      phone,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      size: 11,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$orderCount orders',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      spend,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (hasBalance) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '₹${balanceVal.toStringAsFixed(0)} due',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.slate300,
            ),
          ],
        ),
      ).animate().fadeIn(delay: (index * 40).ms).slideY(begin: 0.05),
    );
  }

  void _showCustomerDetails(BuildContext context, dynamic customer) {
    final id = customer['id'] ?? customer['_id'] ?? '';
    SafeNav.showSheet(
      context,
      (ctx) => _CustomerDetailsModal(customer: customer),
      key: 'CustomerDetailsModal_$id',
    );
  }

  void _showAddCustomerForm(BuildContext context, WidgetRef ref) {
    SafeNav.showSheet(
      context,
      (ctx) => _AddCustomerModal(),
      key: 'AddCustomerModal_new',
    );
  }
}

class _AddCustomerModal extends ConsumerStatefulWidget {
  final dynamic customer;
  const _AddCustomerModal({this.customer});

  @override
  ConsumerState<_AddCustomerModal> createState() => _AddCustomerModalState();
}

class _AddCustomerModalState extends ConsumerState<_AddCustomerModal> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?['name']);
    String rawPhone =
        (widget.customer?['phoneNumber'] ??
                widget.customer?['phone'] ??
                widget.customer?['user']?['phone'] ??
                '')
            .toString();
    if (rawPhone.startsWith('+91')) rawPhone = rawPhone.substring(3);
    if (rawPhone.startsWith('91') && rawPhone.length == 12) {
      rawPhone = rawPhone.substring(2);
    }
    _phoneController = TextEditingController(text: rawPhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customerControllerProvider);
    final isLoading = state.isLoading;
    final isEdit = widget.customer != null;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        left: 32,
        right: 32,
        top: 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEdit ? 'Edit customer' : 'Register customer',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isEdit
                ? 'Update customer contact information'
                : 'Enter customer details for manual record',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 32),
          _buildFieldLabel('Full name'),
          TextField(
            controller: _nameController,
            decoration: _inputDecoration('e.g. John Doe', Icons.person_outline),
          ),
          const SizedBox(height: 20),
          _buildFieldLabel('Phone number'),
          TextField(
            controller: _phoneController,
            decoration: _inputDecoration(
              'e.g. 9876543210',
              Icons.phone_outlined,
            ),
            keyboardType: TextInputType.number,
            maxLength: 10,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
          ),


          const SizedBox(height: 40),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (_nameController.text.isEmpty ||
                          _phoneController.text.isEmpty) {
                        AppSnackBar.error(
                          context,
                          'Please enter name and phone number',
                        );
                        return;
                      }

                      if (_phoneController.text.length != 10) {
                        AppSnackBar.error(
                          context,
                          'Phone number must be exactly 10 digits',
                        );
                        return;
                      }

                      final firstDigit = int.tryParse(_phoneController.text[0]) ?? 0;
                      if (firstDigit < 6) {
                        AppSnackBar.error(
                          context,
                          'Enter a valid Indian mobile number (starts with 6, 7, 8 or 9)',
                        );
                        return;
                      }


                      final data = {
                        'fullName': _nameController.text.trim(),
                        'phoneNumber': _phoneController.text.trim(),
                      };

                      final success = isEdit
                          ? await ref
                                .read(customerControllerProvider.notifier)
                                .updateCustomer(
                                  widget.customer['id'] ??
                                      widget.customer['_id'],
                                  data,
                                )
                          : await ref
                                .read(customerControllerProvider.notifier)
                                .addCustomer(data);

                      if (success && context.mounted) {
                        Navigator.pop(context);
                        AppSnackBar.success(
                          context,
                          isEdit
                              ? 'Customer updated successfully!'
                              : 'Customer registered successfully!',
                        );
                      } else if (context.mounted) {
                        final error = ref
                            .read(customerControllerProvider)
                            .error;
                        AppSnackBar.error(
                          context,
                          error ?? 'Failed to save customer. Please try again.',
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      isEdit ? 'Update details' : 'Save customer',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AppColors.textSecondary,
          letterSpacing: 1,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      filled: true,
      fillColor: AppColors.slate50,
      counterText: '',
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _CustomerDetailsModal extends ConsumerStatefulWidget {
  final dynamic customer;
  const _CustomerDetailsModal({required this.customer});

  @override
  ConsumerState<_CustomerDetailsModal> createState() =>
      _CustomerDetailsModalState();
}

class _CustomerDetailsModalState extends ConsumerState<_CustomerDetailsModal> {
  // final bool _isHistoryLoading = false;
  bool _receiptLoading = false;
  bool _isActionInProgress = false;

  // Future<void> _openWhatsApp(String rawPhone, {String message = ''}) async {
  //   final phone = rawPhone.replaceAll(RegExp(r'\D'), '');
  //   if (phone.isEmpty) return;
  //   final e164 = phone.startsWith('91') ? phone : '91$phone';
  //   final uri = Uri.parse(
  //     'https://wa.me/$e164?text=${Uri.encodeComponent(message)}',
  //   );
  //   try {
  //     await launchUrl(uri, mode: LaunchMode.externalApplication);
  //   } catch (_) {
  //     // WhatsApp not installed or URL cannot be launched — silently ignore
  //   }
  // }

  Future<void> _shareAllOrdersPdfAndInvoice(BuildContext context) async {
    if (_receiptLoading || _isActionInProgress) return;
    setState(() {
      _receiptLoading = true;
      _isActionInProgress = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
      final notifier = ref.read(customerControllerProvider.notifier);

      // Fetch due and paid orders from the same accurate endpoint the order history modal uses
      final dueResult = await notifier.fetchDueInvoice(id, type: 'due');
      final paidResult = await notifier.fetchDueInvoice(id, type: 'paid');

      final dueOrders = (dueResult['orders'] as List? ?? [])
          .map(
            (o) =>
                Map<String, dynamic>.from(o as Map)..['paymentStatus'] = 'Due',
          )
          .toList();
      final paidOrders = (paidResult['orders'] as List? ?? [])
          .map(
            (o) =>
                Map<String, dynamic>.from(o as Map)..['paymentStatus'] = 'Paid',
          )
          .toList();

      // totalDue from backend is accurate (reflects settlements)
      final totalDue =
          double.tryParse(dueResult['totalDue']?.toString() ?? '0') ?? 0.0;
      final totalPaid =
          double.tryParse(paidResult['totalDue']?.toString() ?? '0') ?? 0.0;

      // Merge: due orders first (most urgent), then paid orders
      final allOrders = [...dueOrders, ...paidOrders];

      if (allOrders.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('No orders found to generate statement/invoice.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final name = (widget.customer['name'] ?? 'Customer').toString();
      // Override customer balance with accurate totalDue so the PDF banner is correct
      final customerWithDue = Map<String, dynamic>.from(
        widget.customer is Map
            ? (widget.customer as Map).cast<String, dynamic>()
            : <String, dynamic>{},
      )..['balance'] = totalDue;

      final pdfBytes = await _buildReceiptPdfBytes(
        customerWithDue,
        allOrders,
        'All',
      );
      final tmpDir = await getTemporaryDirectory();
      final safeName = name.replaceAll(RegExp(r'[^\w]'), '_');
      final dateStr = DateTime.now().toLocal().toString().split(
        ' ',
      )[0]; // YYYY-MM-DD
      final file = File('${tmpDir.path}/Statement_${safeName}_$dateStr.pdf');
      await file.writeAsBytes(pdfBytes);

      final grandTotal = totalDue + totalPaid;
      final text =
          'Dear $name,\n\n'
          'Here is your complete order statement:\n'
          '• Total Orders: ${allOrders.length}\n'
          '• Grand Total: ₹${grandTotal.toStringAsFixed(2)}\n'
          '• Amount Paid: ₹${totalPaid.toStringAsFixed(2)}\n'
          '• Outstanding Due: ₹${totalDue.toStringAsFixed(2)}\n\n'
          'Please find the attached PDF with the full order breakdown.\n\n'
          'Thank you,\nDifwa Team';

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/pdf',
              name: 'Statement_${safeName}_$dateStr.pdf',
            ),
          ],
          text: text,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not share statement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _receiptLoading = false;
          _isActionInProgress = false;
        });
      }
    }
  }

  void _showHistory(BuildContext context) async {
    final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
    await SafeNav.showSheet(
      context,
      (ctx) => _OrderHistoryModal(customer: widget.customer),
      key: 'OrderHistoryModal_$id',
    );
  }

  void _showSettleModal(BuildContext context) {
    if (_isActionInProgress) return;
    setState(() => _isActionInProgress = true);

    final controller = TextEditingController(
      text: '${widget.customer['balance'] ?? 0}',
    );
    final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';

    SafeNav.showDlg(
      context,
      (ctx) => AlertDialog(
        title: const Text('Settle Balance'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Amount to Settle (₹)',
            prefixText: '₹',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(controller.text) ?? 0;
              final ok = await ref
                  .read(customerControllerProvider.notifier)
                  .settleDue(
                    widget.customer['id'] ?? widget.customer['_id'],
                    amount,
                  );
              if (ok && context.mounted) {
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(ctx); // Close dialog
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) {
                    Navigator.pop(context); // Close details bottom sheet
                  }
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Balance settled!')),
                  );
                });
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
      key: 'SettleBalanceModal_$id',
    ).then((_) {
      if (mounted) setState(() => _isActionInProgress = false);
    });
  }

  void _shareReceiptToCustomer(BuildContext context) async {
    if (_receiptLoading || _isActionInProgress) return;
    setState(() {
      _receiptLoading = true;
      _isActionInProgress = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
      // Use the same dedicated endpoint the order history "due" tab uses —
      // it reflects settled amounts correctly, unlike a client-side paymentStatus filter.
      final result = await ref
          .read(customerControllerProvider.notifier)
          .fetchDueInvoice(id, type: 'due');

      final dueOrders = (result['orders'] as List?) ?? [];
      // totalDue from the backend is accurate (after settlements)
      final totalDue =
          double.tryParse(result['totalDue']?.toString() ?? '0') ?? 0.0;

      if (dueOrders.isEmpty || totalDue <= 0) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('No pending due orders found for this customer.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final name = (widget.customer['name'] ?? 'Customer').toString();
      // Pass totalDue as the customer's balance so the PDF banner is accurate
      final customerWithDue = Map<String, dynamic>.from(
        widget.customer is Map
            ? (widget.customer as Map).cast<String, dynamic>()
            : <String, dynamic>{},
      )..['balance'] = totalDue;

      final pdfBytes = await _buildReceiptPdfBytes(
        customerWithDue,
        dueOrders,
        'Pending',
      );
      final tmpDir = await getTemporaryDirectory();
      final safeName = name.replaceAll(RegExp(r'[^\w]'), '_');
      final dateStr = DateTime.now().toLocal().toString().split(
        ' ',
      )[0]; // YYYY-MM-DD
      final file = File('${tmpDir.path}/DueReceipt_${safeName}_$dateStr.pdf');
      await file.writeAsBytes(pdfBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/pdf',
              name: 'DueReceipt_${safeName}_$dateStr.pdf',
            ),
          ],
          text:
              'Dear $name, your outstanding balance is Rs.${totalDue.toStringAsFixed(2)}. '
              'Please find the attached due orders receipt and settle at your earliest convenience.',
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Could not generate PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _receiptLoading = false;
          _isActionInProgress = false;
        });
      }
    }
  }

  void _showOrderForm(BuildContext context) async {
    if (_isActionInProgress) return;
    setState(() => _isActionInProgress = true);
    try {
      final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
      await SafeNav.showSheet(
        context,
        (ctx) => _ManualOrderModal(customer: widget.customer),
        key: 'ManualOrderModal_$id',
      );
    } finally {
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  void _showSubscriptionForm(BuildContext context) async {
    if (_isActionInProgress) return;
    setState(() => _isActionInProgress = true);
    try {
      final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
      await SafeNav.showSheet(
        context,
        (ctx) => _ManualSubscriptionModal(customer: widget.customer),
        key: 'ManualSubscriptionModal_$id',
      );
    } finally {
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  void _showCustomerSubscriptions(BuildContext context) async {
    if (_isActionInProgress) return;
    setState(() => _isActionInProgress = true);
    try {
      final id = (widget.customer['id'] ?? widget.customer['_id'] ?? '')
          .toString();
      final subs = await ref
          .read(customerControllerProvider.notifier)
          .fetchSubscriptions(id);
      if (!context.mounted) return;
      await SafeNav.showSheet(
        context,
        (ctx) => _CustomerSubscriptionsModal(
          customer: widget.customer,
          subscriptions: subs,
        ),
        key: 'CustomerSubscriptionsModal_$id',
      );
    } finally {
      if (mounted) setState(() => _isActionInProgress = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    final name = (c['name'] ?? 'Guest').toString();
    final phone = (c['phone'] ?? '').toString();
    final rawAddr = c['address'];
    final address = rawAddr is String
        ? rawAddr
        : (rawAddr != null ? rawAddr.toString() : '');
    final status = (c['status'] ?? '').toString();
    final totalOrders = '${c['orderCount'] ?? 0}';
    final totalSpent = _formatCurrency(c['spend']);
    final lastOrder = (c['lastOrder'] ?? '').toString();
    final customerSince = (c['memberSince'] ?? c['createdAt'] ?? '').toString();
    final isManual = c['isManual'] as bool? ?? false;
    final type = isManual ? 'Business' : 'Home';
    final balanceRaw = c['balance'];
    final balanceNum =
        double.tryParse(balanceRaw?.toString().replaceAll('₹', '') ?? '0') ?? 0;
    final balance = balanceNum;

    String fmtDate(String raw) {
      if (raw.isEmpty) return '—';
      try {
        final d = DateTime.parse(raw);
        return '${d.day} ${['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}';
      } catch (_) {
        return raw;
      }
    }

    Widget overviewRow(String label, String value, {Color? valueColor}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              const Icon(Icons.circle, size: 6, color: AppColors.slate300),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: valueColor ?? AppColors.textPrimary,
                ),
              ),
            ],
          ),
        );

    Widget actionRow(
      IconData icon,
      String label,
      Color iconBg,
      Color iconColor,
      VoidCallback? onTap,
    ) => Opacity(
      opacity: onTap == null ? 0.5 : 1.0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.slate300,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header row
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.12,
                        ),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'C',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                if (status.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status == 'VIP'
                                          ? const Color(0xFFF3E8FF)
                                          : AppColors.successLight,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        color: status == 'VIP'
                                            ? const Color(0xFF6D28D9)
                                            : AppColors.success,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (status.isNotEmpty)
                              Text(
                                status == 'VIP' ? 'VIP Customer' : status,
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _isActionInProgress
                            ? null
                            : () => SafeNav.showSheet(
                                context,
                                (ctx) => _AddCustomerModal(customer: c),
                                key: 'AddCustomerModal_${c['id'] ?? c['_id']}',
                              ),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: AppColors.primaryMid,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Contact info
                  if (phone.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 16,
                          color: AppColors.slate400,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          phone,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: _isActionInProgress
                              ? null
                              : () => _shareAllOrdersPdfAndInvoice(context),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF25D366,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              size: 16,
                              color: Color(0xFF25D366),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (address.isNotEmpty) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: AppColors.slate400,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            address,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (type.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.category_outlined,
                          size: 16,
                          color: AppColors.slate400,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          type,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Customer Overview
                  const Text(
                    'CUSTOMER OVERVIEW',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  overviewRow('Total Orders', totalOrders),
                  overviewRow(
                    'Total Spent',
                    totalSpent,
                    valueColor: AppColors.primary,
                  ),
                  overviewRow(
                    'Outstanding',
                    '₹$balance',
                    valueColor: balance > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                  if (lastOrder.isNotEmpty)
                    overviewRow('Last Order', fmtDate(lastOrder)),
                  if (customerSince.isNotEmpty)
                    overviewRow('Customer Since', fmtDate(customerSince)),

                  // Due balance settle row
                  if (balance > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.warning,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '₹$balance due balance',
                              style: const TextStyle(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _showSettleModal(context),
                            child: const Text(
                              'Settle',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Actions
                  const Text(
                    'ACTIONS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  actionRow(
                    Icons.receipt_long_outlined,
                    'View Orders',
                    AppColors.primaryLight,
                    AppColors.primary,
                    _isActionInProgress ? null : () => _showHistory(context),
                  ),
                  const Divider(height: 1),
                  actionRow(
                    Icons.calendar_month_outlined,
                    'View Subscriptions',
                    AppColors.primaryLight,
                    AppColors.primaryMid,
                    _isActionInProgress
                        ? null
                        : () => _showCustomerSubscriptions(context),
                  ),
                  const Divider(height: 1),
                  actionRow(
                    Icons.chat_rounded,
                    'WhatsApp',
                    const Color(0xFFE8FFF1),
                    const Color(0xFF25D366),
                    _isActionInProgress
                        ? null
                        : () => _shareAllOrdersPdfAndInvoice(context),
                  ),
                  const Divider(height: 1),
                  if (balance > 0) ...[
                    actionRow(
                      Icons.picture_as_pdf_rounded,
                      'Share Due Receipt',
                      const Color(0xFFE8F5E9),
                      AppColors.success,
                      _isActionInProgress
                          ? null
                          : () => _shareReceiptToCustomer(context),
                    ),
                    const Divider(height: 1),
                  ],
                  actionRow(
                    Icons.edit_outlined,
                    'Edit Customer',
                    AppColors.primaryLight,
                    AppColors.primaryMid,
                    _isActionInProgress
                        ? null
                        : () => SafeNav.showSheet(
                            context,
                            (ctx) => _AddCustomerModal(customer: c),
                            key: 'AddCustomerModal_${c['id'] ?? c['_id']}',
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Bottom buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    onPressed: _isActionInProgress
                        ? null
                        : () => _showOrderForm(context),
                    icon: Icons.add_shopping_cart_rounded,
                    label: 'New order',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionButton(
                    onPressed: _isActionInProgress
                        ? null
                        : () => _showSubscriptionForm(context),
                    icon: Icons.calendar_today_rounded,
                    label: 'Subscription',
                    color: AppColors.primaryMid,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final Color? color;
  const _ActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _OrderHistoryModal extends ConsumerStatefulWidget {
  final dynamic customer;
  const _OrderHistoryModal({required this.customer});

  @override
  ConsumerState<_OrderHistoryModal> createState() => _OrderHistoryModalState();
}

class _OrderHistoryModalState extends ConsumerState<_OrderHistoryModal> {
  String _activeTab = 'due';
  bool _isLoading = false;
  List<dynamic> _orders = [];
  double _totalDue = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoading = true);
    try {
      final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';
      final result = await ref
          .read(customerControllerProvider.notifier)
          .fetchDueInvoice(id, type: _activeTab);
      if (mounted) {
        setState(() {
          _orders = (result['orders'] as List?) ?? [];
          _totalDue =
              double.tryParse(result['totalDue']?.toString() ?? '0') ?? 0.0;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _switchTab(String tab) {
    if (_activeTab == tab) return;
    setState(() {
      _activeTab = tab;
    });
    _fetchOrders();
  }

  void _showSettleModal(BuildContext context) {
    final controller = TextEditingController(
      text: _totalDue.toStringAsFixed(0),
    );
    final id = widget.customer['id'] ?? widget.customer['_id'] ?? '';

    SafeNav.showDlg(
      context,
      (ctx) => AlertDialog(
        title: const Text('Settle Balance'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Amount to Settle (₹)',
            prefixText: '₹',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(controller.text) ?? 0;
              final ok = await ref
                  .read(customerControllerProvider.notifier)
                  .settleDue(
                    widget.customer['id'] ?? widget.customer['_id'],
                    amount,
                  );
              if (ok && context.mounted) {
                Navigator.pop(ctx); // Close dialog
                _fetchOrders(); // Refresh lists
                ref
                    .read(customerControllerProvider.notifier)
                    .refresh(force: true); // Update parent customer entry
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
      key: 'SettleBalanceModal_$id',
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.customer['name'] ?? 'Customer').toString();
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'C',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        "Billing & Order History",
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),

          // Total Due Banner
          if (_activeTab == 'due' && _totalDue > 0)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Outstanding Balance: ₹${_totalDue.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _showSettleModal(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warning,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                    ),
                    child: const Text(
                      'Settle',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Tab Toggle Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.slate100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _switchTab('due'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _activeTab == 'due'
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _activeTab == 'due'
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Due Orders',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _activeTab == 'due'
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _switchTab('paid'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _activeTab == 'paid'
                              ? Colors.white
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _activeTab == 'paid'
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            'Paid Orders',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _activeTab == 'paid'
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 16),

          // Orders List / Loader
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _orders.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _activeTab == 'due'
                              ? Icons.check_circle_outline_rounded
                              : Icons.history_rounded,
                          size: 48,
                          color: AppColors.slate200,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _activeTab == 'due'
                              ? 'No outstanding due orders'
                              : 'No paid orders found',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    itemCount: _orders.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 24),
                    itemBuilder: (ctx, idx) {
                      final order = _orders[idx];

                      String formattedDate = '';
                      try {
                        final date = DateTime.parse(
                          order['createdAt'] ?? order['date'],
                        );
                        formattedDate = DateFormat(
                          'dd-MM, hh:mm a',
                        ).format(date);
                      } catch (e) {
                        formattedDate = order['date'] ?? 'N/A';
                      }

                      final status = (order['status'] ?? 'PENDING')
                          .toString()
                          .toUpperCase();
                      // final isDelivered = status == 'DELIVERED';

                      String productDetails = '';
                      if (order['items'] != null &&
                          (order['items'] as List).isNotEmpty) {
                        final items = order['items'] as List;
                        productDetails = items
                            .map(
                              (i) =>
                                  "${i['quantity']}x ${getItemDisplayName(i)}",
                            )
                            .join(', ');
                      } else {
                        productDetails = order['product'] ?? 'No Item';
                      }

                      String rawId =
                          (order['orderId'] ??
                                  order['id'] ??
                                  order['_id'] ??
                                  '')
                              .toString();
                      String idSegment = '';
                      if (rawId.contains('-')) {
                        idSegment = rawId.split('-').last.toUpperCase();
                      } else if (rawId.length > 8) {
                        idSegment = rawId
                            .substring(rawId.length - 8)
                            .toUpperCase();
                      } else {
                        idSegment = rawId.toUpperCase();
                      }
                      String displayId = idSegment.isEmpty
                          ? 'N/A'
                          : '#$idSegment';

                      return Row(
                        children: [
                          SizedBox(
                            width: 85,
                            child: Text(
                              displayId,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  productDetails,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Builder(
                            builder: (context) {
                              final rawPrice =
                                  order['totalAmount'] ?? order['price'] ?? 0;
                              final price =
                                  double.tryParse(rawPrice.toString()) ?? 0.0;
                              return Text(
                                '₹${price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              status,
                              style: const TextStyle(
                                color: AppColors.primaryMid,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),

          const Divider(height: 1),

          // Footer
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Showing ${_orders.length} orders",
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: const BorderSide(color: AppColors.slate200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                  child: const Text(
                    'Close Details',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Session-scoped address cache: customerId → saved addresses.
// Shared between order and subscription modals so addresses persist
// across modal opens and are visible in both flows.
final Map<String, List<Map<String, dynamic>>> _customerAddressCache = {};

class _ManualOrderModal extends ConsumerStatefulWidget {
  final dynamic customer;
  const _ManualOrderModal({required this.customer});
  @override
  ConsumerState<_ManualOrderModal> createState() => _ManualOrderModalState();
}

class _ManualOrderModalState extends ConsumerState<_ManualOrderModal> {
  final List<Map<String, dynamic>> _cart = [];
  String? _selectedSlot;
  bool _slotsLoading = false;
  bool _isSubmitting = false;
  String? _paymentStatus;
  String _pickerTab = 'services';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _chargeLabelController = TextEditingController();
  final TextEditingController _chargeAmountController = TextEditingController();
  List<Map<String, dynamic>> _savedAddresses = [];
  int _selectedAddressIndex = -1;
  final TextEditingController _newAddressController = TextEditingController();
  bool _showAddNewAddress = false;
  String _newAddressLabel = 'Home';
  bool _isSavingAddress = false;

  final TextEditingController _floorNumberController = TextEditingController(
    text: '0',
  );
  bool _hasLift = true;

  double _calculatedDeliveryFee = 0.0;
  //
  double _calculatedWeatherSurgeFee = 0.0;
  double _calculatedNightSurgeFee = 0.0;
  double _calculatedFloorChargeFee = 0.0;
  bool _isCalculatingCost = false;

  @override
  void initState() {
    super.initState();
    _initAddresses();
    _floorNumberController.addListener(_onFloorNumberChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshSlots();
      _updateCostSummary();
    });
  }

  void _onFloorNumberChanged() {
    _updateCostSummary();
  }

  String get _customerId =>
      (widget.customer['id'] ?? widget.customer['_id'] ?? '').toString();

  void _initAddresses() {
    final cached = _customerAddressCache[_customerId];
    if (cached != null && cached.isNotEmpty) {
      _savedAddresses = List.from(cached);
      _selectedAddressIndex = 0;
      return;
    }
    final customer = widget.customer;
    final rawAddresses = customer['addresses'];
    if (rawAddresses is List && rawAddresses.isNotEmpty) {
      _savedAddresses = rawAddresses.map<Map<String, dynamic>>((addr) {
        if (addr is Map) {
          final m = Map<String, dynamic>.from(addr);
          m['label'] =
              (addr['label'] ?? addr['type'] ?? addr['addressType'] ?? 'Home')
                  .toString();
          m['address'] =
              (addr['address'] ?? addr['fullAddress'] ?? addr['street'] ?? '')
                  .toString();
          return m;
        }
        return {'label': 'Home', 'address': addr.toString()};
      }).toList();
    } else {
      final singleAddr = (customer['address'] ?? '').toString();
      if (singleAddr.isNotEmpty) {
        _savedAddresses = [
          {'label': 'Home', 'address': singleAddr},
        ];
      }
    }
    if (_savedAddresses.isNotEmpty) {
      _selectedAddressIndex = 0;
      _customerAddressCache[_customerId] = List.from(_savedAddresses);
    }
  }

  @override
  void dispose() {
    _floorNumberController.removeListener(_onFloorNumberChanged);
    _searchController.dispose();
    _newAddressController.dispose();
    _floorNumberController.dispose();
    _chargeLabelController.dispose();
    _chargeAmountController.dispose();
    super.dispose();
  }

  Future<void> _refreshSlots() async {
    setState(() => _slotsLoading = true);
    await ref.read(profileControllerProvider.notifier).fetchSlotAvailability();
    if (mounted) setState(() => _slotsLoading = false);
  }

  Future<void> _updateCostSummary() async {
    if (_cart.isEmpty) {
      if (mounted) {
        setState(() {
          _calculatedDeliveryFee = 0.0;
          _calculatedWeatherSurgeFee = 0.0;
          _calculatedNightSurgeFee = 0.0;
          _calculatedFloorChargeFee = 0.0;
        });
      }
      return;
    }

    Map<String, dynamic>? selectedAddr;
    if (_selectedAddressIndex >= 0 &&
        _selectedAddressIndex < _savedAddresses.length) {
      selectedAddr = _savedAddresses[_selectedAddressIndex];
    }

    double userLat = 0.0;
    double userLng = 0.0;
    String? addressId;

    if (selectedAddr != null) {
      addressId = selectedAddr['_id'] ?? selectedAddr['id'];
      final coords = selectedAddr['coordinates'];
      if (coords is Map) {
        userLat =
            (coords['latitude'] ?? coords['lat'] as num?)?.toDouble() ?? 0.0;
        userLng =
            (coords['longitude'] ?? coords['lng'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final retailerId = ref.read(authControllerProvider).user?.id;
    if (retailerId == null) return;

    if (mounted) setState(() => _isCalculatingCost = true);

    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.post(
        '/delivery-charge/calculate',
        data: {
          'vendorId': retailerId,
          'customerId': widget.customer['id'] ?? widget.customer['_id'],
          'addressId': ?addressId,
          if (userLat != 0.0) 'userLat': userLat,
          if (userLng != 0.0) 'userLng': userLng,
          'items': _cart
              .where((item) => item['itemType'] != 'charge')
              .map(
                (item) => {'product': item['id'], 'quantity': item['quantity']},
              )
              .toList(),
          'hasEmptyBottles': false,
          'returnedBottlesCount': 0,
          'floorNumber': int.tryParse(_floorNumberController.text) ?? 0,
          'hasLift': _hasLift,
        },
      );

      if (response != null && response['success'] == true && mounted) {
        setState(() {
          _calculatedDeliveryFee = (response['deliveryFee'] as num? ?? 0.0)
              .toDouble();
          _calculatedWeatherSurgeFee =
              (response['weatherSurgeFee'] as num? ?? 0.0).toDouble();
          _calculatedNightSurgeFee = (response['nightSurgeFee'] as num? ?? 0.0)
              .toDouble();
          _calculatedFloorChargeFee =
              (response['floorChargeFee'] as num? ?? 0.0).toDouble();
        });
      }
    } catch (e) {
      debugPrint('Error calculating charges: $e');
    } finally {
      if (mounted) setState(() => _isCalculatingCost = false);
    }
  }

  double get _totalAmount => _cart.fold(0.0, (sum, item) {
    if (item['itemType'] == 'charge') {
      return sum + (item['amount'] as num? ?? 0);
    }
    return sum + ((item['unitPrice'] as num? ?? 0) * (item['quantity'] as num? ?? 0));
  });

  int _cartIndexFor(String serviceId, String unit) => _cart.indexWhere(
      (item) => item['itemType'] == 'service' && item['id'] == serviceId && item['unit'] == unit);

  int _productCartIndexFor(String productId) => _cart
      .indexWhere((item) => item['itemType'] == 'product' && item['id'] == productId);

  double get _calculatedTotal =>
      _totalAmount +
      _calculatedDeliveryFee +
      0.0 +
      _calculatedWeatherSurgeFee +
      _calculatedNightSurgeFee +
      _calculatedFloorChargeFee;

  Widget _buildCostRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  String get _deliveryAddress {
    if (_showAddNewAddress) return _newAddressController.text;
    if (_selectedAddressIndex >= 0 &&
        _selectedAddressIndex < _savedAddresses.length) {
      return _savedAddresses[_selectedAddressIndex]['address'] as String? ?? '';
    }
    return '';
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final success = await ref
          .read(customerControllerProvider.notifier)
          .createOrder({
            'customerId': widget.customer['id'] ?? widget.customer['_id'],
            'items': _cart.map((i) {
              switch (i['itemType']) {
                case 'product':
                  return {
                    'type': 'product',
                    'productId': i['id'],
                    'quantity': i['quantity'],
                  };
                case 'charge':
                  return {
                    'type': 'charge',
                    'label': i['label'],
                    'amount': i['amount'],
                  };
                default:
                  return {
                    'type': 'service',
                    'serviceId': i['id'],
                    'unit': i['unit'],
                    'quantity': i['quantity'],
                  };
              }
            }).toList(),
            'paymentStatus': _paymentStatus!,
            'paymentMethod': _paymentStatus == 'Due' ? 'PayLater' : 'Cash',
            'deliverySlot': _selectedSlot,
            'deliveryAddress': _deliveryAddress,
            'totalAmount': _calculatedTotal,
            'floorNumber': int.tryParse(_floorNumberController.text) ?? 0,
            'hasLift': _hasLift,
            'deliveryFee': _calculatedDeliveryFee,
            'weatherSurgeFee': _calculatedWeatherSurgeFee,
            'nightSurgeFee': _calculatedNightSurgeFee,
            'floorChargeFee': _calculatedFloorChargeFee,
          });
      if (success && mounted) {
        nav.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Order created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      final isSlotError = msg.toLowerCase().contains('slot');
      if (isSlotError) {
        setState(() => _selectedSlot = null);
        _refreshSlots();
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isSlotError ? Colors.orange : Colors.red,
        ),
      );
    }
  }

  Future<void> _saveNewAddress() async {
    final addr = _newAddressController.text.trim();
    if (addr.isEmpty) return;

    setState(() => _isSavingAddress = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      final response = await apiClient.post(
        '/retailer/customers/$_customerId/address',
        data: {
          'fullAddress': addr,
          'label': _newAddressLabel,
          'floorNumber': int.tryParse(_floorNumberController.text) ?? 0,
          'hasLift': _hasLift,
        },
      );
      final saved = response is Map ? response['data'] : null;
      final entry = saved is Map
          ? {
              'label': (saved['label'] ?? _newAddressLabel).toString(),
              'address': (saved['fullAddress'] ?? addr).toString(),
              '_id': saved['_id']?.toString(),
              'coordinates': saved['coordinates'],
            }
          : {'label': _newAddressLabel, 'address': addr};

      if (!mounted) return;
      setState(() {
        _savedAddresses.add(entry);
        _selectedAddressIndex = _savedAddresses.length - 1;
        _showAddNewAddress = false;
        _newAddressLabel = 'Home';
        _newAddressController.clear();
        _isSavingAddress = false;
      });
      _customerAddressCache[_customerId] = List.from(_savedAddresses);
      _updateCostSummary();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingAddress = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to save address: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _addToCart(dynamic service, String unit) {
    final sid = (service['id'] ?? service['_id'])?.toString();
    if (sid == null) return;
    final unitPrice = unit == 'kg'
        ? (service['pricePerKg'] as num?)?.toDouble() ?? 0.0
        : (service['pricePerPiece'] as num?)?.toDouble() ?? 0.0;
    if (unitPrice <= 0) return;

    setState(() {
      final index = _cartIndexFor(sid, unit);
      if (index >= 0) {
        final current = _cart[index]['quantity'] as num;
        _cart[index]['quantity'] = current + (unit == 'kg' ? 0.5 : 1);
      } else {
        _cart.add({
          'itemType': 'service',
          'id': sid,
          'name': service['name'],
          'unit': unit,
          'quantity': unit == 'kg' ? 1.0 : 1,
          'unitPrice': unitPrice,
        });
      }
    });
    _updateCostSummary();
  }

  void _addProductToCart(dynamic product) {
    final pid = (product['id'] ?? product['_id'])?.toString();
    if (pid == null) return;
    final unitPrice = (product['price'] as num?)?.toDouble() ??
        double.tryParse(product['price']?.toString() ?? '') ??
        0.0;
    if (unitPrice <= 0) return;
    final stock = product['stock'];
    final stockNum = stock is num ? stock : int.tryParse(stock?.toString() ?? '');

    setState(() {
      final index = _productCartIndexFor(pid);
      if (index >= 0) {
        final current = _cart[index]['quantity'] as num;
        if (stockNum == null || current + 1 <= stockNum) {
          _cart[index]['quantity'] = current + 1;
        }
      } else {
        _cart.add({
          'itemType': 'product',
          'id': pid,
          'name': product['name'],
          'unit': 'piece',
          'quantity': 1,
          'unitPrice': unitPrice,
        });
      }
    });
    _updateCostSummary();
  }

  void _addCharge() {
    final label = _chargeLabelController.text.trim();
    final amount = double.tryParse(_chargeAmountController.text.trim()) ?? 0;
    if (label.isEmpty || amount <= 0) return;

    setState(() {
      _cart.add({'itemType': 'charge', 'label': label, 'amount': amount});
      _chargeLabelController.clear();
      _chargeAmountController.clear();
    });
    _updateCostSummary();
  }

  void _removeCartItemAt(int index) {
    setState(() => _cart.removeAt(index));
    _updateCostSummary();
  }

  void _incrementCartItem(int index) {
    setState(() {
      final unit = _cart[index]['unit'];
      final current = _cart[index]['quantity'] as num;
      _cart[index]['quantity'] = current + (unit == 'kg' ? 0.5 : 1);
    });
    _updateCostSummary();
  }

  void _decrementCartItem(int index) {
    setState(() {
      final unit = _cart[index]['unit'];
      final current = _cart[index]['quantity'] as num;
      final step = unit == 'kg' ? 0.5 : 1;
      if (current > step) {
        _cart[index]['quantity'] = current - step;
      } else {
        _cart.removeAt(index);
      }
    });
    _updateCostSummary();
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return Container(
      height: screenH * 0.92,
      decoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          _buildHeader(),
          _buildSlotAndTotalStrip(),
          const Divider(height: 1, color: AppColors.slate100),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: screenH * 0.36,
                    child: _buildProductsPanel(),
                  ),
                  _buildBottomBar(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(bottom: BorderSide(color: AppColors.slate100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Order for ${widget.customer['name'] ?? widget.customer['user']?['name'] ?? 'Customer'}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Text(
                  'Select products to add to this manual order',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
            ),
            style: IconButton.styleFrom(backgroundColor: AppColors.slate100),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotAndTotalStrip() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'DELIVERY SLOT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildSlotsSection(),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'TOTAL',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '₹${_calculatedTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final keyboardH = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.slate100)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        keyboardH > 0 ? keyboardH + 8 : safeBottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DELIVERY ADDRESS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          _buildAddressSection(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'FLOOR NUMBER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 40,
                      child: TextField(
                        controller: _floorNumberController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: 'e.g. 0',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          filled: true,
                          fillColor: AppColors.slate50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LIFT AVAILABLE?',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Transform.scale(
                          scale: 0.85,
                          child: Switch(
                            value: _hasLift,
                            onChanged: (v) {
                              setState(() => _hasLift = v);
                              _updateCostSummary();
                            },
                            activeThumbColor: AppColors.primary,
                            activeTrackColor: AppColors.primaryLight,
                          ),
                        ),
                        Text(
                          _hasLift ? 'Yes' : 'No',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_cart.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.slate100),
              ),
              child: Column(
                children: [
                  _buildCostRow('Order Items', _totalAmount),
                  if (_calculatedDeliveryFee > 0)
                    _buildCostRow('Delivery Charges', _calculatedDeliveryFee),
                  if (_calculatedWeatherSurgeFee > 0)
                    _buildCostRow(
                      'Weather Surge Fee 🌦️',
                      _calculatedWeatherSurgeFee,
                    ),
                  if (_calculatedNightSurgeFee > 0)
                    _buildCostRow(
                      'Night Delivery Surge 🌙',
                      _calculatedNightSurgeFee,
                    ),
                  if (_calculatedFloorChargeFee > 0)
                    _buildCostRow(
                      'Building Floor Charge 🏢',
                      _calculatedFloorChargeFee,
                    ),
                  const Divider(height: 16, color: AppColors.slate200),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Amount',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      _isCalculatingCost
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: AppColors.primary,
                              ),
                            )
                          : Text(
                              '₹${_calculatedTotal.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.primary,
                              ),
                            ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'PAYMENT STATUS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          _buildPaymentToggle(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  (!_cart.any((i) => i['itemType'] == 'service') ||
                      _selectedSlot == null ||
                      _deliveryAddress.isEmpty ||
                      _paymentStatus == null ||
                      _isSubmitting)
                  ? null
                  : _submitOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.slate200,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Confirm Manual Order',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Order placed immediately and marked ACCEPTED',
              style: TextStyle(
                fontSize: 9,
                color: AppColors.textMuted,
                letterSpacing: 0.2,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsPanel() {
    return Column(
      children: [
        _buildPickerTabs(),
        Expanded(
          child: switch (_pickerTab) {
            'products' => _buildProductsTab(),
            'charges' => _buildChargesTab(),
            _ => _buildServicesTab(),
          },
        ),
      ],
    );
  }

  Widget _buildPickerTabs() {
    final tabs = const [
      {'key': 'services', 'label': 'Services', 'icon': Icons.local_laundry_service_rounded},
      {'key': 'products', 'label': 'Products', 'icon': Icons.inventory_2_rounded},
      {'key': 'charges', 'label': 'Charges', 'icon': Icons.receipt_long_rounded},
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        children: tabs.map((tab) {
          final key = tab['key'] as String;
          final isActive = _pickerTab == key;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _pickerTab = key),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : AppColors.slate50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Icon(
                      tab['icon'] as IconData,
                      size: 16,
                      color: isActive ? Colors.white : AppColors.slate400,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tab['label'] as String,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isActive ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildServicesTab() {
    final serviceState = ref.watch(laundryServiceControllerProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            enabled: !_isSubmitting,
            style: const TextStyle(color: AppColors.textPrimary),
            onChanged: (v) => ref
                .read(laundryServiceControllerProvider.notifier)
                .setSearchQuery(v),
            decoration: InputDecoration(
              hintText: 'Search services...',
              hintStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: AppColors.slate50,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: serviceState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : serviceState.filteredServices.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No services found. Add services from the Store tab.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: serviceState.filteredServices.length,
                  itemBuilder: (_, i) =>
                      _buildServiceCard(serviceState.filteredServices[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildProductsTab() {
    final productState = ref.watch(serviceControllerProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            enabled: !_isSubmitting,
            style: const TextStyle(color: AppColors.textPrimary),
            onChanged: (v) =>
                ref.read(serviceControllerProvider.notifier).setSearchQuery(v),
            decoration: InputDecoration(
              hintText: 'Search products...',
              hintStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(Icons.search, size: 18),
              filled: true,
              fillColor: AppColors.slate50,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: productState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : productState.filteredProducts.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No products found. Add products from the Store tab.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: productState.filteredProducts.length,
                  itemBuilder: (_, i) =>
                      _buildProductCatalogCard(productState.filteredProducts[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildProductCatalogCard(dynamic product) {
    final pid = (product['id'] ?? product['_id'])?.toString() ?? '';
    final name = (product['name'] ?? 'Product').toString();
    final price = product['price'] ?? 0;
    final stockRaw = product['stock'];
    final stockNum = stockRaw != null ? (int.tryParse(stockRaw.toString()) ?? 0) : null;
    final cartIndex = _productCartIndexFor(pid);

    String stockText = '';
    Color stockColor = AppColors.success;
    if (stockNum != null) {
      if (stockNum == 0) {
        stockText = 'OUT OF STOCK';
        stockColor = AppColors.error;
      } else if (stockNum <= 5) {
        stockText = 'ONLY $stockNum LEFT';
        stockColor = AppColors.warning;
      } else {
        stockText = '$stockNum IN STOCK';
        stockColor = AppColors.success;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.slate100),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.primaryMid),
                ),
                Text(
                  '₹$price',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                ),
                if (stockText.isNotEmpty)
                  Text(
                    stockText,
                    style: TextStyle(color: stockColor, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                  ),
              ],
            ),
          ),
          if (cartIndex >= 0)
            Container(
              decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: _isSubmitting ? null : () => _decrementCartItem(cartIndex),
                    icon: const Icon(Icons.remove, size: 14),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(6),
                  ),
                  Text('${_cart[cartIndex]['quantity']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  IconButton(
                    onPressed: (stockNum != null && (_cart[cartIndex]['quantity'] as num) >= stockNum) || _isSubmitting
                        ? null
                        : () => _addProductToCart(product),
                    icon: const Icon(Icons.add, size: 14, color: AppColors.primary),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(6),
                  ),
                ],
              ),
            )
          else
            TextButton(
              onPressed: (stockNum == 0 || _isSubmitting) ? null : () => _addProductToCart(product),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primaryLight,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _buildChargesTab() {
    final charges = _cart.asMap().entries.where((e) => e.value['itemType'] == 'charge').toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add a custom charge',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _chargeLabelController,
            enabled: !_isSubmitting,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'e.g. Stain removal, Rush handling',
              hintStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: AppColors.slate50,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chargeAmountController,
                  enabled: !_isSubmitting,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Amount (₹)',
                    hintStyle: const TextStyle(fontSize: 12),
                    prefixText: '₹ ',
                    filled: true,
                    fillColor: AppColors.slate50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _addCharge,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          if (charges.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Added charges',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            ...charges.map((e) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.slate100),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.value['label'].toString(),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        '₹${e.value['amount']}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.primaryMid),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _isSubmitting ? null : () => _removeCartItemAt(e.key),
                        child: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildServiceCard(dynamic service) {
    final sid = (service['id'] ?? service['_id'])?.toString() ?? '';
    final name = (service['name'] ?? 'Service').toString();
    final serviceType = (service['serviceType'] ?? '').toString();
    final pricePerKg = (service['pricePerKg'] as num?) ?? 0;
    final pricePerPiece = (service['pricePerPiece'] as num?) ?? 0;
    final hasKg = pricePerKg > 0;
    final hasPiece = pricePerPiece > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.slate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.slate50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_laundry_service,
                  color: AppColors.primary,
                  size: 20,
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
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.primaryMid,
                      ),
                    ),
                    if (serviceType.isNotEmpty)
                      Text(
                        serviceType,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (hasKg) ...[
            const SizedBox(height: 8),
            _buildUnitRow(service, sid, 'kg', pricePerKg),
          ],
          if (hasPiece) ...[
            const SizedBox(height: 8),
            _buildUnitRow(service, sid, 'piece', pricePerPiece),
          ],
          if (!hasKg && !hasPiece)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'No price set for this service',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnitRow(dynamic service, String sid, String unit, num unitPrice) {
    final cartIndex = _cartIndexFor(sid, unit);
    final label = unit == 'kg' ? '₹$unitPrice / kg' : '₹$unitPrice / piece';

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        if (cartIndex >= 0)
          Container(
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _decrementCartItem(cartIndex),
                  icon: const Icon(Icons.remove, size: 14),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                ),
                Text(
                  unit == 'kg'
                      ? '${_cart[cartIndex]['quantity']} kg'
                      : '${_cart[cartIndex]['quantity']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _incrementCartItem(cartIndex),
                  icon: const Icon(
                    Icons.add,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                ),
              ],
            ),
          )
        else
          TextButton(
            onPressed:
                _isSubmitting ? null : () => _addToCart(service, unit),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Add',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildSlotsSection() {
    final slotList = ref.watch(
      profileControllerProvider.select((s) => s.slotsAvailability),
    );
    if (_slotsLoading && slotList.isEmpty) {
      return const SizedBox(
        height: 24,
        width: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    }
    if (slotList.isEmpty) {
      return const Text(
        'No slots configured',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: slotList.map((entry) {
        final slot = entry['slot'].toString();
        final available = entry['available'] as bool? ?? true;
        final isSelected = _selectedSlot == slot;
        return AbsorbPointer(
          absorbing: !available,
          child: GestureDetector(
            onTap: (available && !_isSubmitting)
                ? () => setState(() => _selectedSlot = isSelected ? null : slot)
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: !available
                    ? AppColors.error.withValues(alpha: 0.06)
                    : isSelected
                    ? AppColors.primary
                    : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: !available
                      ? AppColors.error.withValues(alpha: 0.25)
                      : isSelected
                      ? AppColors.primary
                      : AppColors.slate300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!available) ...[
                    Icon(
                      Icons.block_rounded,
                      size: 10,
                      color: AppColors.error.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    slot,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: !available
                          ? AppColors.error.withValues(alpha: 0.5)
                          : isSelected
                          ? Colors.white
                          : AppColors.textPrimary,
                      decoration: !available
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: AppColors.error.withValues(alpha: 0.6),
                      decorationThickness: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAddressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              ..._savedAddresses.asMap().entries.map(
                (e) => _buildAddressCard(e.key, e.value),
              ),
              if (!_showAddNewAddress)
                GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() {
                          _showAddNewAddress = true;
                          _selectedAddressIndex = -1;
                        }),
                  child: Container(
                    width: 110,
                    height: 54,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.slate200),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'Add New',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_showAddNewAddress) ...[
          const SizedBox(height: 8),
          Row(
            children: ['Home', 'Office', 'Other'].map((lbl) {
              final selected = _newAddressLabel == lbl;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() => _newAddressLabel = lbl),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.slate200,
                      ),
                    ),
                    child: Text(
                      lbl,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newAddressController,
            enabled: !_isSubmitting,
            maxLines: 2,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter delivery address...',
              hintStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: AppColors.slate50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.slate200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.slate200),
              ),
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() {
                          _showAddNewAddress = false;
                          _newAddressController.clear();
                          _newAddressLabel = 'Home';
                          if (_savedAddresses.isNotEmpty) {
                            _selectedAddressIndex = 0;
                          }
                        }),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: const BorderSide(color: AppColors.slate200),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: (_isSubmitting || _isSavingAddress)
                      ? null
                      : _saveNewAddress,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    elevation: 0,
                  ),
                  child: _isSavingAddress
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAddressCard(int index, Map<String, dynamic> addr) {
    final isSelected = _selectedAddressIndex == index && !_showAddNewAddress;
    final label = (addr['label'] ?? 'Home').toString();
    final address = (addr['address'] ?? '').toString();
    final preview = address.length > 18
        ? '${address.substring(0, 18)}....'
        : address;

    return GestureDetector(
      onTap: _isSubmitting
          ? null
          : () {
              setState(() {
                _selectedAddressIndex = index;
                _showAddNewAddress = false;
              });
              _updateCostSummary();
            },
      child: Container(
        width: 140,
        height: 54,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.slate200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentToggle() {
    final unselected = _paymentStatus == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: ['Paid', 'Due'].map((s) {
            final sel = _paymentStatus == s;
            final isLast = s == 'Due';
            final color = s == 'Paid' ? AppColors.success : AppColors.warning;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: isLast ? 5 : 0,
                  right: isLast ? 0 : 5,
                ),
                child: GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() => _paymentStatus = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      color: sel ? color : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel
                            ? color
                            : (unselected
                                  ? AppColors.warning.withValues(alpha: 0.55)
                                  : AppColors.slate200),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          s == 'Paid'
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          color: sel
                              ? Colors.white
                              : (unselected ? color : AppColors.slate400),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: sel
                                ? Colors.white
                                : (unselected ? color : AppColors.slate500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (unselected) ...[
          const SizedBox(height: 5),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 12,
                color: AppColors.warning,
              ),
              SizedBox(width: 4),
              Text(
                'Please select a payment type to continue',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ── Customer Subscriptions Modal ──────────────────────────────────────────────

class _CustomerSubscriptionsModal extends StatelessWidget {
  final dynamic customer;
  final List<dynamic> subscriptions;

  const _CustomerSubscriptionsModal({
    required this.customer,
    required this.subscriptions,
  });

  String _fmtDate(String raw) {
    try {
      final d = DateTime.parse(raw);
      return '${d.day} ${['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (customer['name'] ?? 'Customer').toString();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    color: AppColors.primaryMid,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Subscriptions',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.slate100,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // List
          Expanded(
            child: subscriptions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: AppColors.slate100,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.calendar_today_outlined,
                            size: 40,
                            color: AppColors.slate300,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No active subscriptions',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'This customer has no subscriptions yet',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: subscriptions.length,
                    separatorBuilder: (context, i) =>
                        const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final sub = subscriptions[i];
                      final productName =
                          (sub['serviceType'] ??
                                  sub['service']?['name'] ??
                                  'Service')
                              .toString();
                      final qty = sub['quantity']?.toString() ?? '1';
                      final freq =
                          (sub['frequency'] ??
                                  sub['deliveryFrequency'] ??
                                  'Daily')
                              .toString();
                      final slot = (sub['slot'] ?? sub['deliverySlot'] ?? '')
                          .toString();
                      final status = (sub['status'] ?? 'Active').toString();
                      final startDate =
                          (sub['startDate'] ?? sub['createdAt'] ?? '')
                              .toString();
                      final price =
                          sub['price'] ?? sub['totalAmount'] ?? sub['amount'];
                      final isActive = status.toUpperCase() == 'ACTIVE';

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.slate200),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x08000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                    Icons.local_laundry_service,
                                    color: AppColors.primary,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '$qty× $productName',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.successLight
                                        : AppColors.slate100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isActive
                                          ? AppColors.success
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _subChip(Icons.repeat_rounded, freq),
                                if (slot.isNotEmpty)
                                  _subChip(Icons.access_time_rounded, slot),
                                if (startDate.isNotEmpty)
                                  _subChip(
                                    Icons.calendar_today_outlined,
                                    _fmtDate(startDate),
                                  ),
                                if (price != null)
                                  _subChip(
                                    Icons.currency_rupee_rounded,
                                    price.toString(),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _subChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.slate100,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

// ── Manual Subscription Modal ─────────────────────────────────────────────────

class _ManualSubscriptionModal extends ConsumerStatefulWidget {
  final dynamic customer;
  const _ManualSubscriptionModal({required this.customer});
  @override
  ConsumerState<_ManualSubscriptionModal> createState() =>
      _ManualSubscriptionModalState();
}

class _ManualSubscriptionModalState
    extends ConsumerState<_ManualSubscriptionModal> {
  String? _selectedProductId;
  int _quantity = 1;
  String _frequency = 'Daily';
  String? _selectedSlot;
  DateTime _startDate = DateTime.now();
  bool _slotsLoading = false;
  bool _isSubmitting = false;
  // 'Wallet' = Paid Upfront (lump-sum into wallet, deducted daily)
  // 'PayLater' = Pay Later (wallet goes negative per delivery)
  String? _paymentMethod;
  List<Map<String, dynamic>> _savedAddresses = [];
  int _selectedAddressIndex = -1;
  final TextEditingController _newAddressController = TextEditingController();
  bool _showAddNewAddress = false;
  String _newAddressLabel = 'Home';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  static const _frequencies = ['Daily', 'Alternate Days', 'Weekly'];

  @override
  void initState() {
    super.initState();
    _initAddresses();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSlots());
  }

  String get _customerId =>
      (widget.customer['id'] ?? widget.customer['_id'] ?? '').toString();

  void _initAddresses() {
    final cached = _customerAddressCache[_customerId];
    if (cached != null && cached.isNotEmpty) {
      _savedAddresses = List.from(cached);
      _selectedAddressIndex = 0;
      return;
    }
    final customer = widget.customer;
    final rawAddresses = customer['addresses'];
    if (rawAddresses is List && rawAddresses.isNotEmpty) {
      _savedAddresses = rawAddresses.map<Map<String, dynamic>>((addr) {
        if (addr is Map) {
          return {
            'label':
                (addr['label'] ?? addr['type'] ?? addr['addressType'] ?? 'Home')
                    .toString(),
            'address':
                (addr['address'] ?? addr['fullAddress'] ?? addr['street'] ?? '')
                    .toString(),
          };
        }
        return {'label': 'Home', 'address': addr.toString()};
      }).toList();
    } else {
      final singleAddr = (customer['address'] ?? '').toString();
      if (singleAddr.isNotEmpty) {
        _savedAddresses = [
          {'label': 'Home', 'address': singleAddr},
        ];
      }
    }
    if (_savedAddresses.isNotEmpty) {
      _selectedAddressIndex = 0;
      _customerAddressCache[_customerId] = List.from(_savedAddresses);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newAddressController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _refreshSlots({DateTime? forDate}) async {
    setState(() => _slotsLoading = true);
    final dateStr = forDate != null
        ? '${forDate.year}-${forDate.month.toString().padLeft(2, '0')}-${forDate.day.toString().padLeft(2, '0')}'
        : null;
    await ref
        .read(profileControllerProvider.notifier)
        .fetchSlotAvailability(date: dateStr);
    if (mounted) setState(() => _slotsLoading = false);
  }

  String get _deliveryAddress {
    if (_showAddNewAddress) return _newAddressController.text;
    if (_selectedAddressIndex >= 0 &&
        _selectedAddressIndex < _savedAddresses.length) {
      return _savedAddresses[_selectedAddressIndex]['address'] as String? ?? '';
    }
    return '';
  }

  bool get _canSubmit {
    if (_selectedProductId == null ||
        _selectedSlot == null ||
        _deliveryAddress.isEmpty ||
        _paymentMethod == null ||
        _isSubmitting) {
      return false;
    }
    if (_paymentMethod == 'Wallet') {
      final amount = double.tryParse(_amountController.text) ?? 0.0;
      if (amount <= 0) return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _isSubmitting = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final payload = <String, dynamic>{
        'user': widget.customer['id'] ?? widget.customer['_id'],
        'product': _selectedProductId,
        'quantity': _quantity,
        'frequency': _frequency,
        'deliverySlot': _selectedSlot,
        'startDate': _startDate.toIso8601String(),
        'deliveryAddress': _deliveryAddress,
        'paymentMethod': _paymentMethod!,
      };
      if (_paymentMethod == 'Wallet') {
        payload['paymentStatus'] = 'Paid';
        payload['initialPaidAmount'] =
            double.tryParse(_amountController.text) ?? 0.0;
      }
      final success = await ref
          .read(customerControllerProvider.notifier)
          .createSubscription(payload);
      if (success && mounted) {
        nav.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Subscription created successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final msg = e.toString().replaceFirst('Exception: ', '');
      final isSlotError = msg.toLowerCase().contains('slot');
      if (isSlotError) {
        setState(() => _selectedSlot = null);
        _refreshSlots(forDate: _startDate);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: isSlotError ? Colors.orange : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          _buildHeader(),
          _buildStrip(),
          const Divider(height: 1, color: AppColors.slate100),
          Expanded(child: _buildBody()),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(bottom: BorderSide(color: AppColors.slate100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.primaryMid,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Subscribe for ${widget.customer['name'] ?? widget.customer['user']?['name'] ?? 'Customer'}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Text(
                  'Set up recurring deliveries',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
            ),
            style: IconButton.styleFrom(backgroundColor: AppColors.slate100),
          ),
        ],
      ),
    );
  }

  Widget _buildStrip() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.repeat_rounded,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'FREQUENCY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _frequencies.map((f) {
                    final sel = _frequency == f;
                    return GestureDetector(
                      onTap: _isSubmitting
                          ? null
                          : () => setState(() => _frequency = f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? AppColors.primaryMid : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: sel
                                ? AppColors.primaryMid
                                : AppColors.slate300,
                          ),
                        ),
                        child: Text(
                          f,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: sel ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'START DATE',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: _isSubmitting
                    ? null
                    : () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (date != null) {
                          setState(() {
                            _startDate = date;
                            _selectedSlot = null;
                          });
                          _refreshSlots(forDate: date);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        DateFormat('dd MMM').format(_startDate),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final productState = ref.watch(serviceControllerProvider);
    return Column(
      children: [
        // Slot section
        Container(
          color: AppColors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'DELIVERY SLOT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildSlotsSection(),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.slate100),
        // Search + quantity row
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  enabled: !_isSubmitting,
                  style: const TextStyle(color: AppColors.textPrimary),
                  onChanged: (v) => ref
                      .read(serviceControllerProvider.notifier)
                      .setSearchQuery(v),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    hintStyle: const TextStyle(fontSize: 13),
                    prefixIcon: const Icon(Icons.search, size: 18),
                    filled: true,
                    fillColor: AppColors.slate50,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (_selectedProductId != null) ...[
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(
                                () => _quantity = _quantity > 1
                                    ? _quantity - 1
                                    : 1,
                              ),
                        icon: const Icon(Icons.remove, size: 14),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(6),
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(() => _quantity++),
                        icon: const Icon(
                          Icons.add,
                          size: 14,
                          color: AppColors.primaryMid,
                        ),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(6),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // Product list
        Expanded(
          child: productState.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : productState.filteredProducts.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No products found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  itemCount: productState.filteredProducts.length,
                  itemBuilder: (_, i) =>
                      _buildProductCard(productState.filteredProducts[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildProductCard(dynamic product) {
    final pid = product['id'] ?? product['_id'];
    final name = (product['name'] ?? 'Product').toString();
    final price = product['price'] ?? 0;
    final stockRaw =
        product['quantity'] ?? product['stock'] ?? product['stockQuantity'];
    final stockNum = stockRaw != null
        ? (int.tryParse(stockRaw.toString()) ?? 0)
        : null;
    final isSelected = _selectedProductId == pid;

    String stockText = '';
    Color stockColor = AppColors.success;
    if (stockNum != null) {
      if (stockNum == 0) {
        stockText = 'OUT OF STOCK';
        stockColor = AppColors.error;
      } else if (stockNum <= 5) {
        stockText = 'ONLY $stockNum LEFT';
        stockColor = AppColors.warning;
      } else {
        stockText = '$stockNum IN STOCK';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryLight : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? AppColors.primaryMid : AppColors.slate100,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.local_laundry_service,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isSelected
                        ? AppColors.primaryMid
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  '₹$price',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (stockText.isNotEmpty)
                  Text(
                    stockText,
                    style: TextStyle(
                      color: stockColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
              ],
            ),
          ),
          if (stockNum != 0)
            GestureDetector(
              onTap: _isSubmitting
                  ? null
                  : () => setState(
                      () => _selectedProductId = isSelected ? null : pid,
                    ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primaryMid
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isSelected ? 'Selected ✓' : 'Select',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isSelected ? Colors.white : AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSlotsSection() {
    final slotList = ref.watch(
      profileControllerProvider.select((s) => s.slotsAvailability),
    );
    if (_slotsLoading && slotList.isEmpty) {
      return const SizedBox(
        height: 24,
        width: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    }
    if (slotList.isEmpty) {
      return const Text(
        'No slots configured',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: slotList.map((entry) {
        final slot = entry['slot'].toString();
        final available = entry['available'] as bool? ?? true;
        final isSelected = _selectedSlot == slot;
        return AbsorbPointer(
          absorbing: !available,
          child: GestureDetector(
            onTap: (available && !_isSubmitting)
                ? () => setState(() => _selectedSlot = isSelected ? null : slot)
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: !available
                    ? AppColors.error.withValues(alpha: 0.06)
                    : isSelected
                    ? AppColors.primaryMid
                    : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: !available
                      ? AppColors.error.withValues(alpha: 0.25)
                      : isSelected
                      ? AppColors.primaryMid
                      : AppColors.slate300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!available) ...[
                    Icon(
                      Icons.block_rounded,
                      size: 10,
                      color: AppColors.error.withValues(alpha: 0.55),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    slot,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: !available
                          ? AppColors.error.withValues(alpha: 0.5)
                          : isSelected
                          ? Colors.white
                          : AppColors.textPrimary,
                      decoration: !available
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: AppColors.error.withValues(alpha: 0.6),
                      decorationThickness: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBottomBar() {
    final keyboardH = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.slate100)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        keyboardH > 0 ? keyboardH + 8 : safeBottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DELIVERY ADDRESS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          _buildAddressSection(),
          const SizedBox(height: 10),
          const Text(
            'PAYMENT TYPE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          _buildPaymentToggle(),
          if (_paymentMethod == 'Wallet') ...[
            const SizedBox(height: 12),
            const Text(
              'INITIAL DEPOSIT AMOUNT (₹)',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Enter amount (e.g. 500)',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.normal,
                  color: AppColors.textMuted,
                ),
                prefixIcon: const Icon(
                  Icons.currency_rupee_rounded,
                  size: 16,
                  color: AppColors.success,
                ),
                filled: true,
                fillColor: AppColors.slate50,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.slate200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.slate200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primaryMid,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _canSubmit ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryMid,
                disabledBackgroundColor: AppColors.slate200,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Create $_frequency Subscription',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Orders generated automatically based on frequency',
              style: TextStyle(
                fontSize: 9,
                color: AppColors.textMuted,
                letterSpacing: 0.2,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentToggle() {
    final unselected = _paymentMethod == null;
    // (apiValue, displayLabel, icon)
    const options = [
      ('Wallet', 'Paid Upfront', Icons.account_balance_wallet_rounded),
      ('PayLater', 'Pay Later', Icons.schedule_rounded),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: options.asMap().entries.map((entry) {
            final idx = entry.key;
            final (value, label, icon) = entry.value;
            final sel = _paymentMethod == value;
            final color = value == 'Wallet'
                ? AppColors.success
                : AppColors.warning;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: idx == 1 ? 5 : 0,
                  right: idx == 0 ? 5 : 0,
                ),
                child: GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() => _paymentMethod = value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: sel ? color : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sel
                            ? color
                            : (unselected
                                  ? color.withValues(alpha: 0.55)
                                  : AppColors.slate200),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          color: sel
                              ? Colors.white
                              : (unselected ? color : AppColors.slate400),
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: sel
                                ? Colors.white
                                : (unselected ? color : AppColors.slate500),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value == 'Wallet'
                              ? 'Lump-sum → deducted daily'
                              : 'Balance goes negative per delivery',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9,
                            color: sel
                                ? Colors.white.withValues(alpha: 0.8)
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (unselected) ...[
          const SizedBox(height: 5),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 12,
                color: AppColors.warning,
              ),
              SizedBox(width: 4),
              Text(
                'Please select a payment type to continue',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAddressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              ..._savedAddresses.asMap().entries.map(
                (e) => _buildAddressCard(e.key, e.value),
              ),
              if (!_showAddNewAddress)
                GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() {
                          _showAddNewAddress = true;
                          _selectedAddressIndex = -1;
                        }),
                  child: Container(
                    width: 110,
                    height: 54,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.slate200),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add, size: 14, color: AppColors.primaryMid),
                        SizedBox(width: 4),
                        Text(
                          'Add New',
                          style: TextStyle(
                            color: AppColors.primaryMid,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_showAddNewAddress) ...[
          const SizedBox(height: 8),
          Row(
            children: ['Home', 'Office', 'Other'].map((lbl) {
              final selected = _newAddressLabel == lbl;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: _isSubmitting
                      ? null
                      : () => setState(() => _newAddressLabel = lbl),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primaryMid : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryMid
                            : AppColors.slate200,
                      ),
                    ),
                    child: Text(
                      lbl,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newAddressController,
            enabled: !_isSubmitting,
            maxLines: 2,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter delivery address...',
              hintStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: AppColors.slate50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.slate200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.slate200),
              ),
              contentPadding: const EdgeInsets.all(10),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() {
                          _showAddNewAddress = false;
                          _newAddressController.clear();
                          _newAddressLabel = 'Home';
                          if (_savedAddresses.isNotEmpty) {
                            _selectedAddressIndex = 0;
                          }
                        }),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: const BorderSide(color: AppColors.slate200),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () {
                          final addr = _newAddressController.text.trim();
                          if (addr.isEmpty) return;
                          final entry = {
                            'label': _newAddressLabel,
                            'address': addr,
                          };
                          setState(() {
                            _savedAddresses.add(entry);
                            _selectedAddressIndex = _savedAddresses.length - 1;
                            _showAddNewAddress = false;
                            _newAddressLabel = 'Home';
                            _newAddressController.clear();
                          });
                          _customerAddressCache[_customerId] = List.from(
                            _savedAddresses,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryMid,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    elevation: 0,
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildAddressCard(int index, Map<String, dynamic> addr) {
    final isSelected = _selectedAddressIndex == index && !_showAddNewAddress;
    final label = (addr['label'] ?? 'Home').toString();
    final address = (addr['address'] ?? '').toString();
    final preview = address.length > 18
        ? '${address.substring(0, 18)}....'
        : address;
    return GestureDetector(
      onTap: _isSubmitting
          ? null
          : () => setState(() {
              _selectedAddressIndex = index;
              _showAddNewAddress = false;
            }),
      child: Container(
        width: 140,
        height: 54,
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryMid : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primaryMid : AppColors.slate200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Standalone PDF generator — accurate per-order item breakdown ──
Future<Uint8List> _buildReceiptPdfBytes(
  dynamic customer,
  List<dynamic> orders,
  String filterLabel, // 'Pending', 'Paid', 'All'
) async {
  final doc = pw.Document();
  final font = await PdfGoogleFonts.robotoRegular();
  final boldFont = await PdfGoogleFonts.robotoBold();
  final name = (customer['name'] ?? 'Customer').toString();
  final phone = (customer['phone'] ?? customer['phoneNumber'] ?? '').toString();

  // Real outstanding balance after settlements (more accurate than summing due orders)
  final realBalance =
      double.tryParse(
        customer['balance']?.toString().replaceAll(RegExp(r'[^\d.]'), '') ??
            '0',
      ) ??
      0.0;

  // Extract the order amount using the same multi-key + item-sum fallback used in the per-order block
  double orderAmt(dynamic o) {
    for (final key in [
      'totalAmount',
      'price',
      'amount',
      'total',
      'grandTotal',
    ]) {
      final v = o[key];
      if (v != null) {
        final d = double.tryParse(v.toString());
        if (d != null && d > 0) return d;
      }
    }
    // Fallback: sum items
    double s = 0;
    for (final item in (o['items'] as List? ?? [])) {
      final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
      s += (double.tryParse(item['price']?.toString() ?? '0') ?? 0.0) * qty;
    }
    return s;
  }

  double grandTotal = 0, paidTotal = 0, dueTotal = 0;
  for (final o in orders) {
    final amt = orderAmt(o);
    grandTotal += amt;
    if ((o['paymentStatus'] ?? '').toString().toUpperCase() == 'PAID') {
      paidTotal += amt;
    } else {
      dueTotal += amt;
    }
  }

  // Banner shows the real outstanding balance (after settlements), not the raw sum of due orders
  final bannerAmount = realBalance > 0 ? realBalance : dueTotal;

  final subtitleMap = {
    'Pending': 'Pending Orders Statement',
    'Paid': 'Paid Orders Receipt',
    'All': 'Complete Order Statement',
  };
  final subtitle = subtitleMap[filterLabel] ?? '$filterLabel Receipt';

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
      build: (pw.Context ctx) => [
        // ── Header ──
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'GreenWashCo',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue800,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey,
                  ),
                ),
              ],
            ),
            pw.Text(
              DateFormat('dd MMMM yyyy').format(DateTime.now()),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Divider(),
        pw.SizedBox(height: 10),
        pw.Text(
          'BILLED TO',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
        ),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
        ),
        if (phone.isNotEmpty)
          pw.Text(
            phone,
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 11),
          ),
        pw.SizedBox(height: 16),

        // ── Pending banner — only for Pending/All filters, and only when balance > 0 ──
        if (filterLabel != 'Paid' && bannerAmount > 0) ...[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            decoration: pw.BoxDecoration(
              color: PdfColors.orange50,
              border: pw.Border.all(color: PdfColors.orange),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'OUTSTANDING BALANCE',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                    color: PdfColors.orange,
                  ),
                ),
                pw.Text(
                  'Rs.${bannerAmount.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 16,
                    color: PdfColors.orange,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
        ],

        // ── Per-order blocks ──
        ...orders.map((o) {
          final orderId = (o['orderId'] ?? o['_id'] ?? '').toString();
          final items = o['items'] as List? ?? [];
          final payStatus = (o['paymentStatus'] ?? 'Due').toString();
          final isPaid = payStatus.toUpperCase() == 'PAID';

          final amt = orderAmt(o);
          String dateStr = '';
          try {
            dateStr = DateFormat(
              'dd MMM yyyy',
            ).format(DateTime.parse(o['createdAt'].toString()).toLocal());
          } catch (_) {}

          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Order header row
                pw.Container(
                  color: isPaid ? PdfColors.green50 : PdfColors.orange50,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              orderId,
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 10,
                                color: PdfColors.blue800,
                              ),
                            ),
                            if (dateStr.isNotEmpty)
                              pw.Text(
                                dateStr,
                                style: const pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey,
                                ),
                              ),
                          ],
                        ),
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        color: isPaid
                            ? PdfColors.green100
                            : PdfColors.orange100,
                        child: pw.Text(
                          payStatus,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                            color: isPaid
                                ? PdfColors.green800
                                : PdfColors.orange800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Divider(color: PdfColors.grey300, height: 0),
                // Column headers
                pw.Container(
                  color: PdfColors.grey100,
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 4,
                        child: pw.Text(
                          'PRODUCT',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ),
                      pw.SizedBox(
                        width: 36,
                        child: pw.Text(
                          'QTY',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ),
                      pw.SizedBox(
                        width: 52,
                        child: pw.Text(
                          'UNIT PRICE',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ),
                      pw.SizedBox(
                        width: 56,
                        child: pw.Text(
                          'SUBTOTAL',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Line items
                if (items.isEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(10),
                    child: pw.Text(
                      'No item details available',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey,
                      ),
                    ),
                  )
                else
                  ...items.map((item) {
                    final pName = getItemDisplayName(item);
                    final qty =
                        int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
                    final unitPrice =
                        double.tryParse(item['price']?.toString() ?? '0') ??
                        0.0;
                    final lineTotal = unitPrice * qty;
                    return pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(
                          bottom: pw.BorderSide(color: PdfColors.grey200),
                        ),
                      ),
                      child: pw.Row(
                        children: [
                          pw.Expanded(
                            flex: 4,
                            child: pw.Text(
                              pName,
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                          pw.SizedBox(
                            width: 36,
                            child: pw.Text(
                              '$qty',
                              textAlign: pw.TextAlign.center,
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                          pw.SizedBox(
                            width: 52,
                            child: pw.Text(
                              'Rs.${unitPrice.toStringAsFixed(2)}',
                              textAlign: pw.TextAlign.right,
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                          pw.SizedBox(
                            width: 56,
                            child: pw.Text(
                              'Rs.${lineTotal.toStringAsFixed(2)}',
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                // Order total
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Order Total',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      pw.Text(
                        'Rs.${amt.toStringAsFixed(2)}',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10,
                          color: isPaid
                              ? PdfColors.green800
                              : PdfColors.orange800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),

        // ── Summary totals ──
        pw.SizedBox(height: 12),
        pw.Divider(),
        pw.SizedBox(height: 6),
        if (filterLabel == 'All') ...[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Total Paid',
                style: const pw.TextStyle(
                  color: PdfColors.green700,
                  fontSize: 11,
                ),
              ),
              pw.Text(
                'Rs.${paidTotal.toStringAsFixed(2)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green700,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Total Pending',
                style: const pw.TextStyle(
                  color: PdfColors.orange,
                  fontSize: 11,
                ),
              ),
              pw.Text(
                'Rs.${dueTotal.toStringAsFixed(2)}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.orange,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
        ],
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'GRAND TOTAL',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'Rs.${grandTotal.toStringAsFixed(2)}',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue800,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 20),
        pw.Divider(),
        pw.SizedBox(height: 6),
        pw.Text(
          'Generated by Difwa on ${DateFormat('dd MMMM yyyy').format(DateTime.now())}.',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
        ),
      ],
    ),
  );
  return doc.save();
}

class _InvoiceViewModal extends StatefulWidget {
  final dynamic customer;
  final List<dynamic> orders;
  final String title;

  const _InvoiceViewModal({
    required this.customer,
    required this.orders,
    required this.title,
  });

  @override
  State<_InvoiceViewModal> createState() => _InvoiceViewModalState();
}

class _InvoiceViewModalState extends State<_InvoiceViewModal> {
  bool _sharing = false;

  // ── helpers ──────────────────────────────────────────────────────────────

  Color _statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'DELIVERED':
      case 'COMPLETED':
        return AppColors.success;
      case 'CANCELLED':
      case 'REJECTED':
        return AppColors.error;
      case 'PENDING':
        return AppColors.warning;
      default:
        return AppColors.primaryMid;
    }
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '';
    try {
      return DateFormat('d MMM yyyy').format(DateTime.parse(raw.toString()));
    } catch (_) {
      return raw.toString();
    }
  }

  Future<Uint8List> _generatePDFBytes(PdfPageFormat format) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();
    final name = (widget.customer['name'] ?? 'Customer').toString();
    final phone =
        (widget.customer['phone'] ?? widget.customer['phoneNumber'] ?? '')
            .toString();
    double grandTotal = 0, paidTotal = 0, dueTotal = 0;
    for (final o in widget.orders) {
      double amt = 0;
      for (final key in [
        'totalAmount',
        'price',
        'amount',
        'total',
        'grandTotal',
      ]) {
        final v = o[key];
        if (v != null) {
          final d = double.tryParse(v.toString());
          if (d != null && d > 0) {
            amt = d;
            break;
          }
        }
      }
      if (amt == 0) {
        final items = o['items'] as List? ?? [];
        for (final item in items) {
          final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
          final unitPrice =
              double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
          amt += qty * unitPrice;
        }
      }
      grandTotal += amt;
      if ((o['paymentStatus'] ?? '').toString().toUpperCase() == 'PAID') {
        paidTotal += amt;
      } else {
        dueTotal += amt;
      }
    }
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: boldFont),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'GreenWashCo',
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue,
                      ),
                    ),
                    pw.Text(
                      'Customer Statement',
                      style: const pw.TextStyle(
                        fontSize: 13,
                        color: PdfColors.grey,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  DateFormat('dd MMMM yyyy').format(DateTime.now()),
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Divider(),
            pw.SizedBox(height: 10),
            pw.Text(
              'BILLED TO',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
            ),
            pw.Text(
              name,
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            if (phone.isNotEmpty)
              pw.Text(phone, style: const pw.TextStyle(color: PdfColors.grey)),
            pw.SizedBox(height: 20),
            pw.Container(
              color: PdfColors.grey100,
              padding: const pw.EdgeInsets.all(8),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'ORDER ID',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'PRODUCTS',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      'DATE',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      'STATUS',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      'PAYMENT',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  pw.SizedBox(
                    width: 55,
                    child: pw.Text(
                      'AMOUNT',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...widget.orders.map((o) {
              final orderId = (o['orderId'] ?? o['_id'] ?? '').toString();
              final items = o['items'] as List? ?? [];
              final productStr = items.isNotEmpty
                  ? items
                        .map(
                          (i) =>
                              '${i["quantity"]}x ${getItemDisplayName(i)}',
                        )
                        .join(', ')
                  : '-';
              String dateStr = '';
              try {
                dateStr = DateFormat(
                  'dd/MM/yy',
                ).format(DateTime.parse(o['createdAt'].toString()).toLocal());
              } catch (_) {}
              final status = (o['status'] ?? '').toString();
              final payStatus = (o['paymentStatus'] ?? 'Due').toString();

              double amt = 0;
              for (final key in [
                'totalAmount',
                'price',
                'amount',
                'total',
                'grandTotal',
              ]) {
                final v = o[key];
                if (v != null) {
                  final d = double.tryParse(v.toString());
                  if (d != null && d > 0) {
                    amt = d;
                    break;
                  }
                }
              }
              if (amt == 0) {
                final itemsList = o['items'] as List? ?? [];
                for (final item in itemsList) {
                  final qty =
                      int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
                  final unitPrice =
                      double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
                  amt += qty * unitPrice;
                }
              }

              return pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 8,
                ),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.grey200),
                  ),
                ),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        orderId,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        productStr,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        dateStr,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        status,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        payStatus,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.SizedBox(
                      width: 55,
                      child: pw.Text(
                        'Rs.${amt.toStringAsFixed(2)}',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 16),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Total Paid',
                  style: const pw.TextStyle(
                    color: PdfColors.green700,
                    fontSize: 11,
                  ),
                ),
                pw.Text(
                  'Rs.${paidTotal.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Outstanding Due',
                  style: const pw.TextStyle(
                    color: PdfColors.orange,
                    fontSize: 11,
                  ),
                ),
                pw.Text(
                  'Rs.${dueTotal.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.orange,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'GRAND TOTAL',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Rs.${grandTotal.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  Future<void> _shareWhatsApp(BuildContext context) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final bytes = await _generatePDFBytes(PdfPageFormat.a4);
      final directory = await getTemporaryDirectory();
      final name = (widget.customer['name'] ?? 'Customer').toString();
      final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final file = File('${directory.path}/dues_$safeName.pdf');
      await file.writeAsBytes(bytes);

      double dueTotal = 0;
      for (final o in widget.orders) {
        double amt = 0;
        for (final key in [
          'totalAmount',
          'price',
          'amount',
          'total',
          'grandTotal',
        ]) {
          final v = o[key];
          if (v != null) {
            final d = double.tryParse(v.toString());
            if (d != null && d > 0) {
              amt = d;
              break;
            }
          }
        }
        if (amt == 0) {
          final items = o['items'] as List? ?? [];
          for (final item in items) {
            final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
            final unitPrice =
                double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
            amt += qty * unitPrice;
          }
        }
        dueTotal += amt;
      }

      final msg =
          'Dear $name,\n\n'
          'Your outstanding dues amount to ₹${dueTotal.toStringAsFixed(2)}.\n'
          'Please find the detailed statement attached.\n\n'
          'Kindly settle the amount at your earliest convenience.\n\n'
          'Thank you,\nDifwa Team';

      if (!context.mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/pdf',
              name: 'Dues_$name.pdf',
            ),
          ],
          text: msg,
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not share: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _sharePDF(BuildContext context) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final bytes = await _generatePDFBytes(PdfPageFormat.a4);
      final directory = await getTemporaryDirectory();
      final name = (widget.customer['name'] ?? 'Customer').toString();
      final file = File('${directory.path}/statement_$name.pdf');
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/pdf',
              name: '${widget.title}_$name.pdf',
            ),
          ],
          text: '${widget.title} for $name',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not share: ${e.toString().replaceFirst('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    double grandTotal = 0, paidTotal = 0, dueTotal = 0;
    for (final o in widget.orders) {
      double amt = 0;
      for (final key in [
        'totalAmount',
        'price',
        'amount',
        'total',
        'grandTotal',
      ]) {
        final v = o[key];
        if (v != null) {
          final d = double.tryParse(v.toString());
          if (d != null && d > 0) {
            amt = d;
            break;
          }
        }
      }
      if (amt == 0) {
        final items = o['items'] as List? ?? [];
        for (final item in items) {
          final qty = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
          final unitPrice =
              double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
          amt += qty * unitPrice;
        }
      }
      grandTotal += amt;
      if ((o['paymentStatus'] ?? '').toString().toUpperCase() == 'PAID') {
        paidTotal += amt;
      } else {
        dueTotal += amt;
      }
    }
    final name = (widget.customer['name'] ?? 'Customer').toString();
    final phone =
        (widget.customer['phone'] ?? widget.customer['phoneNumber'] ?? '')
            .toString();
    final rawAddr = widget.customer['address'];
    final address = rawAddr is String ? rawAddr : '';
    final now = DateTime.now();
    return Container(
      height: MediaQuery.of(context).size.height * 0.95,
      decoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Customer Statement',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // ── Invoice header card ──
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.slate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'D',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'GreenWashCo',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'Generated',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  DateFormat('dd MMM yyyy').format(now),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Billed To',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (phone.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      phone,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                  if (address.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      address,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
                                        height: 1.4,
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
                                _chip(
                                  '${widget.orders.length} orders',
                                  AppColors.primaryMid,
                                ),
                                if (dueTotal > 0) ...[
                                  const SizedBox(height: 5),
                                  _chip(
                                    'Due ₹${dueTotal.toStringAsFixed(0)}',
                                    AppColors.warning,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Order cards ──
                  if (widget.orders.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Text(
                          'No orders found',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ...widget.orders.map((o) {
                      final orderId = (o['orderId'] ?? o['_id'] ?? '')
                          .toString();
                      final items = o['items'] as List? ?? [];
                      double amt = 0;
                      for (final key in [
                        'totalAmount',
                        'price',
                        'amount',
                        'total',
                        'grandTotal',
                      ]) {
                        final v = o[key];
                        if (v != null) {
                          final d = double.tryParse(v.toString());
                          if (d != null && d > 0) {
                            amt = d;
                            break;
                          }
                        }
                      }
                      if (amt == 0) {
                        final itemsList = o['items'] as List? ?? [];
                        for (final item in itemsList) {
                          final qty =
                              int.tryParse(
                                item['quantity']?.toString() ?? '1',
                              ) ??
                              1;
                          final unitPrice =
                              double.tryParse(
                                item['price']?.toString() ?? '0',
                              ) ??
                              0.0;
                          amt += qty * unitPrice;
                        }
                      }
                      final payStatus = (o['paymentStatus'] ?? 'Due')
                          .toString();
                      final status = (o['status'] ?? '')
                          .toString()
                          .toUpperCase();
                      final isPaid = payStatus.toUpperCase() == 'PAID';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.slate100),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          orderId,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        Text(
                                          _fmtDate(o['createdAt']),
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (status.isNotEmpty)
                                    Container(
                                      margin: const EdgeInsets.only(right: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusColor(
                                          status,
                                        ).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: _statusColor(status),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? AppColors.successLight
                                          : AppColors.warningLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      payStatus,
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
                            ),
                            const Divider(height: 1, color: AppColors.slate100),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                10,
                                16,
                                14,
                              ),
                              child: Column(
                                children: [
                                  if (items.isEmpty)
                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '—',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                        ),
                                      ),
                                    )
                                  else
                                    ...items.map((item) {
                                      final pName = getItemDisplayName(item);
                                      final qty = item['quantity'] ?? 1;
                                      final unitPrice =
                                          double.tryParse(
                                            item['price']?.toString() ?? '0',
                                          ) ??
                                          0.0;
                                      final qtyInt = qty is int
                                          ? qty
                                          : (int.tryParse(qty.toString()) ?? 1);
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '$qty× $pName',
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '₹${(unitPrice * qtyInt).toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Order Total',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '₹${amt.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  // ── Totals card ──
                  if (widget.orders.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.slate200),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Paid',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '₹${paidTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Outstanding Due',
                                style: TextStyle(
                                  color: dueTotal > 0
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '₹${dueTotal.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: dueTotal > 0
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Grand Total',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '₹${grandTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),

          // ── Action buttons ──
          if (dueTotal > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _sharing
                          ? null
                          : () => _shareWhatsApp(context),
                      icon: _sharing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.chat_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                      label: Text(
                        _sharing ? 'Preparing PDF...' : 'Share PDF on WhatsApp',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _sharing ? null : () => _sharePDF(context),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                      label: const Text(
                        'Share PDF (Other Apps)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                        foregroundColor: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (dueTotal == 0) const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}
