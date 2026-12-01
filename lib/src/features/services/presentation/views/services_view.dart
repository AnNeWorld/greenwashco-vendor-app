import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/laundry_service_controller.dart';
import 'add_service_view.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/src/features/dashboard/presentation/views/main_view.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';

class ServicesView extends ConsumerStatefulWidget {
  const ServicesView({super.key});

  @override
  ConsumerState<ServicesView> createState() => _ServicesViewState();
}

class _ServicesViewState extends ConsumerState<ServicesView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _selectedStatusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(laundryServiceControllerProvider);
    final controller = ref.read(laundryServiceControllerProvider.notifier);

    final filteredByStatus = state.filteredServices.where((s) {
      if (_selectedStatusFilter == 'All') return true;
      final status = (s['status'] ?? 'Published').toString().toUpperCase();
      return status == _selectedStatusFilter.toUpperCase();
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: Colors.transparent,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).canPop()
                            ? Navigator.of(context).pop()
                            : ref.read(mainNavIndexProvider.notifier).setIndex(0),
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
                              'My Services',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              'Manage services and pricing',
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isSearching = !_isSearching;
                            if (!_isSearching) {
                              _searchController.clear();
                              controller.setSearchQuery('');
                            }
                          });
                        },
                        child: Container(
                          height: 42,
                          width: 42,
                          decoration: BoxDecoration(
                            color: _isSearching ? AppColors.errorLight : AppColors.slate100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _isSearching ? Icons.close : Icons.search,
                            color: _isSearching ? AppColors.error : AppColors.slate400,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => _showServiceForm(context),
                        child: Container(
                          height: 42,
                          width: 42,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.add, color: AppColors.white, size: 22),
                        ),
                      ),
                    ],
                  ),

                  if (_isSearching) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => controller.setSearchQuery(v),
                      autofocus: true,
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Search services...',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate400),
                        filled: true,
                        fillColor: AppColors.slate100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  _buildStatsRow(state),
                  const SizedBox(height: 14),
                  _buildFilterChips(),
                ],
              ),
            ),

            // Table header
            _buildTableHeader(),

            // Service list
            Expanded(
              child: state.isLoading && state.services.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : RefreshIndicator(
                      onRefresh: () => controller.refresh(force: true),
                      color: AppColors.primary,
                      child: filteredByStatus.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height: MediaQuery.of(context).size.height * 0.6,
                                  child: _buildEmptyState(),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              itemCount: filteredByStatus.length,
                              itemBuilder: (context, index) => _buildServiceRow(
                                context,
                                index + 1,
                                filteredByStatus[index],
                                controller,
                              ),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(LaundryServiceState state) {
    final activeCount = state.services
        .where((s) => (s['status'] ?? 'Published').toString().toUpperCase() == 'PUBLISHED')
        .length;
    final draftCount = state.services
        .where((s) => (s['status'] ?? '').toString().toUpperCase() == 'DRAFT')
        .length;
    final archivedCount = state.services
        .where((s) => (s['status'] ?? '').toString().toUpperCase() == 'ARCHIVED')
        .length;
    final expressCount = state.services.where((s) => s['expressAvailable'] == true).length;

    return Row(
      children: [
        _StatChip(label: 'Active', value: '$activeCount', color: AppColors.success),
        const SizedBox(width: 8),
        _StatChip(label: 'Draft', value: '$draftCount', color: AppColors.slate400),
        const SizedBox(width: 8),
        _StatChip(label: 'Archived', value: '$archivedCount', color: AppColors.warning),
        const SizedBox(width: 8),
        _StatChip(label: 'Express', value: '$expressCount', color: AppColors.primary),
      ],
    );
  }

  Widget _buildFilterChips() {
    final filters = ['All', 'Published', 'Draft', 'Archived'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedStatusFilter == filter;
          return GestureDetector(
            onTap: () => setState(() => _selectedStatusFilter = filter),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelected ? AppColors.primary : AppColors.slate200),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      color: AppColors.primaryLight,
      child: const Row(
        children: [
          SizedBox(
            width: 24,
            child: Text('#', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: EdgeInsets.only(left: 8),
              child: Text('Service', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text('Type', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          Expanded(
            flex: 3,
            child: Text('Price', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          Expanded(
            flex: 3,
            child: Text('Status', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ),
          SizedBox(width: 32),
        ],
      ),
    );
  }

  Widget _buildServiceRow(BuildContext context, int no, dynamic service, LaundryServiceController controller) {
    final pricePerKg = service['pricePerKg'];
    final pricePerPiece = service['pricePerPiece'];
    final pricingType = service['pricingType']?.toString().toUpperCase() ?? '';
    final rate = service['rate'] ?? (pricingType == 'WEIGHT' ? pricePerKg : pricePerPiece) ?? 0;
    
    String priceText = '—';
    if (pricingType == 'WEIGHT') {
      priceText = '₹$rate/kg';
    } else if (pricingType == 'PIECE') {
      priceText = '₹$rate/pc';
    } else if (pricingType == 'PAIR') {
      priceText = '₹$rate/pr';
    } else if (pricingType == 'FIXED') {
      priceText = '₹$rate (Fixed)';
    } else {
      final priceParts = <String>[];
      if (pricePerKg != null && pricePerKg != 0) priceParts.add('₹$pricePerKg/kg');
      if (pricePerPiece != null && pricePerPiece != 0) priceParts.add('₹$pricePerPiece/pc');
      priceText = priceParts.isEmpty ? '—' : priceParts.join('\n');
    }

    return InkWell(
      onTap: () => _showServiceForm(context, service: service),
      onLongPress: () => _confirmDelete(context, service, controller),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.slate200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$no',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              flex: 5,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.local_laundry_service, color: AppColors.primaryMid, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service['name']?.toString() ?? 'N/A',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          service['category']?['name']?.toString() ?? 'General',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                        ),
                        if (service['expressAvailable'] == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  const WidgetSpan(
                                    child: Icon(Icons.bolt_rounded, size: 11, color: AppColors.warning),
                                    alignment: PlaceholderAlignment.middle,
                                  ),
                                  const WidgetSpan(child: SizedBox(width: 2)),
                                  TextSpan(
                                    text: 'Express ₹${service['expressPrice']}',
                                    style: const TextStyle(color: AppColors.warning, fontSize: 10, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                service['serviceType']?.toString() ?? '—',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                priceText,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.primaryMid),
              ),
            ),
            Expanded(
              flex: 3,
              child: (() {
                final status = (service['status'] ?? 'Published').toString();
                final isPublished = status.toUpperCase() == 'PUBLISHED';
                final isArchived = status.toUpperCase() == 'ARCHIVED';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isPublished
                        ? AppColors.successLight
                        : isArchived
                            ? AppColors.slate100
                            : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: isPublished
                          ? AppColors.success
                          : isArchived
                              ? AppColors.textSecondary
                              : AppColors.warning,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              })(),
            ),
            SizedBox(
              width: 32,
              child: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showServiceForm(context, service: service);
                  } else if (value == 'delete') {
                    _confirmDelete(context, service, controller);
                  }
                },
                icon: const Icon(Icons.more_vert, color: AppColors.slate400, size: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.slate200),
                ),
                color: AppColors.white,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    height: 40,
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 17, color: AppColors.textSecondary),
                        SizedBox(width: 10),
                        Text('Edit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    height: 40,
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: AppColors.error, size: 17),
                        SizedBox(width: 10),
                        Text('Delete', style: TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(color: AppColors.slate100, shape: BoxShape.circle),
            child: const Icon(Icons.local_laundry_service_outlined, size: 52, color: AppColors.slate300),
          ),
          const SizedBox(height: 16),
          const Text(
            'No services found',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Add your first service using the + button',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _showServiceForm(BuildContext context, {dynamic service}) {
    final serviceId = service != null ? service['_id']?.toString() ?? 'unknown' : 'new';
    SafeNav.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: 'AddServiceView_$serviceId'),
        builder: (ctx) => AddServiceView(service: service),
      ),
    );
  }

  void _confirmDelete(BuildContext context, dynamic service, LaundryServiceController controller) {
    final serviceId = service['_id']?.toString() ?? 'unknown';
    SafeNav.showDlg(
      context,
      (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete service?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: Text(
          'Are you sure you want to delete "${service['name']}"? This cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              controller.deleteService(service['_id']);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      key: 'DeleteServiceDialog_$serviceId',
    );
  }
}

// ── Stat chip ─────────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color, height: 1.0),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w500),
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
