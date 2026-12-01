import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/laundry_service_controller.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';

const List<String> kServiceTypes = [
  'Wash & Fold',
  'Dry Clean',
  'Iron Only',
  'Wash & Iron',
  'Express Wash',
];

const List<String> kServiceStatuses = ['Published', 'Draft', 'Archived'];

class AddServiceView extends ConsumerStatefulWidget {
  final dynamic service;
  const AddServiceView({super.key, this.service});

  @override
  ConsumerState<AddServiceView> createState() => _AddServiceViewState();
}

class _AddServiceViewState extends ConsumerState<AddServiceView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _rateController;
  late TextEditingController _priceKgController;
  late TextEditingController _pricePieceController;
  late TextEditingController _hoursController;
  late TextEditingController _expressPriceController;
  String? _selectedCategory;
  String _serviceType = kServiceTypes.first;
  String _pricingType = 'WEIGHT';
  String _status = 'Published';
  bool _expressAvailable = false;
  bool _isSubmitting = false;

  bool get _isEditing => widget.service != null;

  @override
  void initState() {
    super.initState();
    final svc = widget.service;
    _nameController = TextEditingController(text: svc?['name']);
    _descController = TextEditingController(text: svc?['description']);

    final priceKgVal = svc?['pricePerKg'];
    _priceKgController = TextEditingController(
      text: (priceKgVal != null && priceKgVal != 0) ? priceKgVal.toString() : '',
    );

    final pricePieceVal = svc?['pricePerPiece'];
    _pricePieceController = TextEditingController(
      text: (pricePieceVal != null && pricePieceVal != 0) ? pricePieceVal.toString() : '',
    );

    _pricingType = svc?['pricingType']?.toString() ??
        ((priceKgVal != null && priceKgVal != 0) ? 'WEIGHT' : 'PIECE');

    final rateVal = svc?['rate'] ??
        (_pricingType == 'WEIGHT' ? priceKgVal : pricePieceVal) ??
        0;
    _rateController = TextEditingController(
      text: (rateVal != null && rateVal != 0) ? rateVal.toString() : '',
    );

    final hoursVal = svc?['estimatedHours'];
    _hoursController = TextEditingController(text: hoursVal?.toString() ?? '24');

    final expressPriceVal = svc?['expressPrice'];
    _expressPriceController = TextEditingController(
      text: (expressPriceVal != null && expressPriceVal != 0) ? expressPriceVal.toString() : '',
    );

    final categoryVal = svc?['category'];
    _selectedCategory = categoryVal is Map ? categoryVal['_id']?.toString() : categoryVal?.toString();
    if (widget.service?['serviceType'] != null &&
        kServiceTypes.contains(widget.service!['serviceType'])) {
      _serviceType = widget.service!['serviceType'];
    }
    if (widget.service?['status'] != null &&
        kServiceStatuses.contains(widget.service!['status'])) {
      _status = widget.service!['status'];
    }
    _expressAvailable = widget.service?['expressAvailable'] == true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _rateController.dispose();
    _priceKgController.dispose();
    _pricePieceController.dispose();
    _hoursController.dispose();
    _expressPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(laundryServiceControllerProvider);
    final categories = state.categories;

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
                      _buildBasicDetails(),
                      const SizedBox(height: 12),
                      _buildCategoryAndType(categories),
                      const SizedBox(height: 12),
                      _buildPricing(),
                      const SizedBox(height: 12),
                      _buildExpress(),
                      const SizedBox(height: 12),
                      _buildStatus(),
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
              decoration: BoxDecoration(
                color: AppColors.slate100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Edit service' : 'Add service',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  _isEditing ? 'Update service details & pricing' : 'Define a laundry service and its pricing',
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
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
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
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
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
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                    )
                  : Text(
                      _isEditing ? 'Save changes' : 'Create service',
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
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildBasicDetails() {
    return _buildCard(
      title: 'Basic details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Service name', required: true),
          const SizedBox(height: 6),
          _buildTextField(
            _nameController,
            hint: 'e.g. Premium Wash & Fold',
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Service name is required' : null,
          ),
          const SizedBox(height: 16),
          _buildFieldLabel('Description', required: true),
          const SizedBox(height: 6),
          _buildTextField(
            _descController,
            hint: 'Briefly describe this service...',
            maxLines: 3,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Description is required' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryAndType(List<dynamic> categories) {
    String? selectedName;
    if (_selectedCategory != null && categories.isNotEmpty) {
      try {
        final cat = categories.firstWhere(
          (c) => (c['_id'] ?? c['id']).toString() == _selectedCategory.toString(),
          orElse: () => null,
        );
        selectedName = cat?['name'];
      } catch (_) {
        selectedName = null;
      }
    }

    return _buildCard(
      title: 'Category & type',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Category', required: true),
          const SizedBox(height: 6),
          _buildDropdown(
            items: categories.map((c) => c['name'].toString()).toList(),
            value: selectedName,
            hint: 'Select a category',
            onChanged: (v) {
              if (v == null) return;
              final cat = categories.firstWhere((c) => c['name'] == v, orElse: () => null);
              if (cat != null) {
                setState(() => _selectedCategory = (cat['_id'] ?? cat['id']).toString());
              }
            },
          ),
          const SizedBox(height: 16),
          _buildFieldLabel('Service type', required: true),
          const SizedBox(height: 6),
          _buildDropdown(
            items: kServiceTypes,
            value: _serviceType,
            hint: 'Select service type',
            onChanged: (v) {
              if (v != null) setState(() => _serviceType = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPricing() {
    String rateLabel = 'Rate / Kg (₹)';
    if (_pricingType == 'PIECE') {
      rateLabel = 'Rate / Piece (₹)';
    } else if (_pricingType == 'PAIR') {
      rateLabel = 'Rate / Pair (₹)';
    } else if (_pricingType == 'FIXED') {
      rateLabel = 'Fixed Charge (₹)';
    }

    return _buildCard(
      title: 'Pricing',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Pricing type', required: true),
          const SizedBox(height: 6),
          _buildDropdown(
            items: const ['WEIGHT', 'PIECE', 'PAIR', 'FIXED'],
            value: _pricingType,
            hint: 'Select pricing type',
            onChanged: (v) {
              if (v != null) {
                setState(() => _pricingType = v);
              }
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel(rateLabel, required: true),
                    const SizedBox(height: 6),
                    _buildTextField(
                      _rateController,
                      hint: '0',
                      prefixText: '₹ ',
                      isNumber: true,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (double.tryParse(v.trim()) == null) return 'Invalid rate';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Turnaround time (hours)', required: true),
                    const SizedBox(height: 6),
                    _buildTextField(
                      _hoursController,
                      hint: '24',
                      isNumber: true,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        final val = int.tryParse(v.trim());
                        if (val == null || val <= 0) return 'Invalid hours';
                        return null;
                      },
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

  Widget _buildExpress() {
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Express available',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Offer a faster turnaround at an extra price',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _expressAvailable,
                activeThumbColor: AppColors.primary,
                onChanged: (v) => setState(() => _expressAvailable = v),
              ),
            ],
          ),
          if (_expressAvailable) ...[
            const SizedBox(height: 12),
            _buildFieldLabel('Express price (₹)', required: true),
            const SizedBox(height: 6),
            _buildTextField(
              _expressPriceController,
              hint: '0',
              prefixText: '₹ ',
              isNumber: true,
              validator: (v) {
                if (!_expressAvailable) return null;
                if (v == null || v.trim().isEmpty) return 'Required';
                if (double.tryParse(v.trim()) == null) return 'Invalid price';
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatus() {
    return _buildCard(
      title: 'Listing status',
      child: _buildSegmentedControl(
        options: kServiceStatuses,
        selected: _status,
        onChanged: (v) => setState(() => _status = v),
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool required = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 13),
          ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller, {
    required String hint,
    bool isNumber = false,
    int maxLines = 1,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_isSubmitting,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : maxLines > 1
              ? TextInputType.multiline
              : TextInputType.text,
      inputFormatters: isNumber ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))] : null,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefixText,
        prefixStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: AppColors.slate100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.slate200),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.slate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        errorStyle: const TextStyle(fontSize: 11, height: 1.2),
      ),
    );
  }

  Widget _buildDropdown({
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.slate100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : null,
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14, fontWeight: FontWeight.w400),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.slate400),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: AppColors.textPrimary,
          ),
          dropdownColor: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          items: items.map((item) => DropdownMenuItem<String>(value: item, child: Text(item))).toList(),
          onChanged: _isSubmitting ? null : onChanged,
        ),
      ),
    );
  }

  Widget _buildSegmentedControl({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.slate100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: options.map((option) {
          final isActive = selected == option;
          return Expanded(
            child: GestureDetector(
              onTap: _isSubmitting ? null : () => onChanged(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    option,
                    style: TextStyle(
                      color: isActive ? AppColors.primary : AppColors.textMuted,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      _showSnackBar('Please select a category', isError: true);
      return;
    }

    final rate = double.tryParse(_rateController.text.trim()) ?? 0;
    if (rate <= 0) {
      _showSnackBar('Set a rate for this service', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final data = <String, dynamic>{
      'name': _nameController.text.trim(),
      'description': _descController.text.trim(),
      'category': _selectedCategory,
      'serviceType': _serviceType,
      'pricingType': _pricingType,
      'rate': rate,
      'pricePerKg': _pricingType == 'WEIGHT' ? rate : 0.0,
      'pricePerPiece': _pricingType != 'WEIGHT' ? rate : 0.0,
      'estimatedHours': int.tryParse(_hoursController.text.trim()) ?? 24,
      'expressAvailable': _expressAvailable,
      'expressPrice': _expressAvailable ? (double.tryParse(_expressPriceController.text.trim()) ?? 0) : 0,
      'status': _status,
    };

    final controller = ref.read(laundryServiceControllerProvider.notifier);
    final success = _isEditing
        ? await controller.editService((widget.service['_id'] ?? widget.service['id']).toString(), data)
        : await controller.addService(data);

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
