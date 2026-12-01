import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/garment_pricing_controller.dart';
import '../controllers/laundry_service_controller.dart';
import 'add_garment_price_view.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/utils/safe_nav.dart';

class GarmentPricingView extends ConsumerStatefulWidget {
  const GarmentPricingView({super.key});

  @override
  ConsumerState<GarmentPricingView> createState() => _GarmentPricingViewState();
}

class _GarmentPricingViewState extends ConsumerState<GarmentPricingView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(garmentPricingControllerProvider);
    final controller = ref.read(garmentPricingControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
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
                              'Garment Pricing',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Text(
                              'What customers see & pay per garment',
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
                        onTap: () => _showForm(context),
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
                        hintText: 'Search garments...',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate400),
                        filled: true,
                        fillColor: AppColors.slate100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _buildTableHeader(),
            Expanded(
              child: state.isLoading && state.prices.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : RefreshIndicator(
                      onRefresh: () => controller.refresh(force: true),
                      color: AppColors.primary,
                      child: Builder(builder: (context) {
                        final grouped = _groupByGarment(state.filteredPrices);
                        if (grouped.isEmpty) {
                          return ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.6,
                                child: _buildEmptyState(),
                              ),
                            ],
                          );
                        }
                        final garments = grouped.keys.toList()..sort();
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          itemCount: garments.length,
                          itemBuilder: (context, index) => _buildRow(
                            context,
                            index + 1,
                            garments[index],
                            grouped[garments[index]]!,
                            controller,
                          ),
                        );
                      }),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, List<dynamic>> _groupByGarment(List<dynamic> entries) {
    final map = <String, List<dynamic>>{};
    for (final e in entries) {
      final garment = (e['garmentType'] ?? '').toString();
      if (garment.isEmpty) continue;
      map.putIfAbsent(garment, () => []).add(e);
    }
    return map;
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
            child: Padding(
              padding: EdgeInsets.only(left: 8),
              child: Text('Garment & pricing', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
          ),
          SizedBox(width: 32),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, int no, String garmentType, List<dynamic> entries, GarmentPricingController controller) {
    // Lookup vendor's named services by category for reference chips
    final activeServices = ref.watch(laundryServiceControllerProvider).services;
    final Map<String, String> serviceNameByType = {};
    for (final s in activeServices) {
      final st = s['serviceType']?.toString() ?? '';
      final norm = st == 'Express Wash' ? 'Express' : st;
      if (!serviceNameByType.containsKey(norm)) {
        serviceNameByType[norm] = s['name']?.toString() ?? norm;
      }
    }

    final isActive = entries.any((e) => e['isActive'] != false);
    final priced = entries
        .where((e) => kPriceListServiceTypes.contains(e['serviceType']))
        .toList()
      ..sort((a, b) => kPriceListServiceTypes.indexOf(a['serviceType']).compareTo(kPriceListServiceTypes.indexOf(b['serviceType'])));

    return InkWell(
      onTap: () => _showForm(context, garmentType: garmentType, entries: entries),
      onLongPress: () => _confirmDelete(context, garmentType, entries, controller),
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
          children: [
            SizedBox(
              width: 24,
              child: Text('$no', style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.checkroom_rounded, color: AppColors.primaryMid, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          garmentType,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${priced.length}/${kPriceListServiceTypes.length} priced',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 10, fontWeight: FontWeight.w600),
                      ),
                      if (!isActive) ...[
                        const SizedBox(width: 6),
                        const Text('Inactive', style: TextStyle(color: AppColors.warning, fontSize: 10, fontWeight: FontWeight.w700)),
                      ],
                    ],
                  ),
                  if (priced.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'No prices set — tap to add',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: priced.map((e) {
                          final cat = e['serviceType']?.toString() ?? '';
                          final displayName = serviceNameByType[cat] ?? cat;
                          final price = e['pricePerPiece'];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$displayName  ·  ₹$price',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryMid,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 32,
              child: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showForm(context, garmentType: garmentType, entries: entries);
                  } else if (value == 'delete') {
                    _confirmDelete(context, garmentType, entries, controller);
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
            child: const Icon(Icons.checkroom_rounded, size: 52, color: AppColors.slate300),
          ),
          const SizedBox(height: 16),
          const Text(
            'No garment prices yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'This is what customers see on your shop page',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _showForm(BuildContext context, {String? garmentType, List<dynamic>? entries}) {
    final existingEntriesByType = <String, dynamic>{};
    for (final e in entries ?? const []) {
      final type = e['serviceType']?.toString();
      if (type != null) existingEntriesByType[type] = e;
    }
    final routeKey = garmentType ?? 'new';
    SafeNav.push(
      context,
      MaterialPageRoute(
        settings: RouteSettings(name: 'AddGarmentPriceView_$routeKey'),
        builder: (ctx) => AddGarmentPriceView(garmentType: garmentType, existingEntriesByType: existingEntriesByType),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String garmentType, List<dynamic> entries, GarmentPricingController controller) {
    SafeNav.showDlg(
      context,
      (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Delete this garment's pricing?", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
        content: Text(
          'Are you sure you want to delete all pricing for "$garmentType"? This cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              final ids = entries.map((e) => (e['_id'] ?? e['id']).toString()).toList();
              controller.deletePrices(ids);
              Navigator.pop(ctx);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      key: 'DeleteGarmentPriceDialog_$garmentType',
    );
  }
}
