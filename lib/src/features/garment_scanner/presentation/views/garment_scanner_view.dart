import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:greenwashco_vendor/core/constants/app_colors.dart';
import 'package:greenwashco_vendor/core/constants/app_radius.dart';
import '../controllers/scanner_controller.dart';

class GarmentScannerView extends ConsumerStatefulWidget {
  final String orderId;
  const GarmentScannerView({super.key, required this.orderId});

  @override
  ConsumerState<GarmentScannerView> createState() => _GarmentScannerViewState();
}

class _GarmentScannerViewState extends ConsumerState<GarmentScannerView> {
  final _tagController = TextEditingController();
  String _selectedGarmentType = 'Shirt';
  String _selectedService = 'Wash & Fold';
  String _selectedCondition = 'Good';

  static const _garmentTypes = ['Shirt', 'Trouser', 'Kurta', 'Saree', 'Jacket', 'Dress', 'Other'];
  static const _serviceTypes = ['Wash & Fold', 'Dry Clean', 'Iron Only', 'Wash & Iron', 'Express'];
  static const _conditions = ['Good', 'Stained', 'Damaged'];

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  void _addGarment() {
    final tag = _tagController.text.trim();
    if (tag.isEmpty) return;
    ref.read(scannerControllerProvider.notifier).addGarment({
      'garmentType': _selectedGarmentType,
      'serviceType': _selectedService,
      'condition': _selectedCondition,
      'tagNumber': tag,
    });
    _tagController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scannerControllerProvider);

    ref.listen(scannerControllerProvider.select((s) => s.isSuccess), (_, isSuccess) {
      if (isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Garments tagged successfully!'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Garment Scanner'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Form section
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _DropdownField('Garment', _garmentTypes, _selectedGarmentType, (v) => setState(() => _selectedGarmentType = v!))),
                    const SizedBox(width: 8),
                    Expanded(child: _DropdownField('Service', _serviceTypes, _selectedService, (v) => setState(() => _selectedService = v!))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _DropdownField('Condition', _conditions, _selectedCondition, (v) => setState(() => _selectedCondition = v!))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _tagController,
                        decoration: InputDecoration(
                          labelText: 'Tag Number',
                          border: OutlineInputBorder(borderRadius: AppRadius.lgBr),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addGarment,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Garment'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Tagged garments list
          Expanded(
            child: state.taggedGarments.isEmpty
                ? const Center(child: Text('No garments tagged yet', style: TextStyle(color: AppColors.textSecondary)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.taggedGarments.length,
                    itemBuilder: (context, i) {
                      final g = state.taggedGarments[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
                        child: ListTile(
                          leading: const Icon(Icons.local_laundry_service, color: AppColors.primary),
                          title: Text('${g['garmentType']} — ${g['serviceType']}'),
                          subtitle: Text('Tag: ${g['tagNumber']}  •  ${g['condition']}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.close, color: AppColors.error),
                            onPressed: () => ref.read(scannerControllerProvider.notifier).removeGarment(i),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: state.taggedGarments.isNotEmpty
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () => ref.read(scannerControllerProvider.notifier).submitTags(widget.orderId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.lgBr),
                  ),
                  child: state.isSubmitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Submit ${state.taggedGarments.length} Garments', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            )
          : null,
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final List<String> items;
  final String value;
  final ValueChanged<String?> onChanged;

  const _DropdownField(this.label, this.items, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: AppRadius.lgBr),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: onChanged,
    );
  }
}
