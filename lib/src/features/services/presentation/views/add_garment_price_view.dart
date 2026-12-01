import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/garment_pricing_controller.dart';
import '../controllers/laundry_service_controller.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';

const List<String> kPriceListServiceTypes = [
  'Wash & Fold',
  'Dry Clean',
  'Iron Only',
  'Wash & Iron',
  'Express',
];

class AddGarmentPriceView extends ConsumerStatefulWidget {
  /// Null when adding a brand-new garment; the garment name when editing one
  /// that already has at least one service-type price.
  final String? garmentType;

  /// Existing PriceList entries for this garment, keyed by serviceType.
  final Map<String, dynamic> existingEntriesByType;

  const AddGarmentPriceView({
    super.key,
    this.garmentType,
    this.existingEntriesByType = const {},
  });

  @override
  ConsumerState<AddGarmentPriceView> createState() => _AddGarmentPriceViewState();
}

class _AddGarmentPriceViewState extends ConsumerState<AddGarmentPriceView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _garmentTypeController;
  late Map<String, TextEditingController> _priceControllers;
  bool _isSubmitting = false;

  bool get _isEditing => widget.garmentType != null;

  @override
  void initState() {
    super.initState();
    _garmentTypeController = TextEditingController(text: widget.garmentType ?? '');
    _priceControllers = {
      for (final type in kPriceListServiceTypes) type: TextEditingController(text: _initialPrice(type)),
    };
  }

  String _initialPrice(String serviceType) {
    final entry = widget.existingEntriesByType[serviceType];
    final price = entry?['pricePerPiece'];
    return (price != null && price != 0) ? price.toString() : '';
  }

  @override
  void dispose() {
    _garmentTypeController.dispose();
    for (final c in _priceControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                physics: const BouncingScrollPhysics(),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildCard(
                        title: 'Garment',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFieldLabel('Garment type', required: true),
                            const SizedBox(height: 6),
                            _buildTextField(
                              _garmentTypeController,
                              hint: 'e.g. Saree, Jeans, Suit (2-piece)',
                              enabled: !_isEditing,
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Garment type is required' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCard(
                        title: 'Price per service type (₹/piece)',
                        subtitle: 'Your configured service is shown as reference',
                        child: Builder(builder: (context) {
                          // Build lookup: PriceList serviceType -> vendor's matching service
                          // Service.serviceType uses 'Express Wash' while PriceList uses 'Express'
                          final activeServices = ref.watch(laundryServiceControllerProvider).services;
                          final Map<String, dynamic> serviceRefByType = {
                            for (final t in kPriceListServiceTypes)
                              t: activeServices.cast<dynamic>().firstWhere(
                                (s) {
                                  final st = s['serviceType']?.toString() ?? '';
                                  // Normalise Express Wash <-> Express
                                  final norm = st == 'Express Wash' ? 'Express' : st;
                                  return norm == t;
                                },
                                orElse: () => null,
                              ),
                          };

                          return Column(
                            children: [
                              for (int i = 0; i < kPriceListServiceTypes.length; i++) ...[
                                if (i > 0) const Divider(height: 24, thickness: 0.8, color: AppColors.slate200),
                                _buildServicePriceRow(
                                  kPriceListServiceTypes[i],
                                  serviceRefByType[kPriceListServiceTypes[i]],
                                  _priceControllers[kPriceListServiceTypes[i]]!,
                                ),
                              ],
                            ],
                          );
                        }),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      color: AppColors.white,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: AppColors.slate100, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Edit garment pricing' : 'Add garment pricing',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: AppColors.textPrimary, letterSpacing: -0.5),
                ),
                Text(
                  _isEditing ? 'Update prices across service types' : 'Set a price for each service type you offer',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _isSubmitting ? null : () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                side: const BorderSide(color: AppColors.slate200),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                minimumSize: const Size(0, 52),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _isSubmitting
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
                  : Text(
                      _isEditing ? 'Save changes' : 'Save pricing',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, String? subtitle, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  /// Row that shows the service category name, a reference chip for the vendor's
  /// own configured service, and the garment price input field.
  Widget _buildServicePriceRow(
    String serviceType,
    dynamic serviceRef,
    TextEditingController priceController,
  ) {
    final hasService = serviceRef != null;
    final serviceName = serviceRef?['name']?.toString() ?? '';
    final rate = serviceRef?['rate'] ?? serviceRef?['pricePerKg'] ?? serviceRef?['pricePerPiece'] ?? 0;
    final pricingType = serviceRef?['pricingType']?.toString() ?? '';
    String rateSuffix = '';
    if (pricingType == 'WEIGHT') {
      rateSuffix = '/kg';
    } else if (pricingType == 'PIECE') {
      rateSuffix = '/pc';
    } else if (pricingType == 'PAIR') {
      rateSuffix = '/pr';
    } else if (pricingType == 'FIXED') {
      rateSuffix = ' fixed';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceType,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  if (hasService)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$serviceName  ·  ₹$rate$rateSuffix',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryMid,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    Text(
                      'No service configured',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _buildTextField(
                priceController,
                hint: '0',
                prefixText: '₹ ',
                isNumber: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label, {bool required = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textSecondary)),
        if (required) const Text(' *', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 13)),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller, {
    required String hint,
    bool isNumber = false,
    bool enabled = true,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isSubmitting && enabled,
      keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      inputFormatters: isNumber ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))] : null,
      validator: validator,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefixText,
        prefixStyle: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 14),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14, fontWeight: FontWeight.w400),
        filled: true,
        fillColor: AppColors.slate100,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.slate200)),
        disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.slate200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        errorStyle: const TextStyle(fontSize: 11, height: 1.2),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final garmentType = _garmentTypeController.text.trim();
    final changes = <Map<String, dynamic>>[];
    for (final serviceType in kPriceListServiceTypes) {
      final text = _priceControllers[serviceType]!.text.trim();
      if (text.isEmpty) continue;
      final price = double.tryParse(text) ?? 0;
      final existing = widget.existingEntriesByType[serviceType];
      final existingPrice = existing?['pricePerPiece'];
      if (existing != null && existingPrice != null && existingPrice.toString() == text) {
        continue; // unchanged
      }
      changes.add({
        'serviceType': serviceType,
        'pricePerPiece': price,
        'existingId': existing != null ? (existing['_id'] ?? existing['id'])?.toString() : null,
      });
    }

    if (changes.isEmpty) {
      _showSnackBar('Enter a price for at least one service type.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final controller = ref.read(garmentPricingControllerProvider.notifier);
    final success = await controller.saveGarmentPrices(garmentType, changes);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.pop(context);
    } else {
      _showSnackBar('Something went wrong. Please try again.', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
